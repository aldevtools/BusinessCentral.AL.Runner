//! The elements of an array die with the frame that owns the array. Entry: `Session::returned_array`, at the return of a
//! procedure.
//!
//! A frame owns its locals, its by-value parameters and the results of the calls it made. It does not own its own named
//! result (that passes to the caller), a global, or what a `var` parameter points to. Measured on the 28 series, minor 5: 17
//! sources in 8 read forms for Record (temporary or not), Codeunit, Interface and Variant elements, without an exception. So
//! `P.Named()[2]` reads, and the same array handed on once more by `exit(Named())` does not.
//!
//! A use of a dead element ends the BC test with `Unexpected CLR exception thrown.` (NullReferenceException, or
//! ArgumentNullException `fromRecord` for `CopyArray` of records). Neither asserterror nor a TryFunction catches it, so no
//! corpus test can hold such a cell (the header of corpus pull request 2570 lists them). The runner refuses the use, as
//! `al_builtins::platform_native` does for such an exception; `CopyArray` of records, which a test on main could pass, raises
//! BC's error instead ([`copy_of_dead_record`]). An array of any other element type keeps its elements.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RtType, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

const DEAD: &str = "an element of an array whose owning procedure returned: real BC raises an unexpected CLR exception no AL code catches";

/// The element types that die: Record, Codeunit, Interface and Variant.
fn dies(element: &RtType) -> bool {
    matches!(
        element,
        RtType::Record(..) | RtType::Codeunit(_) | RtType::Interface(_) | RtType::Variant
    )
}

/// Whether `CopyArray` with the arguments `values`, into `len` elements declared `element`, reads a dead Record element.
pub(crate) fn reads_dead_record(element: &RtType, len: usize, values: &[Value]) -> bool {
    let (RtType::Record(..), Some(Value::Array(source)), Some(Value::Integer(at))) =
        (element, values.get(1), values.get(2))
    else {
        return false;
    };
    let source = source.borrow();
    usize::try_from(*at - 1)
        .ok()
        .and_then(|from| source.get(from..from + len))
        .is_some_and(|read| {
            read.iter()
                .any(|v| matches!(v, Value::Unknown(why) if why.as_ref() == DEAD))
        })
}

/// What BC raises when `CopyArray` reads a dead Record element (the 28 series, minor 5, temporary or not). No AL code catches
/// it, so the test fails with this text, as BC's does (assumption returned-array-element).
pub(crate) fn copy_of_dead_record() -> Signal {
    assume(Assumption::ReturnedArrayElement);
    Signal::Uncatchable(Box::new(AlError {
        message: "Unexpected CLR exception thrown.: System.ArgumentNullException: Value cannot be null. (Parameter \
                  'fromRecord')"
            .into(),
        ..Default::default()
    }))
}

/// Refuses the use of a dead element.
pub(crate) fn alive(element: Value) -> Result<Value, Signal> {
    match element {
        Value::Unknown(why) => Err(Signal::unsupported(why.to_string())),
        v => Ok(v),
    }
}

type Cells = Rc<RefCell<Vec<Value>>>;

/// Where the arrays that procedures hand on come from.
#[derive(Default)]
pub(crate) struct ArrayOrigins {
    /// The rows of arrays of two or more dimensions that were handed on as arguments (`Echo(G[1])`), each with the array it is
    /// a row of and its first position there. In BC the row is that array's memory; here it is an array of its own.
    rows: Vec<ArrayRow>,
    /// The arrays, of an element type that dies, that something else held when a procedure returned them.
    lent: Vec<Weak<RefCell<Vec<Value>>>>,
}

struct ArrayRow {
    row: Weak<RefCell<Vec<Value>>>,
    of: Weak<RefCell<Vec<Value>>>,
    start: usize,
}

impl ArrayOrigins {
    /// Notes `row`, just made of the cells of `of` from `start` on. A row of a row is noted as one of the whole array.
    pub(crate) fn note(&mut self, row: &Cells, of: &Cells, start: usize) {
        self.rows.retain(|r| r.row.strong_count() > 0);
        let (of, start) = match self.origin(of) {
            Some((whole, at)) => (Rc::downgrade(&whole), at + start),
            None => (Rc::downgrade(of), start),
        };
        self.rows.push(ArrayRow {
            row: Rc::downgrade(row),
            of,
            start,
        });
    }

    /// The array `a` is a row of and the row's first position there, while that array lives.
    fn origin(&self, a: &Cells) -> Option<(Cells, usize)> {
        let row = self.rows.iter().find(|r| std::ptr::eq(r.row.as_ptr(), Rc::as_ptr(a)))?;
        Some((row.of.upgrade()?, row.start))
    }

    /// Notes whether something else than the returning frame holds `a`, which a procedure returns.
    fn note_lent(&mut self, a: &Cells, lent: bool) {
        self.lent
            .retain(|l| l.strong_count() > 0 && !std::ptr::eq(l.as_ptr(), Rc::as_ptr(a)));
        if lent {
            self.lent.push(Rc::downgrade(a));
        }
    }

    fn is_lent(&self, a: &Cells) -> bool {
        self.lent.iter().any(|l| std::ptr::eq(l.as_ptr(), Rc::as_ptr(a)))
    }

    /// Refuses an element read off the returned array `a` when what held it is gone by now and no cell measures that holder: a
    /// record, a page, a report, an interface, an array of codeunits, the result of a call. A row goes by the array it is a row
    /// of. (A holder the cells measure left dead elements at the return, [`Session::returned_array`].)
    pub(crate) fn held(&self, a: &Cells) -> Result<(), Signal> {
        let gone = match self.rows.iter().find(|r| std::ptr::eq(r.row.as_ptr(), Rc::as_ptr(a))) {
            Some(row) => row.of.strong_count() == 0,
            None => Rc::strong_count(a) == 1,
        };
        if gone && self.is_lent(a) {
            return Err(Signal::unsupported(
                "an element of a returned array whose holder is gone, with a holder that is not measured",
            ));
        }
        Ok(())
    }

    /// Refuses the read of `cell`, element `at` of the returned array `a`, when `a` is a row whose array holds something else
    /// there since: the index of the read changed it.
    pub(crate) fn unchanged(&self, a: &Cells, at: usize, cell: &Value) -> Result<(), Signal> {
        match self.origin(a) {
            Some((whole, start)) if !whole.borrow().get(start + at).is_some_and(|now| same_cell(now, cell)) => {
                Err(Signal::unsupported(
                    "an element of a returned row of an array that the index of the read changed (not measured)",
                ))
            }
            _ => Ok(()),
        }
    }
}

/// Whether two cells hold the same object, or the same value of a type without objects.
fn same_cell(a: &Value, b: &Value) -> bool {
    match (a, b) {
        (Value::Record(a), Value::Record(b)) => Rc::ptr_eq(a, b),
        (Value::Codeunit(a), Value::Codeunit(b)) => Rc::ptr_eq(a, b),
        (Value::Library(_, a), Value::Library(_, b)) => Rc::ptr_eq(a, b),
        _ => a.identical(b),
    }
}

/// Who holds an array when the frame that returns it ends.
#[derive(PartialEq)]
enum Holder {
    /// The array is the procedure's own named result, which passes to the caller.
    Result,
    /// Only variables of the frame that the cells measure: the elements die.
    Frame,
    /// Anything else: something that lives on, or a holder of the frame no cell measures ([`ArrayOrigins::held`]).
    Other,
}

impl Session {
    /// Counts in `seen` the references to each array, collection and codeunit instance that the variable `v` declared
    /// `declared` gives. One whose every reference is counted dies with the frame, so what it holds is counted too. Only the
    /// holders the cells measure are followed: a variable declared Codeunit (also a global of such a codeunit), a List and a
    /// Dictionary of them. An array counts itself, not what its elements hold.
    fn count_dying(&self, v: &Value, declared: &RtType, seen: &mut HashMap<usize, usize>) {
        let mut all_counted = |at: usize, holders: usize| {
            let refs = seen.entry(at).or_default();
            *refs += 1;
            *refs == holders
        };
        match (v, declared) {
            (Value::Array(a), _) => {
                all_counted(Rc::as_ptr(a) as usize, Rc::strong_count(a));
            }
            (Value::List(l), RtType::List(e)) if all_counted(Rc::as_ptr(l) as usize, Rc::strong_count(l)) => {
                l.borrow().iter().for_each(|v| self.count_dying(v, e, seen));
            }
            (Value::Dictionary(d), RtType::Dictionary(_, e))
                if all_counted(Rc::as_ptr(d) as usize, Rc::strong_count(d)) =>
            {
                d.borrow().iter().for_each(|(_, v)| self.count_dying(v, e, seen));
            }
            (Value::Codeunit(c), RtType::Codeunit(object)) => {
                let object = &self.engine.program.objects[*object as usize];
                // An xmlport or report variable is an instance too; no cell has one.
                if object.kind == al_ir::ObjKind::Codeunit && all_counted(Rc::as_ptr(c) as usize, Rc::strong_count(c)) {
                    let instance = c.borrow();
                    let globals = instance.globals.iter().zip(&object.globals);
                    globals.for_each(|(g, slot)| self.count_dying(g, &slot.ty, seen));
                }
            }
            _ => {}
        }
    }

    /// Who holds `a`, which the frame of `r` with the slots `locals` returns. A row is held as the array it is a row of.
    fn holder(&self, a: &Cells, locals: &[Value], r: &al_ir::Routine) -> Holder {
        if r.ret_local
            .is_some_and(|l| matches!(&locals[l], Value::Array(x) if Rc::ptr_eq(x, a)))
        {
            return Holder::Result;
        }
        let mut seen = HashMap::new();
        (locals.iter().zip(&r.locals)).for_each(|(v, slot)| self.count_dying(v, &slot.ty, &mut seen));
        let counted = |x: &Cells| seen.get(&(Rc::as_ptr(x) as usize)).copied().unwrap_or(0);
        // One reference is no holder: the returned value, or the handle `origin` made.
        let held = |x: &Cells| Rc::strong_count(x) > 1 + counted(x);
        let whole = self.array_origins.origin(a).map(|(whole, _)| whole);
        if held(a) || whole.as_ref().is_some_and(held) {
            return Holder::Other;
        }
        // Nothing of this frame ever held it, something else did when a call returned it: that holder died within the frame
        // (`exit(Make().Arr())`).
        let of_the_frame = counted(a) > 0 || whole.as_ref().is_some_and(|w| counted(w) > 0);
        if !of_the_frame && self.array_origins.is_lent(a) {
            return Holder::Other;
        }
        Holder::Frame
    }

    /// The array `value` that `r` returns, with dead elements when its frame owns it.
    pub(crate) fn returned_array(&mut self, value: Value, locals: &[Value], r: &al_ir::Routine) -> Value {
        let (Value::Array(a), Some(RtType::Array(_, element))) = (&value, &r.ret) else {
            return value;
        };
        if !dies(element) {
            return value;
        }
        let holder = self.holder(a, locals, r);
        if holder == Holder::Frame {
            let dead = vec![Value::Unknown(DEAD.into()); a.borrow().len()];
            return Value::Array(Rc::new(RefCell::new(dead)));
        }
        self.array_origins.note_lent(a, holder == Holder::Other);
        value
    }
}

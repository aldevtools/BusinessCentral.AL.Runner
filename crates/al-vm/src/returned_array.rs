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
use al_builtins::instance_cycles::for_each_live;
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{Instance, RtType, Value};
use al_ir::ObjKind;
use std::cell::RefCell;
use std::collections::{HashMap, HashSet};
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
        raised_by: al_builtins::native::UncatchableSite::CopyOfDeadRecord.raised(),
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

/// The object kinds whose instances may hold an array the element read serves: every reference to such an instance is one AL
/// code made. Any other kind refuses the read. The runner itself refers to a page (`CurrPage` of the page and of each page
/// extension) and to a report (`CurrPage` after `RunRequestPage`), so their reference count does not tell who holds them.
fn holder_counts(kind: ObjKind) -> bool {
    matches!(kind, ObjKind::Codeunit | ObjKind::Table | ObjKind::TableExtension)
}

type Cells = Rc<RefCell<Vec<Value>>>;

/// Counts one more reference to what `rc` points at; whether all `holders` of it are counted now.
fn all_counted<T>(seen: &mut HashMap<usize, usize>, rc: &Rc<T>, holders: usize) -> bool {
    all_counted_at(seen, Rc::as_ptr(rc) as usize, holders)
}

fn all_counted_at(seen: &mut HashMap<usize, usize>, at: usize, holders: usize) -> bool {
    let refs = seen.entry(at).or_default();
    *refs += 1;
    *refs == holders
}

/// Where the arrays that procedures hand on come from.
#[derive(Default)]
pub(crate) struct ArrayOrigins {
    /// The rows of arrays of two or more dimensions that were handed on as arguments (`Echo(G[1])`), each with the array it is
    /// a row of and its first position there. In BC the row is that array's memory; here it is an array of its own.
    rows: Vec<ArrayRow>,
    /// The returned arrays whose element read is looked at: of an element type that dies, those that something else held
    /// when a procedure returned them; of any element type, those of a kind that is no kind of [`holder_counts`].
    lent: Vec<Lent>,
}

struct Lent {
    array: Weak<RefCell<Vec<Value>>>,
    /// The kind of the object whose procedure returned the array, when it is no kind of [`holder_counts`]. Kept when other
    /// procedures hand the array on.
    of: Option<ObjKind>,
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

    /// Notes `a`, which a procedure of an object of `kind` returns. `holder` says who holds it, for an element type that
    /// dies; of any other type only the kind that returned it is noted.
    fn note_lent(&mut self, a: &Cells, holder: Option<Holder>, kind: ObjKind) {
        let of = (self.lent_note(a).and_then(|l| l.of)).or((!holder_counts(kind)).then_some(kind));
        let lent = holder.map_or(of.is_some(), |h| h == Holder::Other);
        self.lent
            .retain(|l| l.array.strong_count() > 0 && !std::ptr::eq(l.array.as_ptr(), Rc::as_ptr(a)));
        if lent {
            self.lent.push(Lent {
                array: Rc::downgrade(a),
                of,
            });
        }
    }

    fn lent_note(&self, a: &Cells) -> Option<&Lent> {
        self.lent.iter().find(|l| std::ptr::eq(l.array.as_ptr(), Rc::as_ptr(a)))
    }

    /// Whether nothing but the read itself holds the returned array `a` any more. A row goes by the array it is a row of.
    fn gone(&self, a: &Cells) -> bool {
        match self.rows.iter().find(|r| std::ptr::eq(r.row.as_ptr(), Rc::as_ptr(a))) {
            Some(row) => row.of.strong_count() == 0,
            None => Rc::strong_count(a) == 1,
        }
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
    /// Anything else: something that lives on, or a holder of the frame the read looks at ([`Session::returned_array_held`]).
    Other,
}

impl Session {
    /// Counts in `seen` the references to each array, collection, codeunit instance and record that the variable `v`
    /// declared `declared` gives. One whose every reference is counted dies with the frame, so what it holds is counted too.
    /// Only the holders the cells measure are followed: a variable declared Codeunit (also a global of such a codeunit), a
    /// Record (the global variables of the table and its extensions), and a List and a Dictionary of them. An array counts
    /// itself, not what its elements hold. Holders that hold each other in a circle are never all counted, so they live on, as in BC (cells
    /// `Ring1` to `Ring3`).
    fn count_dying(&self, v: &Value, declared: &RtType, seen: &mut HashMap<usize, usize>) {
        match (v, declared) {
            (Value::Array(a), _) => {
                all_counted(seen, a, Rc::strong_count(a));
            }
            (Value::List(l), RtType::List(e)) if all_counted(seen, l, Rc::strong_count(l)) => {
                l.borrow().iter().for_each(|v| self.count_dying(v, e, seen));
            }
            (Value::Dictionary(d), RtType::Dictionary(_, e)) if all_counted(seen, d, Rc::strong_count(d)) => {
                d.borrow().iter().for_each(|(_, v)| self.count_dying(v, e, seen));
            }
            (Value::Codeunit(c), RtType::Codeunit(object)) => {
                // A report or xmlport variable is an instance too.
                if holder_counts(self.engine.program.objects[*object as usize].kind)
                    && all_counted(seen, c, Rc::strong_count(c))
                {
                    self.count_globals(&c.borrow(), seen);
                }
            }
            (Value::Record(r), RtType::Record(..)) if all_counted(seen, r, Rc::strong_count(r)) => {
                let record = r.borrow();
                // Two states may share one set of globals.
                if let Some((set, owners)) = record.globals.set_address()
                    && all_counted_at(seen, set, owners)
                {
                    for (_, instance) in record.globals.instances() {
                        // One reference is the handle `instances` made.
                        if all_counted(seen, &instance, Rc::strong_count(&instance) - 1) {
                            self.count_globals(&instance.borrow(), seen);
                        }
                    }
                }
            }
            _ => {}
        }
    }

    fn count_globals(&self, instance: &Instance, seen: &mut HashMap<usize, usize>) {
        let slots = &self.engine.program.objects[instance.object as usize].globals;
        let globals = instance.globals.iter().zip(slots);
        globals.for_each(|(g, slot)| self.count_dying(g, &slot.ty, seen));
    }

    /// Who holds `a`, which the frame of `r` with the slots `locals` returns. A row is held as the array it is a row of.
    fn dying_holder(&self, a: &Cells, locals: &[Value], r: &al_ir::Routine) -> Holder {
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
        if !of_the_frame && self.array_origins.lent_note(a).is_some() {
            return Holder::Other;
        }
        Holder::Frame
    }

    /// The array `value` that `r` of the object `object` returns, with dead elements when its frame owns it.
    pub(crate) fn returned_array(
        &mut self,
        value: Value,
        locals: &[Value],
        object: usize,
        r: &al_ir::Routine,
    ) -> Value {
        let (Value::Array(a), Some(RtType::Array(_, element))) = (&value, &r.ret) else {
            return value;
        };
        let holder = dies(element).then(|| self.dying_holder(a, locals, r));
        if holder == Some(Holder::Frame) {
            let dead = vec![Value::Unknown(DEAD.into()); a.borrow().len()];
            return Value::Array(Rc::new(RefCell::new(dead)));
        }
        let kind = self.engine.program.objects[object].kind;
        self.array_origins.note_lent(a, holder, kind);
        value
    }

    /// Refuses an element read off the returned array `a` when a procedure of a kind that is not served returned it (a page,
    /// a report, their extensions, an xmlport), whatever its elements are. For an element type that dies, also when such an
    /// instance holds it, or when what held it is gone by now and no cell measures that holder: an interface, a Variant, an
    /// array of codeunits or of records, the result of a call. (A holder the cells measure left dead elements at the
    /// return, [`Session::returned_array`].)
    pub(crate) fn returned_array_held(&self, a: &Cells) -> Result<(), Signal> {
        let Some(lent) = self.array_origins.lent_note(a) else {
            return Ok(());
        };
        let why = match lent.of.or_else(|| self.uncounted_holder(a)) {
            Some(kind) => format!(
                "an element of a returned array whose holder is not served: {}",
                kind.label()
            ),
            None if self.array_origins.gone(a) => {
                "an element of a returned array whose holder is gone, with a holder that is not measured".into()
            }
            None => return Ok(()),
        };
        Err(Signal::unsupported(why))
    }

    /// The kind of a living instance, of no kind of [`holder_counts`], whose globals reach `a` or the array it is a row of,
    /// also through a codeunit, a record, a List, a Dictionary or an array (`H := P.GetHold(); exit(H.Boxes())`).
    fn uncounted_holder(&self, a: &Cells) -> Option<ObjKind> {
        let mut wanted = vec![Rc::as_ptr(a) as usize];
        wanted.extend(
            self.array_origins
                .origin(a)
                .map(|(whole, _)| Rc::as_ptr(&whole) as usize),
        );
        let (mut seen, mut holder) = (HashSet::new(), None);
        for_each_live(|i| {
            // What is borrowed now cannot be looked into: it counts as a holder of a kind that is not served.
            let kind = (i.try_borrow()).map_or(ObjKind::Other, |i| self.engine.program.objects[i.object as usize].kind);
            if holder.is_none() && !holder_counts(kind) && self.instance_reaches(i, &wanted, &mut seen) {
                holder = Some(kind);
            }
        });
        holder
    }

    /// Whether the globals of `i` reach one of the arrays `wanted`. A SingleInstance codeunit is not looked into: the session
    /// keeps it, and with it what it holds.
    fn instance_reaches(&self, i: &Rc<RefCell<Instance>>, wanted: &[usize], seen: &mut HashSet<usize>) -> bool {
        first_visit(seen, i)
            && i.try_borrow().map_or(true, |i| {
                !self.engine.object_facts[i.object as usize].single_instance
                    && i.globals.iter().any(|v| self.value_reaches(v, wanted, seen))
            })
    }

    fn value_reaches(&self, v: &Value, wanted: &[usize], seen: &mut HashSet<usize>) -> bool {
        match v {
            Value::Array(a) if wanted.contains(&(Rc::as_ptr(a) as usize)) => true,
            Value::Array(a) => {
                first_visit(seen, a)
                    && (a.try_borrow()).map_or(true, |a| a.iter().any(|v| self.value_reaches(v, wanted, seen)))
            }
            Value::List(l) => {
                first_visit(seen, l)
                    && (l.try_borrow()).map_or(true, |l| l.iter().any(|v| self.value_reaches(v, wanted, seen)))
            }
            Value::Dictionary(d) => {
                first_visit(seen, d)
                    && (d.try_borrow()).map_or(true, |d| d.iter().any(|(_, v)| self.value_reaches(v, wanted, seen)))
            }
            Value::Codeunit(i) => self.instance_reaches(i, wanted, seen),
            Value::Record(r) => {
                first_visit(seen, r)
                    && r.try_borrow().map_or(true, |r| {
                        let sets = [r.globals.instances(), r.globals.xrec_instances()];
                        (sets.iter().flatten()).any(|(_, i)| self.instance_reaches(i, wanted, seen))
                    })
            }
            _ => false,
        }
    }
}

/// Notes that the walk visits what `rc` points at; false when it was there before.
fn first_visit<T>(seen: &mut HashSet<usize>, rc: &Rc<T>) -> bool {
    seen.insert(Rc::as_ptr(rc) as *const () as usize)
}

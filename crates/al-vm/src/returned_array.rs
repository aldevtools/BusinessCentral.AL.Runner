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
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RtType, Value};
use std::{cell::RefCell, rc::Rc};

const DEAD: &str = "an element of an array whose owning procedure returned: real BC raises an unexpected CLR exception no AL code catches";

/// The element types that die: Record, Codeunit, Interface and Variant.
fn dies(element: &RtType) -> bool {
    matches!(
        element,
        RtType::Record(..) | RtType::Codeunit(_) | RtType::Interface(_) | RtType::Variant
    )
}

/// Whether `a` outlives the frame of `r` with the slots `locals`: it is the procedure's own result, or something outside the
/// frame holds it too (a global, a variable of a caller). `value` is the one reference to it that is no holder.
fn outlives_frame(a: &Rc<RefCell<Vec<Value>>>, locals: &[Value], r: &al_ir::Routine) -> bool {
    let is_a = |v: &Value| matches!(v, Value::Array(x) if Rc::ptr_eq(x, a));
    let own_result = r.ret_local.is_some_and(|l| is_a(&locals[l]));
    let in_frame = locals.iter().filter(|v| is_a(v)).count();
    own_result || Rc::strong_count(a) > in_frame + 1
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

/// The JsonObject elements a `Clear` emptied, which BC is not measured to do (`Session::cleared_json_elements`): elements of
/// arrays of two or more dimensions. In a one-dimensional array `Clear` changes nothing (`json_vars.rs`).
pub(crate) type ClearedJson = Vec<std::rc::Weak<RefCell<al_builtins::value::LibraryValue>>>;

const CLEARED_JSON: &str =
    "an element of a returned array of JsonObject of two or more dimensions after Clear of that element (not measured)";

impl Session {
    /// `Clear` of element `p` of an array left `v` there. The runner empties a JsonObject element here, so a read of it off a
    /// returned array refuses ([`Session::json_element_read`]).
    pub(crate) fn note_json_element_cleared(&mut self, p: &al_ir::Place, v: &Value) {
        if let (al_ir::Place::Index(..), Value::Library(LibraryKind::JsonObject, h)) = (p, v) {
            self.cleared_json_elements.retain(|w| w.strong_count() > 0);
            self.cleared_json_elements.push(Rc::downgrade(h));
        }
    }

    /// `element`, read off a returned array, unless a `Clear` emptied it.
    pub(crate) fn json_element_read(&self, element: Value) -> Result<Value, Signal> {
        match &element {
            Value::Library(_, h)
                if self
                    .cleared_json_elements
                    .iter()
                    .any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(h))) =>
            {
                Err(Signal::unsupported(CLEARED_JSON))
            }
            _ => Ok(element),
        }
    }

    /// The array `value` that `r` returns, with dead elements when its frame owns it.
    pub(crate) fn returned_array(value: Value, locals: &[Value], r: &al_ir::Routine) -> Value {
        let (Value::Array(a), Some(RtType::Array(_, element))) = (&value, &r.ret) else {
            return value;
        };
        if !dies(element) || outlives_frame(a, locals, r) {
            return value;
        }
        let dead = vec![Value::Unknown(DEAD.into()); a.borrow().len()];
        Value::Array(Rc::new(RefCell::new(dead)))
    }
}

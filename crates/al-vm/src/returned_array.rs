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
//! corpus test can hold such a cell (the header of corpus pull request 2570 lists them) and the runner refuses the use, as
//! `al_builtins::platform_native` does for such an exception. An array of any other element type keeps its elements.

use crate::Session;
use al_builtins::native::Signal;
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

/// Refuses the use of a dead element.
pub(crate) fn alive(element: Value) -> Result<Value, Signal> {
    match element {
        Value::Unknown(why) => Err(Signal::unsupported(why.to_string())),
        v => Ok(v),
    }
}

impl Session {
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

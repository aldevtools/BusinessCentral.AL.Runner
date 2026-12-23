//! Arrays that hold the elements of a by-value array parameter: BC disposes those elements when the parameter's procedure
//! returns. Entry: `Session::note_returned_param_array`.
//!
//! Measured on the 28 series, minor 5 (corpus pull request 2570, `ReturnedArrayByValueParam.al`), for an array of Record
//! (temporary or not), Codeunit, Interface and Variant (holding an Integer, a JsonObject or a Record): after `exit(A)` of a
//! by-value parameter `A`, and after a named result filled by `CopyArray(R, A, 1)`, every use of an element by the caller
//! ends the test with `Unexpected CLR exception thrown.: System.NullReferenceException` (or `ArgumentNullException`,
//! parameter `fromRecord`, for `V := E`, `RecRef.GetTable(E)` and `CopyArray` of records). Neither asserterror nor a
//! TryFunction catches it, so the runner refuses, as `al_builtins::platform_native` does for such an exception. An array of
//! Integer reads normally and gets no mark. A Json element array is al-runner issue 11229 and gets no mark either.

use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use std::{cell::RefCell, rc::Rc, rc::Weak};

type Cells = Rc<RefCell<Vec<Value>>>;

/// The arrays marked as holding the elements of a by-value array parameter. A mark is set by
/// [`Session::note_returned_param_array`] and [`Session::copy_array_param_elements`], is never cleared, and ends with its array.
#[derive(Default)]
pub(crate) struct ParamArrays(Vec<Weak<RefCell<Vec<Value>>>>);

impl ParamArrays {
    fn holds(&self, a: &Cells) -> bool {
        self.0.iter().any(|w| std::ptr::eq(w.as_ptr(), Rc::as_ptr(a)))
    }

    /// No marked array is alive: what a session image of the login requires, as of `VariantRefs::holds_no_live_handle`.
    pub(crate) fn holds_no_live_array(&self) -> bool {
        self.0.iter().all(|w| w.strong_count() == 0)
    }

    fn mark(&mut self, a: &Cells) {
        self.0.retain(|w| w.strong_count() > 0);
        if !self.holds(a) {
            self.0.push(Rc::downgrade(a));
        }
    }
}

/// The element types whose cells raise: Record, Codeunit, Interface and Variant.
fn disposed_element(ty: &RtType) -> bool {
    matches!(ty, RtType::Array(_, el) if matches!(**el, RtType::Record(..) | RtType::Codeunit(_) | RtType::Interface(_) | RtType::Variant))
}

fn refusal(what: &str) -> Signal {
    Signal::unsupported(format!(
        "{what} an array that holds the elements of a by-value array parameter whose procedure returned: real BC raises an unexpected CLR exception no AL code catches"
    ))
}

impl Session {
    /// Whether `a` is the array of a by-value parameter of `r` with an element type of [`disposed_element`].
    fn is_param_array(a: &Cells, locals: &[Value], r: &al_ir::Routine) -> bool {
        (0..r.params.min(locals.len())).any(|i| {
            r.by_var.get(i) == Some(&false)
                && disposed_element(&r.locals[i].ty)
                && matches!(&locals[i], Value::Array(p) if Rc::ptr_eq(p, a))
        })
    }

    /// A procedure returns `value`: marks it when it is the array of one of the procedure's own by-value parameters.
    pub(crate) fn note_returned_param_array(&mut self, value: &Value, locals: &[Value], r: &al_ir::Routine) {
        if let Value::Array(a) = value {
            if Self::is_param_array(a, locals, r) {
                self.param_arrays.mark(a);
            }
        }
    }

    /// `CopyArray(dst, src, ..)` in the procedure `r`: a marked source that is no variable is the result of a call, so its
    /// elements are disposed and BC raises. A source that is a by-value parameter of `r`, or a marked variable, passes its
    /// mark on to `dst`.
    pub(crate) fn copy_array_param_elements(
        &mut self,
        dst: Option<&Value>,
        src: Option<&Value>,
        src_is_variable: bool,
        locals: &[Value],
        r: &al_ir::Routine,
    ) -> Result<(), Signal> {
        let Some(Value::Array(src)) = src else { return Ok(()) };
        let marked = self.param_arrays.holds(src);
        if marked && !src_is_variable {
            return Err(refusal("CopyArray from"));
        }
        if let (Some(Value::Array(dst)), true) = (dst, marked || Self::is_param_array(src, locals, r)) {
            self.param_arrays.mark(dst);
        }
        Ok(())
    }

    /// `Call()[i]`: refuses the read off a marked array.
    pub(crate) fn refuse_param_array_element(&self, array: &Value) -> Result<(), Signal> {
        match array {
            Value::Array(a) if self.param_arrays.holds(a) => Err(refusal("an element of")),
            _ => Ok(()),
        }
    }
}

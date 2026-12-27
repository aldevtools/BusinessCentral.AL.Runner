//! What the interpreter knows about Json variables (JsonObject, JsonArray, JsonValue, JsonToken) that the owner of their
//! rules, al-builtins `json/var.rs`, needs (assumption `json-variable-object-and-node`): which arrays are arrays of a Json
//! type, and which handles of a Json object are no name of it.
//!
//! A `var` parameter is the caller's variable, so it is no second name, but the runtime passes a copy of the handle and
//! writes it back after the call. While the call runs, the variable has one more handle than it has names. [`Bound`]
//! notes that handle at the two places that bind a `var` argument: `Session::finish_call` and the raise of an event
//! (`dispatch.rs`).
//!
//! Entry: `is_json_array`, `ReceiverHandles`.

use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{Instance, LibraryValue, RtType, Value};
use std::cell::RefCell;
use std::rc::{Rc, Weak};

fn is_json(kind: &LibraryKind) -> bool {
    matches!(
        kind,
        LibraryKind::JsonObject | LibraryKind::JsonArray | LibraryKind::JsonValue | LibraryKind::JsonToken
    )
}

/// Whether `ty` is an array declared with one of the four Json types.
pub(crate) fn is_json_array(ty: &RtType) -> bool {
    matches!(ty, RtType::Array(_, el) if matches!(&**el, RtType::Library(k) if is_json(k)))
}

impl crate::Session {
    /// Whether `Clear` of place `p` changes nothing: an element of an array of a Json type, and an array of JsonArray,
    /// JsonValue or JsonToken of two or more dimensions (assumption json-variable-object-and-node). The native keeps an array
    /// of JsonObject (pinned) and refuses one of another Json type and one dimension.
    pub(crate) fn json_clear_keeps(&self, p: &al_ir::Place, f: &crate::Frame) -> bool {
        if let al_ir::Place::Index(base, idx) = p {
            let array = self.place_type(base, f);
            return is_json_array(&array) && matches!(array, RtType::Array(dims, _) if dims.len() == idx.len());
        }
        let ty = self.place_type(p, f);
        is_json_array(&ty)
            && matches!(ty, RtType::Array(dims, el) if dims.len() > 1 && !matches!(*el, RtType::Library(LibraryKind::JsonObject)))
    }
}

/// Whether the routine declares a `var` parameter of a Json type.
pub(crate) fn has_var_json_param(r: &al_ir::Routine) -> bool {
    let mut params = r.locals.iter().zip(&r.by_var).take(r.params);
    params.any(|(l, by_var)| *by_var && matches!(&l.ty, RtType::Library(k) if is_json(k)))
}

type Global<'a> = (&'a Rc<RefCell<Instance>>, usize);

/// The handle a `var` argument leaves in the variable it was read from while the call runs.
pub(crate) struct Bound {
    object: Weak<RefCell<LibraryValue>>,
    /// The variable, when it is the global of a caller that raises an event: a subscriber's parameter is kept in step with
    /// it (`Frame::aliases`), so its handle can change while the call runs ([`ReceiverHandles::synced`]).
    global: Option<(*const RefCell<Instance>, usize)>,
}

/// The handles of a Json object that are no name of it.
#[derive(Default)]
pub(crate) struct ReceiverHandles {
    /// [`crate::exec::BuiltinSite::receiver_place`] of the builtin being called.
    pub(crate) place: bool,
    /// One per `var` argument of a Json type of the calls that run, the outermost call first.
    pub(crate) bound: Vec<Bound>,
}

impl ReceiverHandles {
    /// `Ctx::receiver_holders`.
    pub(crate) fn of(&self, object: &Value) -> usize {
        let Value::Library(_, cell) = object else {
            return 0;
        };
        let bound = self
            .bound
            .iter()
            .filter(|b| std::ptr::eq(b.object.as_ptr(), Rc::as_ptr(cell)));
        1 + usize::from(self.place) + bound.count()
    }

    /// Notes `v`, the value a `var` parameter gets, when it is a Json object.
    pub(crate) fn bind(&mut self, v: &Value, global: Option<Global>) {
        if let Value::Library(kind, cell) = v
            && is_json(kind)
        {
            self.bound.push(Bound {
                object: Rc::downgrade(cell),
                global: global.map(|(i, g)| (Rc::as_ptr(i), g)),
            });
        }
    }

    /// Notes the arguments `values` of a call of `r` that are variables of the caller, whose instance is `caller`. `raises`:
    /// `r` is an event publisher. One object passed to two `var` parameters of the call is noted once: the second parameter
    /// counts as a second name.
    pub(crate) fn bind_arguments(
        &mut self,
        r: &al_ir::Routine,
        args: &[al_ir::Arg],
        values: &[Value],
        caller: &Rc<RefCell<Instance>>,
        raises: bool,
    ) {
        let start = self.bound.len();
        for (i, (a, v)) in args.iter().zip(values).enumerate() {
            if let (al_ir::Arg::Ref(p), Some(true)) = (a, r.by_var.get(i))
                && !self.bound_since(start, v)
            {
                let global = match p {
                    al_ir::Place::Global(g) if raises => Some((caller, *g)),
                    _ => None,
                };
                self.bind(v, global);
            }
        }
    }

    fn bound_since(&self, start: usize, v: &Value) -> bool {
        let Value::Library(_, cell) = v else {
            return false;
        };
        let mut new = self.bound[start..].iter();
        new.any(|b| std::ptr::eq(b.object.as_ptr(), Rc::as_ptr(cell)))
    }

    /// The global `g` of `instance` and the parameter that stands for it both hold `now`. The handle of the global is noted
    /// for the innermost raise that passed it.
    pub(crate) fn synced(&mut self, instance: &Rc<RefCell<Instance>>, g: usize, now: &Value) {
        let place = (Rc::as_ptr(instance), g);
        if let Value::Library(_, cell) = now
            && let Some(b) = self.bound.iter_mut().rev().find(|b| b.global == Some(place))
        {
            b.object = Rc::downgrade(cell);
        }
    }
}

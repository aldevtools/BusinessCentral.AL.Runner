//! The value of a Json variable: a name points at a variable object, the object points at a node.
//!
//! `Value::Library(kind, cell)`: the cell is the object, `LibraryValue::JsonVar(node)`; the node is the content
//! (`LibraryValue::Json`), which containers hold too. A variable never used has the cell `LibraryValue::Empty` (the VM's
//! default) or, once an array copy gave it a second object, a node that is `Empty`; the first use fills it.
//!
//! - **Same object** (a clone of the `Value`): `:=`, a `var` or by-value parameter, a return value, a Variant, a List, a
//!   Dictionary, an array of Variant.
//! - **New object on the same node** ([`object_on`], [`array_element_copy`]): `AsToken`/`AsObject`/`AsArray`/`AsValue`,
//!   `Get`, `SelectToken`, `foreach`, and an element of a Json array that `CopyArray` or a by-value parameter copies.
//! - **The object takes another node** ([`repoint`]): `ReadFrom`, `SetValue`. Every name of the object shows it; other
//!   objects on the old node and its container keep it.
//! - **A container holds the node** of a variable `Add`, `Insert`, `Set` or `Replace` gives it (`json.rs` `attachable`; a
//!   node that is in a container already is copied). For a scalar, [`note_added`] records it: the place of the variable
//!   ([`place_read`]) and what its other objects read after a write ([`repoint`]) are then the model's result.
//!
//! Measured: assumption `json-variable-object-and-node`. A step whose result is the one the pinned corpus has does not
//! pass it: a write whose left-behind objects nothing reads stays clean ([`repoint`], `note_read`).
//!
//! Entry points: `handle_of`, `node_handle`, `object_on`, `before_read`, `repoint`, `array_element_copy`.

use super::{Handle, JsonCell, JsonNode, Scalar, unassigned_null};
use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::library_kind::LibraryKind;
use crate::native::{Signal, unsupported};
use crate::value::{LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The node the variable cell `cell` points at; a cell of another kind is answered as it is.
pub fn node_handle(cell: &Handle) -> Handle {
    let node = match &*cell.borrow() {
        LibraryValue::JsonVar(node) => node.clone(),
        _ => cell.clone(),
    };
    note_read(&node);
    node
}

/// An object reads `node`: one a write left behind ([`repoint`]) holds the model's result.
fn note_read(node: &Handle) {
    if matches!(node.try_borrow().as_deref(), Ok(LibraryValue::Json(c)) if c.left_behind) {
        assume(Assumption::JsonVariableObjectAndNode);
    }
}

/// The content of `node` is read: the assumption it rests on (`JsonCell::assumed`) is recorded.
pub(super) fn note_assumed(node: &Handle) {
    if let LibraryValue::Json(JsonCell { assumed: Some(a), .. }) = &*node.borrow() {
        assume(*a);
    }
}

/// A new variable object of `kind` on `node`.
pub(super) fn object_on(kind: impl Into<LibraryKind>, node: Handle) -> Value {
    Value::Library(kind.into(), Rc::new(RefCell::new(LibraryValue::JsonVar(node))))
}

/// The content a variable of `kind` has on its first use.
fn first_use(kind: &LibraryKind) -> Result<LibraryValue, Signal> {
    let node = match kind {
        LibraryKind::JsonObject => JsonNode::Object(Vec::new()),
        LibraryKind::JsonArray => JsonNode::Array(Vec::new()),
        // A cleared JsonValue is null, not undefined (corpus:"Probe Type Forms":
        // Clear_JsonTypes_GiveFreshUnassigned, BC 27.5); a never-used one is the same state (assumed).
        // An unassigned JsonToken acts as a JSON null (corpus:"Probe JsonToken Unassigned").
        LibraryKind::JsonValue | LibraryKind::JsonToken => JsonNode::Scalar(Scalar::Null),
        other => {
            return unsupported(format!(
                "use of an unassigned {}",
                other.to_string().to_ascii_lowercase()
            ));
        }
    };
    Ok(LibraryValue::Json(JsonCell {
        node,
        parent: None,
        unpinned: None,
        assumed: None,
        unassigned_null: unassigned_null::on_first_use(kind),
        added_scalar: false,
        left_behind: false,
    }))
}

/// Whether `v` is a JsonObject without a member, a variable that was never used included.
pub fn is_empty_object(v: &Value) -> bool {
    let empty = |cell: &super::Handle| match &*node_handle(cell).borrow() {
        LibraryValue::Json(json) => matches!(&json.node, JsonNode::Object(kids) if kids.is_empty()),
        _ => false,
    };
    never_used(v) || matches!(v, Value::Library(_, cell) if empty(cell))
}

/// Whether the variable `v` was never used: its first use still has to give it content.
pub(super) fn never_used(v: &Value) -> bool {
    matches!(v, Value::Library(_, cell) if matches!(&*node_handle(cell).borrow(), LibraryValue::Empty))
}

/// A JsonObject whose content is not pinned: every method on it, and its `Format`, is refused with `why`.
pub fn unpinned_object(why: &'static str) -> Value {
    partial_object(why, &[])
}

/// An [`unpinned_object`] of which the Text members `known` are measured, each under its assumption: `Get` of one of
/// those keys answers ([`handle_reading`]), and everything else stays refused.
pub fn partial_object(why: &'static str, known: &[(&str, &str, Assumption)]) -> Value {
    let members = known.iter().map(|(key, text, assumed)| {
        let member = super::new_handle(JsonNode::Scalar(Scalar::Val(Value::Text((*text).into()))));
        if let LibraryValue::Json(c) = &mut *member.borrow_mut() {
            c.assumed = Some(*assumed);
        }
        ((*key).to_string(), member)
    });
    let h = super::new_handle(JsonNode::Object(members.collect()));
    super::adopt_children(&h);
    if let LibraryValue::Json(c) = &mut *h.borrow_mut() {
        c.unpinned = Some(why);
    }
    object_on("JsonObject", h)
}

/// The node of the Json variable `v`, giving a never-used JsonObject / JsonArray / JsonValue / JsonToken variable its
/// empty content on first use.
pub(super) fn handle_of(v: &Value) -> Result<Handle, Signal> {
    handle_reading(v, None)
}

/// [`handle_of`] for a `Get` of `member`, which a [`partial_object`] that holds that key answers.
pub(super) fn handle_reading(v: &Value, member: Option<&str>) -> Result<Handle, Signal> {
    let Value::Library(kind, cell) = v else {
        return unsupported(format!("{} used as a JSON handle", v.describe()));
    };
    let node = match &*cell.borrow() {
        LibraryValue::JsonVar(node) => Some(node.clone()),
        _ => None,
    };
    let node = match node {
        Some(node) => {
            if matches!(&*node.borrow(), LibraryValue::Empty) {
                let content = first_use(kind)?;
                *node.borrow_mut() = content;
            }
            node
        }
        None if matches!(&*cell.borrow(), LibraryValue::Empty) => {
            let node = Rc::new(RefCell::new(first_use(kind)?));
            *cell.borrow_mut() = LibraryValue::JsonVar(node.clone());
            node
        }
        None => return unsupported(format!("{kind} handle holding {}", cell.borrow().describe())),
    };
    note_read(&node);
    match &*node.borrow() {
        LibraryValue::Json(JsonCell {
            node: JsonNode::Object(kids),
            unpinned: Some(why),
            ..
        }) => match kids.iter().find(|(k, _)| Some(&**k) == member) {
            Some((_, known)) => note_assumed(known),
            None => return unsupported(*why),
        },
        LibraryValue::Json(JsonCell {
            unpinned: Some(why), ..
        }) => return unsupported(*why),
        LibraryValue::Json(_) => note_assumed(&node),
        other => return unsupported(format!("{kind} handle holding {}", other.describe())),
    }
    Ok(node)
}

/// Whether `node` sits in a container that is alive.
fn in_container(node: &Handle) -> bool {
    matches!(&*node.borrow(), LibraryValue::Json(c) if c.parent.as_ref().is_some_and(|p| p.strong_count() > 0))
}

/// Marks the scalar `child` a container takes when a variable holds it too: the variable is then on the member. A literal
/// is a node nothing else holds.
pub(super) fn note_added(child: &Handle) {
    let held = Rc::strong_count(child) > 1;
    if let LibraryValue::Json(c) = &mut *child.borrow_mut()
        && matches!(c.node, JsonNode::Scalar(_))
    {
        c.added_scalar = held;
    }
}

/// Whether `node` is a member of a container that a variable added and may still be on ([`note_added`]).
fn is_added_scalar(node: &Handle) -> bool {
    matches!(&*node.borrow(), LibraryValue::Json(c) if c.added_scalar) && in_container(node)
}

/// A read that answers where `node` sits (`Path`, `JsonArray.IndexOf`): for a scalar a variable added, the place of the
/// member is the model's result, not the corpus's.
pub(super) fn place_read(node: &Handle) {
    if is_added_scalar(node) {
        assume(Assumption::JsonVariableObjectAndNode);
    }
}

/// What a write that gives the object of `v` another node ([`repoint`]) finds: the node the object is on, and whether
/// the result is one only the model measures.
pub(super) struct Repoint {
    pub(super) old: Handle,
    /// The old node sits in a container.
    pub(super) in_container: bool,
    /// No other object and no container holds the old node: a write into it is the same result as a new node.
    pub(super) sole: bool,
    /// Other objects stay on the old node, where only the model measures what they read.
    leaves_objects: bool,
}

/// Looks at the object of `v` before a `ReadFrom` or `SetValue`. The pinned corpus has two results: a variable alone on
/// its node shows the new content (every `ReadFrom` of the corpus), and a variable whose node sits in a container takes a
/// node of its own while the container keeps what it holds (corpus:"LT P101 Array Add"/P101_Add_JsonToken;
/// corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken, `after_value_setvalue`). The model adds what a second holder
/// sees. Another name of the object on a node inside a container follows, and the write passes the assumption. Another
/// object on a node outside a container, or on a scalar a variable added, keeps the old node: the assumption is passed
/// when one reads it ([`repoint`]).
///
/// `own` is [`Ctx::receiver_holders`](crate::native::Ctx::receiver_holders): one name of the object and the handles that
/// are no name of it. A holder beyond them is another name.
pub(super) fn before_repoint(v: &Value, own: usize) -> Result<Repoint, Signal> {
    let old = handle_of(v)?;
    let Value::Library(_, cell) = v else {
        unreachable!("checked by handle_of")
    };
    let in_container = in_container(&old);
    // The object's cell holds one strong reference to the node, `old` here is a second, a container holds a third.
    let other_objects = Rc::strong_count(&old) > 2 + usize::from(in_container);
    if in_container && Rc::strong_count(cell) > own {
        assume(Assumption::JsonVariableObjectAndNode);
    }
    Ok(Repoint {
        sole: !in_container && !other_objects,
        leaves_objects: other_objects && (!in_container || is_added_scalar(&old)),
        in_container,
        old,
    })
}

/// [`before_repoint`] for a `ReadFrom`, which a variable never used takes as its first content: `None` for such a
/// variable. `CopyArray` or an array passed by value put a second object on its node ([`array_element_copy`]), which keeps
/// that node, so the assumption is passed.
pub(super) fn before_read(v: &Value, own: usize) -> Result<Option<Repoint>, Signal> {
    if !never_used(v) {
        return before_repoint(v, own).map(Some);
    }
    if let Value::Library(_, cell) = v
        && let LibraryValue::JsonVar(node) = &*cell.borrow()
        && Rc::strong_count(node) > 1
    {
        assume(Assumption::JsonVariableObjectAndNode);
    }
    Ok(None)
}

/// Gives the object of `v` the node `new`: every name of the object shows it, the other objects on the old node and its
/// container keep the old one. `before` is what [`before_repoint`] found, `None` for a variable never used.
pub(super) fn repoint(v: &Value, before: Option<&Repoint>, new: Handle) {
    if let Some(b) = before
        && b.leaves_objects
        && let LibraryValue::Json(c) = &mut *b.old.borrow_mut()
    {
        c.left_behind = true;
    }
    if let Value::Library(_, cell) = v {
        *cell.borrow_mut() = LibraryValue::JsonVar(new);
    }
}

/// The copy `CopyArray` and an array passed by value make of the element `v` of an array of a Json type: a new object
/// on the same node. A never-used element gets its node here, still without content, so that both objects are on one. A
/// value that holds no Json node is cloned.
pub fn array_element_copy(v: &Value) -> Value {
    let Value::Library(kind, cell) = v else {
        return v.clone();
    };
    let node = match &*cell.borrow() {
        LibraryValue::JsonVar(node) => Some(node.clone()),
        LibraryValue::Empty => None,
        _ => return v.clone(),
    };
    let node = node.unwrap_or_else(|| {
        let node = Rc::new(RefCell::new(LibraryValue::Empty));
        *cell.borrow_mut() = LibraryValue::JsonVar(node.clone());
        node
    });
    object_on(kind.clone(), node)
}

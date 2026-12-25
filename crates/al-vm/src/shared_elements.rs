//! What the interpreter does with an array whose elements are one object (al-builtins `shared_elements.rs`, the owner of the
//! rule; assumption `array-elements-share-one-object`): reading, storing and clearing an element, and `ClearAll`. A Notification
//! variable that a by-value argument or a Variant shares takes the content of `:=` as an element does.
//!
//! Entry: `Session::store_into_shared_element`, `Session::clear_shared_elements`, `Session::assign_notification`.

use crate::var_option::Store;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::Signal;
use al_builtins::shared_elements as shared;
use al_builtins::value::{LibraryValue, RtType, Value};
use al_ir::{ObjKind, Place};
use std::cell::RefCell;
use std::rc::Rc;

type Cells = Rc<RefCell<Vec<Value>>>;

/// The row of a two-dimensional array as an argument: a copy, which goes back into the row when the parameter is a `var` one.
pub(crate) fn row(arr: &Cells, start: usize, len: usize) -> Value {
    let row = Rc::new(RefCell::new(arr.borrow()[start..start + len].to_vec()));
    if row.borrow().first().is_some_and(shared::is_of_shared_type) {
        shared::note_copy(arr, &row);
    }
    Value::Array(row)
}

/// Whether a reset of the globals of `o` keeps global `i`, which holds `v`: an array whose elements are one object gives them
/// that object back. The resets: `ClearAll` in the object, in its base object or in its extension
/// (corpus-pr2103:"LRE TextBuilder Tests"/Global_ClearElement_ClearAll,
/// corpus-pr2811:"COL ASO TB Tests"/TextBuilder_ClearAll_InTableExtension_BaseAndExtensionArray and its siblings),
/// a reset of a codeunit in place (`TextBuilder_ClearAll_InOwnerOfSharedCodeunit`),
/// `Clear` and `Reset` of a record (corpus-pr2811:"COL ASO TB Tests"/TextBuilder_ResetAndInit_Table_BaseAndExtensionArray),
/// and that of the source table's globals when a page validates or saves its record
/// (corpus-pr2811:"COL ASO TB Tests"/TextBuilder_Page_SetValueAfterFill_ArrayOfSourceTable, `..._SaveAfterFill_...`,
/// `..._NewRowKeySetByAction_...`, `..._NewRowKeyTyped_...`).
/// In an object of another kind the global becomes a new array, as before.
pub(crate) fn reset_keeps(o: &al_ir::Object, i: usize, v: &Value) -> bool {
    use ObjKind::{Codeunit, Page, PageExtension, Report, Table, TableExtension};
    match v {
        Value::Array(a)
            if matches!(
                o.kind,
                Codeunit | Table | TableExtension | Page | PageExtension | Report
            ) && shared::is_shared_array(&o.globals[i].ty) =>
        {
            shared::clear(a);
            true
        }
        _ => false,
    }
}

/// Gives the object in `now` the content of the Notification `v`. False when they are no two Notifications.
fn notification_takes(now: &Value, v: &Value) -> bool {
    let (Value::Library(LibraryKind::Notification, held), Value::Library(LibraryKind::Notification, new)) = (now, v)
    else {
        return false;
    };
    if !Rc::ptr_eq(held, new) {
        let content = match &*new.borrow() {
            LibraryValue::Notification(n) => LibraryValue::Notification(n.clone()),
            _ => LibraryValue::Empty,
        };
        *held.borrow_mut() = content;
    }
    true
}

impl Session {
    /// `v` was read from an element of `base`: the test sees whether the elements are one object.
    #[inline]
    pub(crate) fn note_shared_element_read(&self, v: &Value, base: &Place, f: &Frame) {
        if shared::is_of_shared_type(v) && shared::is_shared_array(&self.place_type(base, f)) {
            assume(Assumption::ArrayElementsShareOneObject);
        }
    }

    /// `ClearAll` in a codeunit gives its codeunit variable the instance `new`; the arrays of `old` whose elements are one
    /// object go into it with that object
    /// (corpus-pr2811:"COL ASO TB Tests"/TextBuilder_ClearAll_InOwnerOfOwnCodeunit). `Clear` of the variable does not
    /// (`..._ClearInstance_NewArray`).
    pub(crate) fn keep_nested_shared_arrays(&mut self, old: &Value, new: &Value) {
        let (Value::Codeunit(old), Value::Codeunit(new)) = (old, new) else {
            return;
        };
        let object = old.borrow().object as usize;
        if Rc::ptr_eq(old, new) || !old.borrow().initialized || !self.plain_codeunit(object) {
            return;
        }
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        for i in 0..o.globals.len() {
            let v = old.borrow().globals[i].clone();
            if reset_keeps(o, i, &v) {
                self.ensure_initialized(new);
                new.borrow_mut().globals[i] = v;
            }
        }
    }

    /// Elements of `arr`, the array or the row at `p`, are about to get other objects. An array of Variant is no such array,
    /// whatever it holds.
    pub(crate) fn note_replacing(&self, arr: &Cells, p: &Place, f: &Frame) {
        let ty = self.place_type(p, f);
        // The type of a row is that of its elements.
        if shared::is_shared_array(&ty) || matches!(ty, RtType::Library(_)) {
            shared::replacing(arr);
        }
    }

    /// `v` goes into element `flat` of `arr`, the array at `base`. True when nothing is left to store: the element holds this
    /// object already (the write-back of a `var` argument or a receiver, `A[1] := A[2]`), or `v` is a Notification that `:=`
    /// copied into the element's object, so that every element shows it (`Assign_FromVariable` `a2`, `Assign_ThenClear` `b1`).
    pub(crate) fn store_into_shared_element(
        &self,
        arr: &Cells,
        flat: usize,
        v: &Value,
        how: Store,
        base: &Place,
        f: &Frame,
    ) -> Result<bool, Signal> {
        if !shared::is_of_shared_type(v) {
            return Ok(false);
        }
        let RtType::Array(_, el) = self.place_type(base, f) else {
            return Ok(false);
        };
        if !matches!(*el, RtType::Library(_)) {
            return Ok(false);
        }
        let now = arr.borrow()[flat].clone();
        let (Value::Library(_, held), Value::Library(_, new)) = (&now, v) else {
            return Ok(false);
        };
        if Rc::ptr_eq(held, new) || (how.assigns() && notification_takes(&now, v)) {
            return Ok(true);
        }
        shared::replacing(arr);
        Ok(false)
    }

    /// `p := v` for a Notification variable: its object takes the content, so a by-value argument it came from and a Variant
    /// that holds it show the new content (corpus-pr2811:"COL ASO NT Tests"/Notification_ValueParameter_Variable_Assign_InCallee,
    /// corpus-pr2811:"COL ASO NT Tests"/Notification_Variant_FollowsAssignedVariable). False when `p` is no such variable; an element has
    /// [`Self::store_into_shared_element`].
    pub(crate) fn assign_notification(&mut self, p: &Place, v: &Value, f: &mut Frame) -> Result<bool, Signal> {
        if !matches!(v, Value::Library(LibraryKind::Notification, _))
            || !matches!(self.place_type(p, f), RtType::Library(_))
        {
            return Ok(false);
        }
        let now = match p {
            Place::Local(i) => f.locals[*i].clone(),
            Place::Global(i) => {
                self.alias_access(*i, f)?;
                f.instance.borrow().globals[*i].clone()
            }
            Place::BaseGlobal(_) | Place::ExtGlobal(..) | Place::RecGlobal(..) => self.read(p, f)?,
            Place::Index(..) | Place::Field(..) => return Ok(false),
        };
        // The variable and `now` hold it; anything more is another holder.
        if matches!(&now, Value::Library(_, held) if Rc::strong_count(held) > 2) {
            assume(Assumption::ArrayElementsShareOneObject);
        }
        Ok(notification_takes(&now, v))
    }

    /// `Clear` of the array at `p`, or of its element `p`, which holds `v`. False when it is no such array.
    pub(crate) fn clear_shared_elements(&mut self, p: &Place, v: &Value, f: &mut Frame) -> Result<bool, Signal> {
        match v {
            Value::Array(a) if shared::is_shared_array(&self.place_type(p, f)) => {
                shared::clear(a);
                Ok(true)
            }
            // A row of a multi-dimensional array (corpus-pr2811:"COL ASO TB Tests"/TextBuilder_Row_ClearRow_AfterReplacedElement).
            Value::Array(_) => {
                let Place::Index(base, idx) = p else { return Ok(false) };
                if !shared::is_shared_array(&self.place_type(base, f)) {
                    return Ok(false);
                }
                let Some((arr, start, len)) = self.row_range(base, idx, f)? else {
                    return Ok(false);
                };
                (start..start + len).for_each(|i| shared::clear_element(&arr, i));
                Ok(true)
            }
            Value::Library(..) if shared::is_of_shared_type(v) => {
                let Place::Index(base, idx) = p else { return Ok(false) };
                if !shared::is_shared_array(&self.place_type(base, f)) {
                    return Ok(false);
                }
                let (arr, flat) = self.element(base, idx, false, f)?;
                shared::clear_element(&arr, flat);
                Ok(true)
            }
            _ => Ok(false),
        }
    }
}

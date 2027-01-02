//! Arrays whose elements are one object: an array of TextBuilder, Notification, XmlDocument, ErrorInfo or
//! XmlNamespaceManager (assumption `array-elements-share-one-object`, al-runner issue 10653). `Write1_Read` and the like below name tests of
//! corpus-pr2103:"LRE TextBuilder Tests" and its siblings for the other types, `TextBuilder_...` tests of
//! corpus-pr2811:"COL ASO TB Tests" and its siblings, which name the same tests for their type.
//!
//! Such an array has one default object. Every element starts as it, so a write through one element shows in all of them, and
//! `Clear` of an element, of the array or `ClearAll` gives an element that object back with the content it has. `:=` puts
//! another object into one element, except for a Notification, whose content it copies into the element's object.
//!
//! While no element was replaced, the default object is the one every element holds and nothing is noted. The first
//! replacement notes it ([`replacing`]). A copy of an array (a by-value parameter, a row as an argument) holds the same objects
//! and has the same default object ([`note_copy`]).
//!
//! Entry points: [`share`] (a new array), [`clear`], [`clear_element`], [`replacing`]. The interpreter's side is al-vm
//! `shared_elements.rs`.

use crate::library_kind::LibraryKind;
use crate::value::{RtType, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

type Cells = RefCell<Vec<Value>>;

/// The default objects of the arrays an element of which was replaced, and of copies of those, by address.
#[derive(Default)]
struct Noted {
    arrays: HashMap<usize, (Weak<Cells>, Value)>,
    /// The number of notes at which those of dropped arrays go.
    sweep_at: usize,
}

thread_local! {
    static NOTED: RefCell<Noted> = RefCell::default();
}

impl Noted {
    /// Notes the default object of `a`, unless it is noted already. The `Weak` keeps the address from being used again.
    fn note(&mut self, a: &Rc<Cells>, default: Value) {
        if self.arrays.len() >= self.sweep_at {
            self.arrays.retain(|_, (w, _)| w.strong_count() > 0);
            self.sweep_at = (self.arrays.len() * 2).max(64);
        }
        self.arrays
            .entry(Rc::as_ptr(a) as usize)
            .or_insert_with(|| (Rc::downgrade(a), default));
    }
}

fn shares(kind: &LibraryKind) -> bool {
    matches!(
        kind,
        LibraryKind::TextBuilder
            | LibraryKind::Notification
            | LibraryKind::XmlDocument
            | LibraryKind::ErrorInfo
            | LibraryKind::XmlNamespaceManager
    )
}

/// Whether `v` is an object of a type whose arrays share it. An array of Variant can hold one too: ask [`is_shared_array`].
pub fn is_of_shared_type(v: &Value) -> bool {
    matches!(v, Value::Library(kind, _) if shares(kind))
}

/// Whether `ty` is an array whose elements are one object.
pub fn is_shared_array(ty: &RtType) -> bool {
    matches!(ty, RtType::Array(_, el) if matches!(&**el, RtType::Library(kind) if shares(kind)))
}

/// The elements of a new array: one object for all of them (`Write1_Read`, `MultiDimensional`).
/// Whether an array of XmlNameTable shares its table too is not measured: `xml::share_array_elements`.
pub fn share(cells: &mut [Value]) {
    crate::xml::share_array_elements(cells);
    if let Some(first) = cells.first().filter(|v| is_of_shared_type(v)).cloned() {
        cells.fill(first);
    }
}

/// An element of `a` is about to get another object: `Clear` gives it the one it has now back (`Assign_ThenClear`).
pub fn replacing(a: &Rc<Cells>) {
    let first = a.borrow().first().filter(|v| is_of_shared_type(v)).cloned();
    if let Some(first) = first {
        NOTED.with(|n| n.borrow_mut().note(a, first));
    }
}

/// The default object of `a`, when an element of it was replaced. Otherwise every element is it.
fn noted_default(a: &Rc<Cells>) -> Option<Value> {
    NOTED.with(|n| n.borrow().arrays.get(&(Rc::as_ptr(a) as usize)).map(|(_, d)| d.clone()))
}

/// `copy` holds the elements of `a`, or a row of them: `Clear` gives it the default object of `a` back
/// (`TextBuilder_ValueParameter_ClearArray_InCallee`, `TextBuilder_ValueParameter_ReplacedByCaller_InCallee`,
/// `TextBuilder_Row_ClearInCallee`).
pub fn note_copy(a: &Rc<Cells>, copy: &Rc<Cells>) {
    if let Some(default) = noted_default(a) {
        NOTED.with(|n| n.borrow_mut().note(copy, default));
    }
}

/// Whether an element of `a` was replaced, so that its elements alone do not tell its default object.
pub fn is_noted(a: &Rc<Cells>) -> bool {
    noted_default(a).is_some()
}

/// `Clear` of element `i` of `a`, an array whose elements are one object (`Write1_ClearElement1`, `Assign_ThenClear`).
pub fn clear_element(a: &Rc<Cells>, i: usize) {
    if let Some(default) = noted_default(a)
        && let Some(element) = a.borrow_mut().get_mut(i)
    {
        *element = default;
    }
}

/// `Clear` of the array `a` (`Write1_ClearArray`) and, for a global, `ClearAll` (`Global_ClearElement_ClearAll`).
pub fn clear(a: &Rc<Cells>) {
    let n = a.borrow().len();
    (0..n).for_each(|i| clear_element(a, i));
}

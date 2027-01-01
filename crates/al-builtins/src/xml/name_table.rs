//! `XmlNameTable`: which names a table holds, and its natives.
//!
//! A table only grows: `Add` puts a name into it, a namespace manager that takes it adds [`MANAGER_NAMES`], and `AddNamespace` on
//! that manager adds the prefix and the namespace. RemoveNamespace and PopScope leave them in. What it starts with:
//! - a variable: nothing but the empty name;
//! - the table of a manager that was given none: [`MANAGER_NAMES`] and what the manager declared;
//! - `XmlDocument.NameTable()` of a document read as `<a/>` ([`lone_root`]): the empty name, the element's name and the two reserved
//!   namespaces. Each call returns a table of its own.
//!
//! The table of any other document holds more names than these, so `Get` answers there only for a name that was added since.
//!
//! Pinned by corpus:"LT XmT XPath Namespaces"/NameTable_Basics, Y29_NameTable_AssignForm_SharesTheTable and
//! Y29_NameTable_AssignForm_FromAnotherManager. The rest is measured by corpus PR 2676 and runs under
//! `xml-name-table-names` ([`NameTable::pinned`] tells them apart).

use super::format_node::lone_root;
use super::*;
use crate::assumptions::{Assumption, assume};
use crate::library_kind::LibraryKind;

/// The names every namespace manager adds to its table.
const MANAGER_NAMES: [&str; 5] = ["", "xml", "xmlns", XML_URI, XMLNS_URI];

/// The contents of an `XmlNameTable`.
#[derive(Debug, Clone, PartialEq)]
pub struct NameTable {
    /// The names it started with, and those of [`MANAGER_NAMES`] once a manager took it.
    initial: Vec<String>,
    /// The names `Add` or a manager's `AddNamespace` put there.
    added: Vec<String>,
    /// Whether `initial` and `added` are all the names it holds.
    complete: bool,
    /// Whether it went through a step only the open probe measures, so every read of it is the probe's: it is or was a variable's
    /// or a manager's own table that a manager has, `Add` put a name into the table of a document or a manager, its manager
    /// removed a declaration or opened a scope, or its variable was cleared.
    probed: bool,
    /// Whether `NameTable()` of a document or a manager just gave it back. The first `:=` after that is no copy of a variable
    /// (corpus:"LT XmT XPath Namespaces"/Y29_NameTable_AssignForm_SharesTheTable `assign_mgr_table`).
    fresh: bool,
    /// Whether it went where no test reads it: into a List or a Dictionary, itself or with a manager that has it, or through a
    /// parameter, a `CopyArray` or a `Clear` of the array it is in.
    collected: bool,
    /// Whether it is the table of array elements nobody assigned (`array_elements`), which only `Get` reads.
    element: bool,
    /// Whether it is the table a `Clear` left.
    cleared: bool,
}

impl NameTable {
    fn new<S: Into<String>>(initial: impl IntoIterator<Item = S>, complete: bool) -> NameTable {
        NameTable {
            initial: initial.into_iter().map(Into::into).collect(),
            added: Vec::new(),
            complete,
            probed: false,
            fresh: false,
            collected: false,
            element: false,
            cleared: false,
        }
    }

    /// Whether the table holds `name`; `None` where no test measures it.
    fn holds(&self, name: &str) -> Option<bool> {
        let known = |names: &[String]| names.iter().any(|n| n == name);
        if known(&self.initial) || known(&self.added) {
            Some(true)
        } else {
            self.complete.then_some(false)
        }
    }

    /// Whether the pinned corpus asks this: a name that was added (not the empty one, which `Add` only gives back there), or one of the two missing names it asks for, `abc` on a
    /// never-used variable (NameTable_Basics `get_missing`) and `urn:q-y29` on the table of `<a/>`
    /// (Y29_NameTable_AssignForm_SharesTheTable `none_doc_table`), before a name is added.
    fn pinned(&self, name: &str) -> bool {
        if self.probed {
            return false;
        }
        let missing: &[&str] = match name {
            "abc" => &[""],
            "urn:q-y29" => &["", "a", XML_URI, XMLNS_URI],
            _ => &[],
        };
        (!name.is_empty() && self.added.iter().any(|n| n == name))
            || (self.added.is_empty() && !missing.is_empty() && self.initial == missing)
    }

    fn add(&mut self, name: &str) {
        if !self.added.iter().any(|n| n == name) {
            self.added.push(name.to_string());
        }
    }

    /// The bytes of the names it holds (a size estimate).
    pub fn heap_bytes(&self) -> usize {
        self.initial.iter().chain(&self.added).map(String::len).sum()
    }
}

fn cell_of(table: NameTable) -> Handle {
    Rc::new(RefCell::new(LibraryValue::XmlNameTable(table)))
}

/// The table of a namespace manager that was given none.
pub(super) fn managers_own() -> Handle {
    let mut table = NameTable::new(MANAGER_NAMES, true);
    table.probed = true;
    cell_of(table)
}

/// The table of a cleared variable: a never-used one, which only the open probe reads
/// (corpus PR 2676, XmlNamespaceManager_NameTable_OwnTable_IsSharedAndKeepsRemovedNames `after_clear`).
pub(crate) fn cleared() -> Handle {
    let mut table = NameTable::new([""], true);
    table.probed = true;
    table.cleared = true;
    cell_of(table)
}

/// Runs `f` on the table in `h`; a variable nobody assigned gets a table of its own.
fn with_table<R>(h: &Handle, f: impl FnOnce(&mut NameTable) -> R) -> Result<R, Signal> {
    let mut b = h.borrow_mut();
    if matches!(&*b, LibraryValue::Empty) {
        *b = LibraryValue::XmlNameTable(NameTable::new([""], true));
    }
    match &mut *b {
        LibraryValue::XmlNameTable(t) => Ok(f(t)),
        _ => unsupported("an XmlNameTable method on something else"),
    }
}

/// `v` is stored, by `:=` (`assign`) or as what a builtin leaves in its argument. `:=`: unless `NameTable()` just gave it back, a
/// variable has the table already, and the two share it. No test reads an array element (`element`) that gets a cleared table, by `Clear` or from a
/// `var` parameter that was cleared.
pub fn note_stored(v: &Value, assign: bool, element: bool) {
    if element {
        super::manager::mark_element(v);
    }
    if let (true, Value::Library(LibraryKind::XmlNameTable, h)) = (element, v) {
        let _ = with_table(h, |t| t.collected |= t.cleared);
    }
    if assign {
        mark_shared(v, true);
    }
}

/// The elements of a new array of XmlNameTable have one table. Whether BC shares it as it does the managers of an array is not
/// measured, so `Add` on it refuses, and it stays without a name for every element whichever way it is. The probe reads such an
/// element beside an assigned one (corpus PR 2676, XmlNameTable_Copy_SharesTheTable `ArrayElement`).
pub fn share_array_elements(cells: &mut [Value]) {
    // Managers keep a cell each here and are marked as elements ([`super::manager::mark_element`]).
    if let Some(Value::Library(LibraryKind::XmlNamespaceManager, _)) = cells.first() {
        cells.iter().for_each(super::manager::mark_element);
    }
    if let Some(Value::Library(LibraryKind::XmlNameTable, _)) = cells.first() {
        let mut table = NameTable::new([""], true);
        table.element = true;
        table.probed = true;
        cells.fill(Value::Library(LibraryKind::XmlNameTable, cell_of(table)));
    }
}

/// `v` goes into a parameter or comes back from a procedure: it is the caller's own table or manager.
pub fn note_handed(v: &Value) {
    mark_shared(v, false);
}

/// `v` goes into a List or a Dictionary, which keeps the variable's own table or manager. A manager is read through the open
/// probe (corpus PR 2739, XmlNamespaceManager_InList_IsTheVariablesManager, XmlNamespaceManager_InDictionary_IsTheVariablesManager);
/// `Get` and `Add` on a table refuse.
/// The same for an element of an array that is handed over, copied or cleared as a whole.
pub(crate) fn note_collected(v: &Value) {
    match v {
        Value::Library(LibraryKind::XmlNameTable, h) => mark_collected(h),
        Value::Library(LibraryKind::XmlNamespaceManager, h) => super::manager::mark_collected_manager(h),
        _ => {}
    }
}

/// The table `h` went into a collection, itself or with its manager.
pub(super) fn mark_collected(h: &Handle) {
    // An `XmlNameTable` value never holds anything else, so there is no error to pass on.
    let _ = with_table(h, |t| t.collected = true);
}

/// Only the open probe reads a table or a manager after such a step (corpus PR 2676, XmlNameTable_Copy_SharesTheTable and
/// XmlNamespaceManager_Copy_SharesTheManager), so every later read is the probe's.
fn mark_shared(v: &Value, fresh_is_pinned: bool) {
    match v {
        Value::Library(LibraryKind::XmlNameTable, h) => {
            // An `XmlNameTable` value never holds anything else, so there is no error to pass on.
            let _ = with_table(h, |t| {
                let fresh = std::mem::take(&mut t.fresh);
                t.probed |= !(fresh && fresh_is_pinned);
            });
        }
        Value::Library(LibraryKind::XmlNamespaceManager, h) => super::manager::mark_copied(h),
        Value::Array(items) => {
            let items = items.borrow();
            if matches!(items.first(), Some(Value::Library(..) | Value::Array(_))) {
                items.iter().for_each(note_collected);
            }
        }
        _ => {}
    }
}

fn handle_of(v: Option<&Value>) -> Result<Handle, Signal> {
    match v {
        Some(Value::Library(name, h)) if name.as_str() == "XmlNameTable" => Ok(h.clone()),
        _ => unsupported("an XmlNameTable method on something else"),
    }
}

/// The table a method is called on.
fn receiver(v: Option<&Value>) -> Result<Handle, Signal> {
    let h = handle_of(v)?;
    let collected = with_table(&h, |t| {
        t.fresh = false;
        t.collected
    })?;
    if collected {
        return unsupported(
            "XmlNameTable.Get and Add on a table that was in a List, a Dictionary or an array handed over as a whole (not pinned)",
        );
    }
    Ok(h)
}

/// Whether `v` holds the table of a document that no manager took and nothing was added to.
pub(super) fn is_new_document_table(v: &Value) -> bool {
    matches!(v, Value::Library(_, h) if matches!(&*h.borrow(), LibraryValue::XmlNameTable(t)
        if t.added.is_empty() && !t.collected && !t.initial.iter().any(|n| n == "xmlns") && t.initial != [""]))
}

/// A manager takes the table `v`: it adds [`MANAGER_NAMES`] and shares the table from then on.
pub(super) fn take(v: &Value) -> Result<Handle, Signal> {
    let h = handle_of(Some(v))?;
    with_table(&h, |t| {
        t.fresh = false;
        t.probed |= t.initial == [""];
        t.collected |= t.element;
        for name in MANAGER_NAMES {
            if t.holds(name) != Some(true) {
                t.initial.push(name.to_string());
            }
        }
    })?;
    Ok(h)
}

/// A manager's `NameTable()` gives the table it holds back.
pub(super) fn mark_fresh(table: &Handle) -> Result<(), Signal> {
    with_table(table, |t| t.fresh = true)
}

/// `AddNamespace` adds its prefix and its namespace to the manager's table.
pub(super) fn add_declared(table: &Handle, prefix: &str, uri: &str) -> Result<(), Signal> {
    with_table(table, |t| {
        t.add(prefix);
        t.add(uri);
    })
}

/// The manager opened a scope or removed a declaration: what its table holds from now on is the probe's.
pub(super) fn mark_probed(table: &Handle) -> Result<(), Signal> {
    with_table(table, |t| t.probed = true)
}

/// `XmlDocument.NameTable()`: a table of its own for each call (see the module header).
pub(super) fn name_table(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let root = lone_root(&recv(r)?).map(|root| {
        with(&root, |d| match d {
            XData::Element { local, .. } => local.clone(),
            _ => String::new(),
        })
    });
    let mut table = match &root {
        Some(name) => NameTable::new(["", name, XML_URI, XMLNS_URI], true),
        None => NameTable::new([""; 0], false),
    };
    table.fresh = true;
    Ok(Value::Library("XmlNameTable".into(), cell_of(table)))
}

/// `XmlNameTable.Add(Name)`: the name comes back, the empty one too (corpus:"LT XmT XPath Namespaces"/NameTable_Basics `add`,
/// `add_empty`, `add_again`: a variable no manager has).
pub(super) fn table_add(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    let h = receiver(r.as_deref())?;
    if matches!(with_table(&h, |t| t.element), Ok(true)) {
        return unsupported("XmlNameTable.Add on an array element nobody assigned (not pinned)");
    }
    with_table(&h, |t| {
        if t.initial != [""] {
            assume(Assumption::XmlNameTableNames);
            t.probed = true;
        }
        t.add(&name);
    })?;
    Ok(Value::Text(name.into()))
}

/// `XmlNameTable.Get(Name, var Result)`: Yes and the name, or No with the variable left as it is
/// (corpus:"LT XmT XPath Namespaces"/NameTable_Basics `get_missing`, `get_present`). As a statement a missing name raises.
pub(super) fn table_get(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    let (holds, pinned) = with_table(&receiver(r.as_deref())?, |t| (t.holds(&name), t.pinned(&name)))?;
    let Some(holds) = holds else {
        return unsupported(
            "XmlNameTable.Get of a name on the table of a document that is more than one element (not pinned)",
        );
    };
    if !pinned || !c.ret_used() || (!holds && !arg_text(a, 1)?.is_empty()) {
        assume(Assumption::XmlNameTableNames);
    }
    if holds {
        a[1] = Value::Text(name.into());
    } else if !c.ret_used() {
        return Err(error(
            format!("The key '{name}' could not be found in the collection."),
            "KeyNotFound",
        ));
    }
    Ok(Value::Boolean(holds))
}

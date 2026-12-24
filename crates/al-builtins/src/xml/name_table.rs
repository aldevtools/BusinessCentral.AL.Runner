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
    /// Whether its manager's `NameTable()` just gave it back, and how many variables took it that way
    /// (corpus:"LT XmT XPath Namespaces"/Y29_NameTable_AssignForm_SharesTheTable `assign_mgr_table`: no copy of a variable).
    given_back: bool,
    takers: usize,
}

impl NameTable {
    fn new<S: Into<String>>(initial: impl IntoIterator<Item = S>, complete: bool) -> NameTable {
        NameTable {
            initial: initial.into_iter().map(Into::into).collect(),
            added: Vec::new(),
            complete,
            probed: false,
            given_back: false,
            takers: 0,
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

/// More than one variable has the table `h`, or a procedure gave it back: they share it, which only the open probe measures
/// (corpus PR 2676, XmlNameTable_Copy_SharesTheTable), so every later read is the probe's. `one` is the number of handles a table
/// has at this point when one variable holds it; a manager that has the table holds one more.
fn mark_if_copied(h: &Handle, one: usize) {
    let holders = Rc::strong_count(h);
    if let LibraryValue::XmlNameTable(t) = &mut *h.borrow_mut() {
        let managed = usize::from(t.initial.iter().any(|n| n == "xmlns"));
        // A table no builtin gave back comes from a variable, whatever holds it now.
        t.probed |= holders > one + managed + t.takers || (t.initial == [""] && holders != one);
    }
}

/// `:=` puts the table in `h` into a variable, an array element or a Variant.
fn table_assigned(h: &Handle) {
    let given_back = with_table(h, |t| {
        t.takers += usize::from(t.given_back);
        std::mem::take(&mut t.given_back)
    });
    if matches!(given_back, Ok(true)) {
        return;
    }
    let of_variable = matches!(with_table(h, |t| t.initial == [""]), Ok(true));
    // The value on its way is the only handle of a table that `NameTable()` just gave back.
    mark_if_copied(h, usize::from(!of_variable));
}

/// `:=` stores `v`: an `XmlNameTable` or an `XmlNamespaceManager` is shared with the variable it comes from.
pub fn note_assigned(v: &Value) {
    match v {
        Value::Library(LibraryKind::XmlNameTable, h) => table_assigned(h),
        Value::Library(LibraryKind::XmlNamespaceManager, h) => super::manager::manager_assigned(h),
        _ => {}
    }
}

fn handle_of(v: Option<&Value>) -> Result<Handle, Signal> {
    match v {
        Some(Value::Library(name, h)) if name.as_str() == "XmlNameTable" => Ok(h.clone()),
        _ => unsupported("an XmlNameTable method on something else"),
    }
}

/// The table a method is called on: its variable and the value the method was given hold it.
fn receiver(v: Option<&Value>) -> Result<Handle, Signal> {
    let h = handle_of(v)?;
    with_table(&h, |t| t.given_back = false)?;
    // `h` is the third handle.
    mark_if_copied(&h, 3);
    Ok(h)
}

/// Whether `v` holds the table of a document that no manager took and nothing was added to.
pub(super) fn is_new_document_table(v: &Value) -> bool {
    matches!(v, Value::Library(_, h) if matches!(&*h.borrow(), LibraryValue::XmlNameTable(t)
        if t.added.is_empty() && !t.initial.iter().any(|n| n == "xmlns") && t.initial != [""]))
}

/// A manager takes the table `v`: it adds [`MANAGER_NAMES`] and shares the table from then on.
pub(super) fn take(v: &Value) -> Result<Handle, Signal> {
    let h = handle_of(Some(v))?;
    with_table(&h, |t| {
        t.given_back = false;
        t.probed |= t.initial == [""];
        for name in MANAGER_NAMES {
            if t.holds(name) != Some(true) {
                t.initial.push(name.to_string());
            }
        }
    })?;
    Ok(h)
}

/// A manager's `NameTable()` gives the table it holds back.
pub(super) fn mark_given_back(table: &Handle) -> Result<(), Signal> {
    with_table(table, |t| t.given_back = true)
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
    let table = match &root {
        Some(name) => NameTable::new(["", name, XML_URI, XMLNS_URI], true),
        None => NameTable::new([""; 0], false),
    };
    Ok(Value::Library("XmlNameTable".into(), cell_of(table)))
}

/// `XmlNameTable.Add(Name)`: the name comes back, the empty one too (corpus:"LT XmT XPath Namespaces"/NameTable_Basics `add`,
/// `add_empty`, `add_again`: a variable no manager has).
pub(super) fn table_add(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    let h = receiver(r.as_deref())?;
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

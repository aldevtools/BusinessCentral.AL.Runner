//! `XmlNameTable`: which names a table is known to hold, and its natives.
//!
//! The corpus measures four states, and `Get` answers only for them (corpus:"LT XmT XPath Namespaces"):
//! - a variable no namespace manager has (NameTable_Basics): it holds what `Add` put there, and one nobody added to holds nothing;
//! - the table `XmlDocument.NameTable()` returns for a document that is one element alone (Y29_NameTable_AssignForm_SharesTheTable
//!   `assign_doc_table`, `call_doc_table`, `none_doc_table`): a name that is not the element's is not in it. Each call returns a
//!   table of its own, so what a manager adds to one table does not show in the next;
//! - such a table after `XmlNamespaceManager.NameTable` took it: manager and variable share it, and `AddNamespace` adds the prefix
//!   and the namespace (`assign_var_table`, `assign_mgr_table`);
//! - the same table given to a second manager (Y29_NameTable_AssignForm_FromAnotherManager `a_table_has_s`).
//!
//! Every other question refuses.

use super::format_node::lone_root;
use super::*;

/// Where a name table comes from.
#[derive(Debug, Clone, PartialEq)]
enum Source {
    /// An `XmlNameTable` variable, used before anything was assigned to it.
    Variable,
    /// `XmlDocument.NameTable()`; the name of the document's element when the document is that element alone ([`lone_root`]).
    Document(Option<String>),
}

/// The contents of an `XmlNameTable`, as far as they are measured.
#[derive(Debug, Clone, PartialEq)]
pub struct NameTable {
    source: Source,
    /// The names `Add` or a manager's `AddNamespace` put there.
    added: Vec<String>,
    /// Whether an `XmlNamespaceManager` took the table.
    managed: bool,
}

impl NameTable {
    fn new(source: Source) -> NameTable {
        NameTable {
            source,
            added: Vec::new(),
            managed: false,
        }
    }

    /// Whether the table holds `name`; `None` where no test measures it. The empty name is measured for `Add` only.
    fn holds(&self, name: &str) -> Option<bool> {
        if name.is_empty() {
            return None;
        }
        let added = self.added.iter().any(|n| n == name);
        match (&self.source, self.managed) {
            (Source::Variable, false) if added => Some(true),
            (Source::Variable, false) if self.added.is_empty() => Some(false),
            (Source::Document(Some(root)), false) if root != name && !is_reserved(name) => Some(false),
            (Source::Document(_), true) if added => Some(true),
            _ => None,
        }
    }

    fn add(&mut self, name: &str) {
        if !self.added.iter().any(|n| n == name) {
            self.added.push(name.to_string());
        }
    }

    /// The bytes of the names it holds (a size estimate).
    pub fn heap_bytes(&self) -> usize {
        self.added.iter().map(String::len).sum()
    }
}

/// The prefixes and namespaces every XML reader and namespace manager knows: whether a table holds them is not measured.
fn is_reserved(name: &str) -> bool {
    matches!(name, "xml" | "xmlns" | XML_URI | XMLNS_URI)
}

/// Runs `f` on the table in `h`; a variable nobody assigned gets an empty table of its own.
fn with_table<R>(h: &Handle, f: impl FnOnce(&mut NameTable) -> R) -> Result<R, Signal> {
    let mut b = h.borrow_mut();
    if matches!(&*b, LibraryValue::Empty) {
        *b = LibraryValue::XmlNameTable(NameTable::new(Source::Variable));
    }
    match &mut *b {
        LibraryValue::XmlNameTable(t) => Ok(f(t)),
        _ => unsupported("an XmlNameTable method on something else"),
    }
}

fn handle_of(v: Option<&Value>) -> Result<Handle, Signal> {
    match v {
        Some(Value::Library(name, h)) if name.as_str() == "XmlNameTable" => Ok(h.clone()),
        _ => unsupported("an XmlNameTable method on something else"),
    }
}

/// A manager takes the table `v`. Returns the shared table and whether it came from a document and no manager had it before.
pub(super) fn take(v: &Value) -> Result<(Handle, bool), Signal> {
    let h = handle_of(Some(v))?;
    let fresh = with_table(&h, |t| {
        let fresh = matches!(t.source, Source::Document(_)) && !t.managed;
        t.managed = true;
        fresh
    })?;
    Ok((h, fresh))
}

/// `AddNamespace` adds its prefix and its namespace to the manager's table.
pub(super) fn add_declared(table: &Handle, prefix: &str, uri: &str) -> Result<(), Signal> {
    with_table(table, |t| {
        t.add(prefix);
        t.add(uri);
    })
}

/// The manager changed its declarations in a way no test reads the table after: its names are not known any more.
pub(super) fn forget_names(table: &Handle) -> Result<(), Signal> {
    with_table(table, |t| t.added.clear())
}

/// `XmlDocument.NameTable()`: a table of its own for each call (see the module header).
pub(super) fn name_table(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let root = lone_root(&recv(r)?).map(|root| {
        with(&root, |d| match d {
            XData::Element { local, .. } => local.clone(),
            _ => String::new(),
        })
    });
    Ok(Value::Library(
        "XmlNameTable".into(),
        Rc::new(RefCell::new(LibraryValue::XmlNameTable(NameTable::new(
            Source::Document(root),
        )))),
    ))
}

/// `XmlNameTable.Add(Name)` on a variable no manager has: the name comes back, the empty one too
/// (corpus:"LT XmT XPath Namespaces"/NameTable_Basics `add`, `add_empty`, `add_again`).
pub(super) fn table_add(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    let known = with_table(&handle_of(r.as_deref())?, |t| {
        let known = t.source == Source::Variable && !t.managed;
        if known {
            t.add(&name);
        }
        known
    })?;
    if !known {
        return unsupported("XmlNameTable.Add on the table of a document or a namespace manager (not pinned)");
    }
    Ok(Value::Text(name.into()))
}

/// `XmlNameTable.Get(Name, var Result)` with its result used: Yes and the name, or No with the empty variable left empty
/// (corpus:"LT XmT XPath Namespaces"/NameTable_Basics `get_missing`, `get_present`; the other states: [`NameTable::holds`]).
pub(super) fn table_get(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    if !c.ret_used() {
        return unsupported("XmlNameTable.Get with its result unused (not pinned)");
    }
    match with_table(&handle_of(r.as_deref())?, |t| t.holds(&name))? {
        Some(true) => {
            a[1] = Value::Text(name.into());
            Ok(Value::Boolean(true))
        }
        Some(false) if arg_text(a, 1)?.is_empty() => Ok(Value::Boolean(false)),
        Some(false) => unsupported("XmlNameTable.Get of a missing name into a variable that holds a text (not pinned)"),
        None => unsupported("XmlNameTable.Get in a state of the table, or of a name, that is not pinned"),
    }
}

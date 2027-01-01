//! `XmlNamespaceManager`: scopes and natives.

use super::*;
use crate::assumptions::{Assumption, assume};
use std::cell::Cell;
use std::rc::Rc;

/// One namespace declaration of an `XmlNamespaceManager`: its prefix, its namespace (None once RemoveNamespace dropped it) and
/// the scope it was made in.
#[derive(Debug, Clone, PartialEq)]
pub struct NsDecl {
    prefix: String,
    uri: Option<String>,
    scope: u32,
}

/// The declarations of an `XmlNamespaceManager` and its scope depth (0 before any PushScope). The behavior is pinned by
/// corpus:"LT P104 NsManager" (BC 27, 28, 29); each method cites its tests.
#[derive(Debug, Clone)]
pub struct NsScopes {
    decls: Vec<NsDecl>,
    scope: u32,
    /// Its XmlNameTable, shared with the variables that hold it.
    table: Handle,
    /// Whether it was given that table.
    given: bool,
    /// What it lost when it took a table.
    dropped: Dropped,
    /// Whether it went through an assignment, a parameter or a procedure's result.
    copied: bool,
    /// Whether it was put into a List or a Dictionary, which its table shares (`name_table::mark_collected`).
    collected: bool,
    /// Whether it is a variable that was only handed over so far: never assigned, and no method ran on it.
    untouched: bool,
    /// Whether it is or was an element of an array. BC gives the elements of an array one manager and `Clear` of an element
    /// or of the array keeps it, which the elements here do not model, so `Clear` of such a manager is refused
    /// ([`is_clearable`]).
    element: bool,
    /// Whether `Clear` made it. It behaves as a never-used one; every later read and hand-on is assumed ([`cleared_manager`]).
    cleared: bool,
    /// Whether `AddNamespace` ever declared the prefix `xmlns` on it. PopScope, RemoveNamespace and a new table keep it;
    /// only `Clear` gives a manager without it. The elements of an array share it ([`mark_new_elements`]).
    declared_xmlns: Rc<Cell<bool>>,
}

/// The declarations and scopes a manager lost by taking a table, and who measures reading it since.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Dropped {
    /// Nothing.
    Nothing,
    /// One declaration of a named prefix in the base scope, for the new table of a document: the pinned corpus reads the manager after it with
    /// LookupNamespace of the lost prefix and with SelectNodes (Y29_NameTable_AssignForm_AfterAddNamespace).
    Pinned,
    /// Anything else: only the open probe (corpus PR 2676).
    Probed,
}

impl NsScopes {
    /// A manager without declarations on `table`.
    fn on(table: Handle) -> NsScopes {
        NsScopes {
            decls: Vec::new(),
            scope: 0,
            table,
            given: false,
            dropped: Dropped::Nothing,
            copied: false,
            collected: false,
            untouched: false,
            element: false,
            cleared: false,
            declared_xmlns: Rc::default(),
        }
    }

    /// The manager is read or handed on after `Clear` made it: a later test that only does this depends on the same
    /// assumption as the `Clear`.
    fn assume_if_cleared(&self) {
        if self.cleared {
            assume(Assumption::ClearXmlNamespaceManager);
        }
    }

    /// See [`NsScopes::untouched`].
    pub(super) fn is_untouched(&self) -> bool {
        self.untouched
    }

    /// The manager is read or changed in a way the pinned corpus does not after it lost declarations.
    fn assume_if_dropped(&self) {
        if self.dropped != Dropped::Nothing {
            assume(Assumption::XmlManagerTakesTable);
        }
    }

    /// It never declared the prefix `xmlns` itself. BC knows that prefix in every other state measured: never used,
    /// given any table, after scopes, removals, other declarations and lost ones (corpus PR 3211, "LT UL Xmlns Prefix").
    /// After `AddNamespace` of it the answer is not measured, also once the declaration is gone.
    fn declares_nothing(&self) -> bool {
        !self.declared_xmlns.get()
    }

    /// As [`NsScopes::assume_if_dropped`], for a read the pinned corpus does make.
    fn assume_unless_pinned(&self) {
        if self.dropped == Dropped::Probed || self.copied {
            self.assume_if_dropped();
        }
    }

    /// The manager changes: after a loss, no pinned read follows a change.
    fn change(&mut self) {
        self.assume_if_dropped();
        if self.dropped == Dropped::Pinned {
            self.dropped = Dropped::Probed;
        }
    }

    /// The (prefix, namespace) pairs a select call reads.
    pub(super) fn select_pairs(&self, method: Method) -> Result<Vec<(String, String)>, Signal> {
        self.assume_if_cleared();
        match method {
            Method::Nodes => self.assume_unless_pinned(),
            Method::Single => self.assume_if_dropped(),
        }
        self.pairs()
    }

    /// The newest declaration of `prefix`, if any, and whether an older live one stands behind a removed newest one.
    fn newest(&self, prefix: &str) -> Result<Option<&NsDecl>, Signal> {
        let mut it = self.decls.iter().rev().filter(|d| d.prefix == prefix);
        let newest = it.next();
        // A declaration removed in an inner scope while an outer one declares the same prefix: whether the outer one shows
        // again is not pinned (P104_RemoveNamespace_InScope removes only a prefix the inner scope declared alone).
        if newest.is_some_and(|d| d.uri.is_none()) && it.any(|d| d.uri.is_some()) {
            return unsupported(
                "XmlNamespaceManager: a prefix removed in a scope over an older declaration of it (not pinned)",
            );
        }
        Ok(newest)
    }

    /// The namespace `prefix` stands for: the newest declaration, else `xml` and the empty prefix, which are known without
    /// being added (corpus:"LT XmT XPath Namespaces"/NamespaceManager_AddLookup NamespaceManager_AddLookup `lookup_xml`, `lookup_empty`).
    fn lookup(&self, prefix: &str) -> Result<Option<String>, Signal> {
        Ok(match self.newest(prefix)? {
            Some(d) => d.uri.clone(),
            None => match prefix {
                "xml" => Some(XML_URI.to_string()),
                "" => Some(String::new()),
                _ => None,
            },
        })
    }

    /// The pairs of a manager that never opened a scope and removed nothing: every declaration lives in the base scope.
    /// `None` for any other state, so a caller that measured only base-scope bindings does not serve a scoped one.
    pub(super) fn base_scope_pairs(&self) -> Option<Vec<(String, String)>> {
        if self.scope != 0 || self.decls.iter().any(|d| d.uri.is_none()) {
            return None;
        }
        self.pairs().ok()
    }

    /// The (prefix, namespace) pairs in force, oldest first (an XPath takes the last pair of a prefix).
    fn pairs(&self) -> Result<Vec<(String, String)>, Signal> {
        let mut out = Vec::new();
        for d in &self.decls {
            if let Some(u) = &d.uri {
                out.push((d.prefix.clone(), u.clone()));
            } else {
                self.newest(&d.prefix)?;
            }
        }
        Ok(out)
    }
}

/// The receiver of an `XmlNamespaceManager` method, made on first use.
pub(super) fn manager_cell(r: Option<&mut Value>) -> Result<Handle, Signal> {
    match r {
        Some(Value::Library(_, h)) => {
            if matches!(&*h.borrow(), LibraryValue::Empty) {
                *h.borrow_mut() = LibraryValue::XmlNamespaces(NsScopes::on(managers_own()));
            }
            if matches!(&*h.borrow(), LibraryValue::XmlNamespaces(_)) {
                Ok(h.clone())
            } else {
                unsupported("an XmlNamespaceManager method on something else")
            }
        }
        _ => unsupported("an XmlNamespaceManager method without a receiver"),
    }
}

/// The manager in `h` goes into another variable, a parameter or out of a procedure. They share what it lost (corpus PR 2676,
/// XmlNamespaceManager_Copy_SharesTheManager), which the pinned corpus does not read.
pub(super) fn mark_copied(h: &Handle) {
    if let LibraryValue::XmlNamespaces(m) = &mut *handed(h) {
        m.copied = true;
    }
}

/// The contents of `h`, a never-used manager made into an untouched one, which can carry a mark.
fn handed(h: &Handle) -> std::cell::RefMut<'_, LibraryValue> {
    let mut b = h.borrow_mut();
    if matches!(&*b, LibraryValue::Empty) {
        *b = LibraryValue::XmlNamespaces(NsScopes {
            untouched: true,
            ..NsScopes::on(managers_own())
        });
    }
    if let LibraryValue::XmlNamespaces(m) = &*b {
        m.assume_if_cleared();
    }
    b
}

/// What `Clear` leaves in the variable: a never-used manager, marked ([`NsScopes::cleared`]).
pub fn cleared_manager() -> Handle {
    std::rc::Rc::new(std::cell::RefCell::new(LibraryValue::XmlNamespaces(NsScopes {
        untouched: true,
        cleared: true,
        ..NsScopes::on(managers_own())
    })))
}

/// `v` is or goes into an element of an array; only a manager takes the mark ([`NsScopes::element`]).
pub(super) fn mark_element(v: &Value) {
    if let Value::Library(crate::library_kind::LibraryKind::XmlNamespaceManager, h) = v
        && let LibraryValue::XmlNamespaces(m) = &mut *handed(h)
    {
        m.element = true;
    }
}

/// The managers of a new array. BC gives them one manager; each has its own here, but they share whether `xmlns` was
/// declared, so that a declaration through one element keeps main's answer on all of them.
pub(super) fn mark_new_elements(cells: &[Value]) {
    let declared = Rc::<Cell<bool>>::default();
    for v in cells {
        mark_element(v);
        if let Value::Library(_, h) = v
            && let LibraryValue::XmlNamespaces(m) = &mut *h.borrow_mut()
        {
            m.declared_xmlns = Rc::clone(&declared);
        }
    }
}

/// Whether `Clear` of the manager in `h` leaves a never-used one: not for one that is or was an array element.
pub fn is_clearable(h: &Handle) -> bool {
    !matches!(&*h.borrow(), LibraryValue::XmlNamespaces(m) if m.element)
}

/// The manager in `h` goes into a List or a Dictionary. The probe reads the manager there, not its table.
pub(super) fn mark_collected_manager(h: &Handle) {
    mark_copied(h);
    if let LibraryValue::XmlNamespaces(m) = &mut *h.borrow_mut() {
        m.collected = true;
        mark_collected(&m.table);
    }
}

pub(super) fn with_manager<R>(
    r: Option<&mut Value>,
    f: impl FnOnce(&mut NsScopes) -> Result<R, Signal>,
) -> Result<R, Signal> {
    let h = manager_cell(r)?;
    let mut b = h.borrow_mut();
    match &mut *b {
        LibraryValue::XmlNamespaces(m) => {
            m.untouched = false;
            m.assume_if_cleared();
            f(m)
        }
        _ => unsupported("an XmlNamespaceManager method on something else"),
    }
}

/// `NameTable(Table)` and `NameTable := Table`: the manager starts again on that table, without declarations and without open
/// scopes, whatever table it is. It shares the table from then on, and `NameTable()` gives it back
/// (corpus:"LT XmT XPath Namespaces"/Y29_NameTable_AssignForm_SharesTheTable `assign_mgr_table`). Pinned for one declaration in the
/// base scope and the new table of a document (Y29_NameTable_AssignForm_AfterAddNamespace); corpus PR 2676
/// measures the other states and tables, and reading the table of a manager that was given none.
pub(super) fn manager_name_table(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let Some(new) = a.first() else {
        let table = with_manager(r, |m| Ok(m.table.clone()))?;
        mark_fresh(&table)?;
        return Ok(tagged("XmlNameTable", table));
    };
    let from_document = is_new_document_table(new);
    let table = take(new)?;
    with_manager(r, |m| {
        m.change();
        let lost = match m.decls.as_slice() {
            [] if m.scope == 0 => Dropped::Nothing,
            [one] if m.scope == 0 && one.uri.is_some() && !one.prefix.is_empty() && from_document && !m.given => {
                Dropped::Pinned
            }
            _ => Dropped::Probed,
        };
        if lost == Dropped::Probed {
            assume(Assumption::XmlManagerTakesTable);
        }
        *m = NsScopes {
            given: true,
            dropped: lost.max(m.dropped),
            copied: m.copied,
            collected: m.collected,
            element: m.element,
            cleared: m.cleared,
            declared_xmlns: m.declared_xmlns.clone(),
            ..NsScopes::on(table)
        };
        if m.collected {
            mark_collected(&m.table);
        }
        Ok(Value::Null)
    })
}

/// `AddNamespace(Prefix, Uri)`: a prefix the current scope already declares gets the new namespace in place, so a lookup of
/// the old namespace finds the next prefix that still stands for it (corpus:"LT P104 NsManager"/P104_LookupPrefix `redefined_old`
/// `q`, `redefined_new` `p`; P104_RemoveNamespace_InScope `p_redefined_remove_old`); otherwise it is a new declaration of the
/// current scope.
pub(super) fn manager_add_namespace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (prefix, uri) = (arg_text(a, 0)?, arg_text(a, 1)?);
    with_manager(r, |m| {
        let scope = m.scope;
        m.change();
        add_declared(&m.table, &prefix, &uri)?;
        if prefix == "xmlns" {
            m.declared_xmlns.set(true);
        }
        match m
            .decls
            .iter_mut()
            .rev()
            .take_while(|d| d.scope == scope)
            .find(|d| d.prefix == prefix)
        {
            Some(d) => d.uri = Some(uri),
            None => m.decls.push(NsDecl {
                prefix,
                uri: Some(uri),
                scope,
            }),
        }
        Ok(Value::Null)
    })
}

/// `LookupNamespace(Prefix, var Uri)` (corpus:"PA Xml Contracts"/XPath_NamespaceManager: `p` gives `Yes urn:p`, an unknown
/// prefix `No`). An inner scope sees the outer declarations and its own shadow them; PopScope brings the outer ones back
/// (corpus:"LT P104 NsManager"/P104_PushScope_PopScope, P104_Scopes_Nested). A removed prefix is unknown (P104_RemoveNamespace `p_removed`).
pub(super) fn manager_lookup_namespace(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let prefix = arg_text(a, 0)?;
    let found = with_manager(r, |m| {
        let mut found = m.lookup(&prefix)?;
        if found.is_none() && prefix == "xmlns" && m.declares_nothing() {
            assume(Assumption::XmlNamespaceManagerKnowsXmlns);
            found = Some(XMLNS_URI.to_string());
        }
        // The pinned read finds nothing; `xml`, `xmlns` and the empty prefix are not what it asks for.
        if found.is_some() || prefix == "xmlns" {
            m.assume_if_dropped();
        } else {
            m.assume_unless_pinned();
        }
        Ok(found)
    })?;
    match found {
        Some(u) => {
            a[1] = Value::Text(u.into());
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => unsupported("XmlNamespaceManager.LookupNamespace of an unknown prefix, result unused (not pinned)"),
    }
}

/// `HasNamespace(Prefix)` answers only for the current scope: an inner scope does not have the outer declarations
/// (corpus:"LT P104 NsManager"/P104_PushScope_PopScope `inner_sees_outer` No, P104_Scopes_Nested `level3_a`), and `xml` is not one
/// (P104_RemoveNamespace `xml_after`). The empty prefix declared with an empty namespace is not pinned.
pub(super) fn manager_has_namespace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let prefix = arg_text(a, 0)?;
    with_manager(r, |m| {
        m.assume_if_dropped();
        let scope = m.scope;
        let d = m
            .decls
            .iter()
            .rev()
            .take_while(|d| d.scope == scope)
            .find(|d| d.prefix == prefix);
        match d.and_then(|d| d.uri.as_deref()) {
            Some("") if prefix.is_empty() => unsupported(
                "XmlNamespaceManager.HasNamespace of the empty prefix declared with no namespace (not pinned)",
            ),
            Some(_) => Ok(Value::Boolean(true)),
            None => Ok(Value::Boolean(false)),
        }
    })
}

/// `PushScope()` opens a scope; `PopScope()` drops the declarations of the current scope. A PopScope with no scope open
/// does nothing and raises nothing (corpus:"LT P104 NsManager"/P104_PopScope_Unbalanced). Its result is not pinned.
pub(super) fn manager_push_scope(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    with_manager(r, |m| {
        m.change();
        mark_probed(&m.table)?;
        m.scope += 1;
        Ok(Value::Null)
    })
}

pub(super) fn manager_pop_scope(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    if c.ret_used() {
        return unsupported("the result of XmlNamespaceManager.PopScope (not pinned)");
    }
    with_manager(r, |m| {
        m.change();
        if m.scope > 0 {
            let scope = m.scope;
            m.decls.retain(|d| d.scope != scope);
            m.scope -= 1;
        }
        Ok(Value::Null)
    })
}

/// `RemoveNamespace(Prefix, Uri)` drops the declaration of the current scope that has both; anything else (an outer
/// declaration, another namespace, an unknown or empty prefix, `xml`) is left and raises nothing
/// (corpus:"LT P104 NsManager"/P104_RemoveNamespace, P104_RemoveNamespace_InScope `inner_p_removed`, `p_redefined_remove_old`).
pub(super) fn manager_remove_namespace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (prefix, uri) = (arg_text(a, 0)?, arg_text(a, 1)?);
    with_manager(r, |m| {
        let scope = m.scope;
        m.change();
        mark_probed(&m.table)?;
        for d in m.decls.iter_mut().rev().take_while(|d| d.scope == scope) {
            if d.prefix == prefix && d.uri.as_deref() == Some(uri.as_str()) {
                d.uri = None;
            }
        }
        Ok(Value::Null)
    })
}

/// `LookupPrefix(Uri, var Prefix)` gives the newest prefix that still stands for the namespace, compared with case
/// (corpus:"LT P104 NsManager"/P104_LookupPrefix: `two_prefixes_same_uri` q, `redefined_old` q, `case_differs` No;
/// P104_PushScope_PopScope `inner_lookup_outer_uri` No while `p` is shadowed). The empty namespace is the empty prefix's until a
/// prefix is declared for it (`empty_uri`, `empty_uri_added` r); the xml and xmlns namespaces give `xml` and `xmlns`
/// (`xml_uri`, `xmlns_uri`). Not found answers false and leaves the variable (`missing`); unused, it is not pinned.
pub(super) fn manager_lookup_prefix(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let uri = arg_text(a, 0)?;
    let found = with_manager(r, |m| {
        m.assume_if_dropped();
        for d in m.decls.iter().rev() {
            if d.uri.as_deref() == Some(uri.as_str()) && m.lookup(&d.prefix)?.as_deref() == Some(uri.as_str()) {
                return Ok(Some(d.prefix.clone()));
            }
        }
        Ok(match uri.as_str() {
            "" if m.lookup("")?.as_deref() == Some("") => Some(String::new()),
            XML_URI => Some("xml".to_string()),
            "http://www.w3.org/2000/xmlns/" => Some("xmlns".to_string()),
            _ => None,
        })
    })?;
    match found {
        Some(p) => {
            a[1] = Value::Text(p.into());
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => unsupported("XmlNamespaceManager.LookupPrefix of an unknown namespace, result unused (not pinned)"),
    }
}

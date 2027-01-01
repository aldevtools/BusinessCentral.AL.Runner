//! Reading the value of an interface variable: the one place that decides which expressions read it.
//!
//! Business Central raises `Interface not initialized` / `InvalidOperation` on any read of an interface value that
//! holds no implementation: `Format`, `StrSubstNo`, `Message`, into a Variant, a by-value argument, `exit`, a List or
//! Dictionary value, `in` (corpus-pr3163:"LT UNI Uses Tests", corpus-pr3163:"LT UNI Return Tests"; assumption
//! `unassigned-interface-read`). Every such value is lowered through `Lowerer::expr`, which wraps it here.
//!
//! Not a read: `var` passing (a place, never an expression), the receiver of a call (the call raises itself), `is` and
//! `as` (their own answers), a call statement that drops its result, the right side of `:=` into an interface (its
//! own check in `stmt.rs`, pinned before this) and the arguments of an event publisher's by-value interface
//! parameters, which are read per subscriber (al-vm `Session::subscriber_reads_interfaces`).
//!
//! The search value of a List of interfaces has its own answer, with or without parentheses around it: `Contains`,
//! `IndexOf`, `LastIndexOf` and `Remove` are not supported on such a list, and `in` cannot compare two assigned
//! interfaces (corpus-pr3163:"LT UNI Uses Tests"). A List of codeunits supports none of the four searches either, and
//! names its own handle type (corpus-pr3226:"TAE Codeunit Search Tests").
use super::*;

const READ: &str = "Interface.Read#1";
const SEARCHED: &str = "Interface.Searched#1";
const REMOVED: &str = "Interface.Removed#1";
const CODEUNIT_SEARCHED: &str = "Codeunit.Searched#1";
const ADD_RANGE: &str = "List.AddRangeInterfaces#1";
const COMPARE: &str = "Interface.Compare#2";

impl Lowerer<'_> {
    /// The check the expression `n` makes when it reads an interface value, or is the codeunit searched in a List of
    /// codeunits; `None` otherwise.
    pub(crate) fn reads_interface(&self, n: &SyntaxNode) -> Option<&'static str> {
        let interface = match self.ty_ref(n) {
            Ty::Object(ObjKind::Interface, _) => true,
            Ty::Object(ObjKind::Codeunit, _) => false,
            _ => return None,
        };
        if !self.reads_value(n) {
            return None;
        }
        if !interface {
            return match self.list_search_of(n, ObjKind::Codeunit).as_deref() {
                Some("contains" | "indexof" | "lastindexof" | "remove") => Some(CODEUNIT_SEARCHED),
                _ => None,
            };
        }
        match self.list_search_of(n, ObjKind::Interface).as_deref() {
            Some("contains" | "indexof") => Some(SEARCHED),
            // As a statement too (corpus-pr3163:"LT UNI Uses Tests").
            Some("remove" | "lastindexof") => Some(REMOVED),
            // An element of `AddRange` goes in as it is: the List raises when it reaches it (`interface_add_range`).
            Some(_) => None,
            None => Some(READ),
        }
    }

    /// `e`, the value of an expression that reads an interface value, with the `check` of that read.
    pub(crate) fn interface_read(&self, check: &str, e: ir::Expr) -> L<ir::Expr> {
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id(check)?,
            receiver: None,
            args: vec![ir::Arg::Value(e)],
            ret_used: true,
        })
    }

    /// `e`, the lowered call `n`: `AddRange` on a List of interfaces adds element by element and raises at the first
    /// unset one, so it is its own builtin (corpus-pr3163:"LT UNI Uses Tests"; assumption `unassigned-interface-read`).
    pub(crate) fn interface_add_range(&self, n: &SyntaxNode, mut e: ir::Expr) -> L<ir::Expr> {
        if self.list_method_of(n, ObjKind::Interface).as_deref() == Some("addrange")
            && let ir::Expr::Builtin { id, .. } = &mut e
            && *id == super::call::builtin_id("List.AddRange#1")?
        {
            *id = super::call::builtin_id(ADD_RANGE)?;
        }
        Ok(e)
    }

    /// The name of the method of a List of `elements` whose argument `n` is, of those `list_method_of` knows.
    fn list_search_of(&self, n: &SyntaxNode, elements: ObjKind) -> Option<String> {
        let args = unparenthesized(n)
            .parent()
            .filter(|p| p.kind() == SyntaxKind::ArgList)?;
        self.list_method_of(&args.parent()?, elements)
    }

    /// The method `call` calls on a List of `elements` (interfaces or codeunits), of those with their own answer here.
    fn list_method_of(&self, call: &SyntaxNode, elements: ObjKind) -> Option<String> {
        if call.kind() != SyntaxKind::CallExpr {
            return None;
        }
        let member = call.children().next().filter(|m| m.kind() == SyntaxKind::MemberExpr)?;
        let list = member.children().next()?;
        if !matches!(self.ty_ref(&list), Ty::List(e) if matches!(**e, Ty::Object(k, _) if k == elements)) {
            return None;
        }
        let method = member.children().nth(1)?.text().to_string().trim().to_ascii_lowercase();
        if !matches!(
            method.as_str(),
            "contains" | "indexof" | "lastindexof" | "remove" | "addrange"
        ) {
            return None;
        }
        Some(method)
    }

    /// The interface object the type of `node` names, not the written name: AL names ignore case and may be namespace
    /// qualified. A function result's type name is written in the file of the function, whose `using` lines resolve it.
    fn interface_object(&self, node: &SyntaxNode) -> Option<usize> {
        let Ty::Object(ObjKind::Interface, name) = self.ty_ref(node) else {
            return None;
        };
        // A call resolves on the node itself or on its callee.
        let called = [Some(node.clone()), node.children().next()]
            .into_iter()
            .flatten()
            .find_map(|n| match self.res(&n) {
                Some(Res::Proc { object, .. }) => Some(self.ws.objects[*object].file),
                _ => None,
            });
        self.resolve_obj_in(called.unwrap_or(self.file), ObjKind::Interface, name)
            .ok()
    }

    /// `I in [J, ...]` of interface values: BC reads `I` and the first element, and two assigned ones cannot be
    /// compared, so no later element is read (corpus-pr3163:"LT UNI Uses Tests", the spellings and extended interfaces
    /// corpus-pr3163:"LT UNI In Spelling Tests"; assumption `assigned-interface-value`).
    /// A first element of an interface that extends the left one's is converted to it and named by its handle type in
    /// the error. Later elements are measured as variables only. `None` for every other `in`, also for a first element
    /// of any other interface, which the AL compiler rejects (AL0122).
    pub(crate) fn interface_in(
        &self,
        left_node: &SyntaxNode,
        set_node: &SyntaxNode,
        left: &ir::Expr,
        set: &[ir::SetElem],
    ) -> L<Option<ir::Expr>> {
        let read = super::call::builtin_id(READ)?;
        let is_read = |e: &ir::Expr| matches!(e, ir::Expr::Builtin { id, .. } if *id == read);
        let variable = |e: &ir::SetElem| {
            let ir::SetElem::One(e) = e else {
                return false;
            };
            matches!(e, ir::Expr::Builtin { id, args, .. }
                if *id == read && matches!(args.first(), Some(ir::Arg::Value(ir::Expr::Load(_)))))
        };
        let [ir::SetElem::One(first), later @ ..] = set else {
            return Ok(None);
        };
        if !is_read(left) || !is_read(first) || !later.iter().all(variable) {
            return Ok(None);
        }
        let element = set_node.children().next();
        let first_of = element.as_ref().and_then(|e| self.interface_object(e));
        let (Some(left_of), Some(first_of)) = (self.interface_object(left_node), first_of) else {
            return Ok(None);
        };
        let converted = left_of != first_of;
        if converted && !self.ws.interface_bases(first_of).contains(&left_of) {
            return Ok(None);
        }
        Ok(Some(ir::Expr::Builtin {
            id: super::call::builtin_id(COMPARE)?,
            receiver: None,
            args: vec![
                ir::Arg::Value(left.clone()),
                ir::Arg::Value(first.clone()),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(converted))),
            ],
            ret_used: true,
        }))
    }

    /// `V := I` into a Variant variable: an unset `I` leaves `V` empty before the error, so the value is assigned first
    /// and read from `V` afterwards (corpus-pr3163:"LT UNI Uses Tests", cell `toVariant.isInteger`; corpus-pr3163:"LT UNI Return Tests";
    /// assumption `unassigned-interface-read`).
    pub(crate) fn assign_interface_to_variant(&self, place: ir::Place, mut value: ir::Expr) -> L<ir::Stmt> {
        unread(&mut value, super::call::builtin_id(READ)?);
        let read = self.interface_read(READ, ir::Expr::Load(place.clone()))?;
        Ok(ir::Stmt::If(
            ir::Expr::Const(ir::Const::Boolean(true)),
            vec![ir::Stmt::Assign(place, value), ir::Stmt::Expr(read)],
            Vec::new(),
        ))
    }

    fn reads_value(&self, n: &SyntaxNode) -> bool {
        let node = unparenthesized(n);
        let Some(parent) = node.parent() else {
            return true;
        };
        let first = || parent.children().next().is_some_and(|c| c == node);
        match parent.kind() {
            SyntaxKind::ExprStmt => false,
            SyntaxKind::MemberExpr => !first(),
            SyntaxKind::BinExpr => {
                !(first()
                    && sig_tokens(&parent)
                        .first()
                        .is_some_and(|op| matches!(op.text().to_ascii_lowercase().as_str(), "is" | "as")))
            }
            SyntaxKind::AssignStmt => {
                first()
                    || !parent
                        .children()
                        .next()
                        .is_some_and(|t| matches!(self.ty_ref(&t), Ty::Object(ObjKind::Interface, _)))
            }
            _ => true,
        }
    }

    /// The arguments of an event publisher's interface parameters are not read at the call: a publisher without a
    /// subscriber raises nothing. A Variant parameter is read there, subscribed or not (corpus-pr3163:"LT UNI Uses Tests";
    /// assumption `unassigned-interface-read`). `types` are the parameter types, in order.
    pub(crate) fn unread_publisher_args<'t>(
        &self,
        object: usize,
        routine: usize,
        types: impl Iterator<Item = &'t Ty>,
        args: &mut [ir::Arg],
    ) -> L<()> {
        if !self.is_event_publisher(object, routine) {
            return Ok(());
        }
        let read = super::call::builtin_id(READ)?;
        for (a, ty) in args.iter_mut().zip(types) {
            if !matches!(ty, Ty::Object(ObjKind::Interface, _)) {
                continue;
            }
            if let ir::Arg::Value(e) = a {
                unread(e, read);
            }
        }
        Ok(())
    }
}

/// The expression `n` with the parentheses around it: what decides how a value is used is the parent of this node.
fn unparenthesized(n: &SyntaxNode) -> SyntaxNode {
    let mut node = n.clone();
    while let Some(parent) = node.parent().filter(|p| p.kind() == SyntaxKind::ParenExpr) {
        node = parent;
    }
    node
}

/// `e` without the read check, also under the conversion to an extended interface.
fn unread(e: &mut ir::Expr, read: ir::BuiltinId) {
    match e {
        ir::Expr::Convert(_, inner) => unread(inner, read),
        ir::Expr::Builtin { id, args, .. } if *id == read => {
            if let Some(ir::Arg::Value(inner)) = args.pop() {
                *e = inner;
            }
        }
        _ => {}
    }
}

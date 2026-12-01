//! What the lowering of a page does with a Boolean control expression BC compiles on the client when the page opens
//! (`crate::pages::client_expression`): refuse what the client compile fails on, set aside a BigInteger literal, check
//! the types behind a qualified value through a member (`E.Mode::Beta`), and find the first field of the page's record it
//! names (`visible_row_field`), and the controls whose expression has a binary arithmetic operator (`take_client_arithmetic`;
//! al-runner issue 9698, answered or run as main does by the VM's `pages/client_arithmetic.rs`).
//!
//! the client-compile check of a Boolean control expression (refused forms, BigInteger literal, the
//! typed check of a qualified value through a member), and whether a field control's own Visible
//! names a field of the page's record (`visible_row_field`, `first_source_field`; al-runner issue 8660).
//! Entry points: `client_expr_reasons`, `visible_row_field`.
use super::*;
use al_builtins::assumptions::Assumption;
use std::cell::RefCell;

/// The controls with arithmetic, in the order noted: (control, its `ir::Control::client_arithmetic` entry).
pub(super) type ArithmeticNotes = RefCell<Vec<(String, ir::ClientArithmetic)>>;

/// Where `client_expr_reasons` writes: refusals, BigInteger literals, and (assumptions, arithmetic).
pub(super) type ClientExprNotes<'a> = (
    &'a mut Vec<String>,
    &'a mut Vec<String>,
    (&'a RefCell<Vec<Assumption>>, &'a ArithmeticNotes),
);

impl Lowerer<'_> {
    /// The properties `client_expr_reasons` noted with arithmetic for control `control` (the page's own or an extension's).
    pub(super) fn take_client_arithmetic(arithmetic: &ArithmeticNotes, control: &str) -> Vec<ir::ClientArithmetic> {
        let mut all = arithmetic.borrow_mut();
        let (mine, rest): (Vec<_>, Vec<_>) = all.drain(..).partition(|(c, _)| c == control);
        *all = rest;
        mine.into_iter().map(|(_, p)| p).collect()
    }

    /// Before `modify` block `msec` of control `control` is noted: it replaces each property it sets, so the arithmetic note of
    /// the value it replaces goes with it (a plain value keeps main's way; review of merge train 9850).
    pub(super) fn drop_replaced_arithmetic(arithmetic: &ArithmeticNotes, control: &str, msec: &ast::Section) {
        let set: Vec<String> = msec.properties().map(|p| p.name().to_ascii_lowercase()).collect();
        arithmetic
            .borrow_mut()
            .retain(|(c, a)| c != control || !set.contains(&a.prop));
    }

    /// The properties noted with arithmetic for control `control` from position `from` of the notes on, kept in the notes:
    /// what a `modify` block adds to it (`ControlMod::client_arithmetic`), or from 0 what the control itself states.
    pub(super) fn arithmetic_since(
        arithmetic: &ArithmeticNotes,
        from: usize,
        control: &str,
    ) -> Vec<ir::ClientArithmetic> {
        arithmetic.borrow()[from..]
            .iter()
            .filter(|(c, _)| c == control)
            .map(|(_, p)| p.clone())
            .collect()
    }

    /// Checks Boolean control expression `value` of property `name` (written at `off` in `owner`, the page or an extension)
    /// of control `control`. What the client compile fails on goes to `unsupported`, a BigInteger literal to `big_integer`.
    /// A control expression of an extension that runs through an Enum field of a global Record marks its assumption in
    /// `assumes`. A binary arithmetic operator goes to `arithmetic`, plain unless the expression also has one of those forms,
    /// for the VM to answer on a measured page or to run as main does (`pages/client_arithmetic.rs`); `kind` is given only for
    /// a page's own controls.
    pub(super) fn client_expr_reasons(
        &self,
        (owner, off): (usize, usize),
        kind: Option<&ir::ControlKind>,
        (name, value, control): (&str, &str, &str),
        (unsupported, big_integer, (assumes, arithmetic)): ClientExprNotes<'_>,
    ) {
        let notes_arithmetic = |plain: bool| {
            let ops = crate::pages::binary_arithmetic(value);
            if !ops.is_empty() {
                let entry = ir::ClientArithmetic {
                    prop: name.to_string(),
                    plain,
                    ops,
                };
                arithmetic.borrow_mut().push((control.to_string(), entry))
            }
        };
        match crate::pages::client_expression_of(kind, name, value) {
            Some(crate::pages::ClientExpr::Refused(why)) => {
                unsupported.push(format!("property {name} of control {control}: {why}"))
            }
            Some(crate::pages::ClientExpr::BigIntegerLiteral(why)) => {
                notes_arithmetic(false);
                big_integer.push(format!("property {name} of control {control}: {why}"))
            }
            Some(crate::pages::ClientExpr::QualifiedThroughMember(why)) => {
                notes_arithmetic(false);
                let synthetic = crate::pages::synthetic_name(name, off);
                let routine = self.routine_nodes.get(owner).iter().find(|r| r.name() == synthetic);
                if !routine.is_some_and(|r| self.qualified_values_pinned(owner, r)) {
                    unsupported.push(format!("property {name} of control {control}: {why}"));
                } else if self.ws.objects[owner].kind == ObjKind::PageExtension {
                    // Only a page's own controls are pinned (testpage/CcPageLeads.al:1051, :1118, :1185, :1386). A control an
                    // extension declares or changes, through the extension's own global, takes the same rule: an outside
                    // reporter's tests run it on real BC (al-runner issue 6924); the probe wins.
                    let mut a = assumes.borrow_mut();
                    if !a.contains(&Assumption::ControlExprMemberEnumInExtension) {
                        a.push(Assumption::ControlExprMemberEnumInExtension);
                    }
                }
            }
            None => notes_arithmetic(true),
        }
    }

    /// Whether every qualified value through a member in synthetic routine `routine` of `owner` is the form BC compiles and
    /// runs: an Enum value through an Enum field of a global Record variable of `owner`, `E.Mode::Beta` and
    /// `E."Mode Two"::"Gamma Delta"` (testpage/CcPageLeads.al:1051 VisibleExpr_V1, :1118 V2, :1185 V3, :1386 V6). BC replaces the
    /// value by its constant before the client compile; the lowering does too (a `Res::EnumValue` lowers to a constant), so
    /// the record is never read. Not pinned, so refused: an Option field (`Res::OptionValue`), a namespace-qualified enum
    /// (`Ns."Kind"::Beta`, its base is no variable), a table procedure named without parentheses that returns the Enum
    /// (`E.GetMode::Beta`, the member is no field), a variable of the base page in an extension (`Res::BaseGlobal`), a
    /// local, and a member of anything but a name (`this.E.Mode::Beta`, `E[1].Mode::Beta`). A missing resolution refuses.
    fn qualified_values_pinned(&self, owner: usize, routine: &ast::Routine) -> bool {
        let file = self.ws.objects[owner].file;
        let res = |n: &SyntaxNode| self.checked.resolutions.get(&key(file, n)).map(Res::inner);
        routine
            .syntax()
            .descendants()
            .filter(|n| n.kind() == SyntaxKind::ScopeExpr)
            .all(|scope| {
                let Some(qualifier) = scope.first_child() else {
                    return false;
                };
                if qualifier.kind() != SyntaxKind::MemberExpr {
                    // `"Enum"::Value`, `EnumVar::Value`: accepted by the text scan already (CcPageLeads.al:1252, :1319).
                    return true;
                }
                let Some(base) = qualifier.first_child() else {
                    return false;
                };
                if base.kind() != SyntaxKind::NameRef {
                    return false;
                }
                let text = base.text().to_string();
                if ["rec", "xrec", "this"].contains(&text.trim().trim_matches('"').to_ascii_lowercase().as_str()) {
                    // `Rec.Status::Open`: accepted by the text scan already.
                    return true;
                }
                matches!(res(&scope), Some(Res::EnumValue { .. }))
                    && matches!(res(&qualifier), Some(Res::Field { .. }))
                    && matches!(res(&base), Some(Res::Global(_)))
                    && matches!(self.checked.types.get(&key(file, &base)), Some(Ty::Record { .. }))
            })
    }

    /// The first field of the page's record that synthetic routine `routine` (a position among `owner`'s routines) of a
    /// control expression names, as written: `Rec.<field>`, or a bare name that resolves to a field (no `Rec.`, warning
    /// AL0604). A member of `xRec` or of another record is not counted, nor the qualifier of an Option or Enum value
    /// (`Rec.Status::Open`, a constant). `None` as well when the name as written differs from the field's declared name
    /// (BC's error names it, and only names written as declared are measured; al-runner issue 8660,
    /// pages/controls/VisibleExpressionSource.al).
    fn first_source_field(&self, owner: usize, routine: usize) -> Option<String> {
        let r = self.routine_nodes.get(owner).get(routine)?;
        let file = self.ws.objects[owner].file;
        let res = |n: &SyntaxNode| self.checked.resolutions.get(&key(file, n)).map(Res::inner);
        let unquoted = |n: &SyntaxNode| n.text().to_string().trim().trim_matches('"').to_string();
        let (n, table, id) = r.syntax().descendants().find_map(|n| {
            let qualifier = n
                .parent()
                .is_some_and(|p| p.kind() == SyntaxKind::ScopeExpr && p.first_child().as_ref() == Some(&n));
            let Some(Res::Field { table, id }) = res(&n).cloned() else {
                return None;
            };
            let of_rec = match n.kind() {
                SyntaxKind::MemberExpr => n
                    .first_child()
                    .is_some_and(|b| b.kind() == SyntaxKind::NameRef && unquoted(&b).eq_ignore_ascii_case("rec")),
                SyntaxKind::NameRef => !n.parent().is_some_and(|p| p.kind() == SyntaxKind::MemberExpr),
                _ => false,
            };
            (of_rec && !qualifier).then_some((n, table, id))
        })?;
        let written = match n.kind() {
            SyntaxKind::MemberExpr => n.last_child_or_token().map(|m| m.to_string())?,
            _ => n.text().to_string(),
        };
        let written = written.trim().trim_matches('"').to_string();
        let declared = self.members[table].fields.iter().find(|f| f.id == id)?;
        (declared.name == written).then_some(written)
    }

    /// `Control::visible_row_field` of field control `control` of page `page`, its own (no extension declares it), bound by
    /// `binding`: a page variable, or an expression that is no field of a record variable, no array element and no call
    /// (`other_source`; those are not measured), with its own Visible an expression that names a field of the record. A
    /// Visible an extension changes is a `PropVal::Ext` and is not counted.
    pub(super) fn visible_row_field(
        &self,
        page: usize,
        control: &crate::pages::RawControl,
        binding: &ir::Binding,
        other_source: bool,
        props: &[(String, ir::PropVal)],
    ) -> Option<String> {
        let source = match binding {
            ir::Binding::Var(_) => true,
            ir::Binding::Expr(_) => !other_source,
            _ => false,
        };
        if control.owner.is_some() || control.kind != ir::ControlKind::Field || !source {
            return None;
        }
        props.iter().find_map(|(n, v)| match v {
            ir::PropVal::Routine(r) if n == "visible" => self.first_source_field(page, *r),
            _ => None,
        })
    }
}

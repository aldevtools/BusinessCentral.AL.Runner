//! A control expression `A xor B`, which the AL compiler accepts and BC compiles on the client when the page opens,
//! with a compiler that has no `xor` (al-runner issue 12096; open corpus pull request 2921,
//! tests/al-language/pages/controls/ControlExpressionXor.al; assumption `control-expr-xor`). Only the measured shape
//! is answered; every other shape keeps main's way (the expression runs as AL code).
//! Entry point: `client_xor_open`.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// After `freeze_visible` of page `st`, opened in `mode` by the test itself (`test_open`). On the measured page an
    /// Editable or Enabled fails the open with code Expression:Parse on every major
    /// (XorExpr_Editable_OpenEdit_RaisesExpressionParse, XorExpr_Enabled_OpenEdit_RaisesExpressionParse), and so does
    /// a Visible before 29 (XorExpr_Visible_OpenEdit_RaisesBefore29ReadsYesFrom29). From 29 that page opens and reads
    /// Yes, as main answers it. BC's text quotes the expression as its client rewrites it, so `GetLastErrorText`
    /// refuses. HideValue keeps main's refusal of a computed property.
    pub(super) fn client_xor_open(&self, st: &St, mode: PageMode, test_open: bool) -> Result<(), Signal> {
        let Some(visible) = self.client_xor_property(st, mode, test_open) else {
            return Ok(());
        };
        // The same split by major as a Visible with arithmetic (`client_arithmetic.rs`), measured again for `xor`.
        let opens = al_version::control_expr_arithmetic_visible_reads(self.engine.target.as_ref());
        al_builtins::assumptions::inherited_in(self.engine.target.as_ref(), opens);
        if visible && opens.value {
            return Ok(());
        }
        assume(Assumption::ControlExprXor);
        Err(Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
            "Expression:Parse",
            "control-expr-xor",
        ))))
    }

    /// Whether the `xor` property of the measured page is Visible (`None`: not that page): a TestPage's OpenEdit of a
    /// Card with no source table, no property but PageType, no extension, subscriber, part or dropped control, and
    /// one action (OnAction, `ApplicationArea = All`) and one field in the content area with no trigger and no property but `ApplicationArea = All` and the expression, bound to a
    /// Text[30] page variable. The expression `A xor B` of two different Boolean page variables is the page's only one, and
    /// OnOpenPage, its only page trigger, is `A := true`.
    fn client_xor_property(&self, st: &St, mode: PageMode, test_open: bool) -> Option<bool> {
        use al_builtins::value::RtType;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let mut fields = page.controls.iter().filter(|c| c.kind != ir::ControlKind::Action);
        let (Some(c), None) = (fields.next(), fields.next()) else {
            return None;
        };
        let mut expressions = page
            .controls
            .iter()
            .flat_map(|c| c.props.iter())
            .filter(|(_, v)| !matches!(v, ir::PropVal::Lit(_)));
        let (Some((prop, ir::PropVal::Routine(routine))), None) = (expressions.next(), expressions.next()) else {
            return None;
        };
        let global = |g: usize, ty: RtType| o.globals.get(g).is_some_and(|s| s.ty == ty);
        let boolean = |e: &ir::Expr| match e {
            ir::Expr::Load(ir::Place::Global(g)) if global(*g, RtType::Boolean) => Some(*g),
            _ => None,
        };
        if !["visible", "editable", "enabled"].contains(&prop.as_str()) {
            return None;
        }
        // `get`: the routine of an extension's control is a number of the extension object, not of the page.
        let a = match o.routines.get(*routine)?.body.stmts().as_slice() {
            [ir::Stmt::Exit(Some(ir::Expr::Binary(ir::BinOp::Xor, a, b)))] => {
                boolean(a).zip(boolean(b)).filter(|(a, b)| a != b)?.0
            }
            _ => return None,
        };
        let opens_a_true = match page.triggers.as_slice() {
            [(name, r)] if name.as_str() == "onopenpage" => {
                // The body's statements, without the source positions between them.
                let mut body = o
                    .routines
                    .get(*r)?
                    .body
                    .stmts()
                    .iter()
                    .filter(|s| !matches!(s, ir::Stmt::Pos(_)));
                matches!(
                    (body.next(), body.next()),
                    (Some(ir::Stmt::Assign(ir::Place::Global(g), ir::Expr::Const(ir::Const::Boolean(true)))), None) if *g == a
                )
            }
            _ => false,
        };
        // The probe's one action: no property but ApplicationArea = All, and an OnAction trigger.
        let mut actions = page.controls.iter().filter(|c| c.kind == ir::ControlKind::Action);
        let one_action = matches!(
            (actions.next(), actions.next()),
            (Some(a), None) if all_areas(&a.props)
                && matches!(a.triggers.as_slice(), [(t, _)] if t.as_str() == "onaction")
        );
        let measured = opens_a_true
            && one_action
            && test_open
            && mode == PageMode::Edit
            && self.is_card(st)
            && self.page_source_table(st).is_none()
            && c.kind == ir::ControlKind::Field
            && c.parent.is_none()
            && c.owner.is_none()
            && c.triggers.is_empty()
            && matches!(c.binding, ir::Binding::Var(g) if global(g, RtType::Text(Some(30))))
            && c.props.iter().any(|(n, _)| n == prop)
            && all_areas_but(&c.props, prop)
            && page.extensions.is_empty()
            && page.dropped_parts == 0
            && !engine.events.any_subscriber_of(object)
            && o.properties.iter().all(|(k, _)| k.eq_ignore_ascii_case("pagetype"));
        measured.then_some(prop == "visible")
    }
}

/// Whether the properties are `ApplicationArea = All` and nothing else.
fn all_areas(props: &[(String, ir::PropVal)]) -> bool {
    matches!(props, [(n, ir::PropVal::Lit(v))] if n == "applicationarea" && v.eq_ignore_ascii_case("all"))
}

/// `all_areas` once property `prop` is set aside.
fn all_areas_but(props: &[(String, ir::PropVal)], prop: &str) -> bool {
    let rest: Vec<_> = props.iter().filter(|(n, _)| n != prop).cloned().collect();
    all_areas(&rest)
}

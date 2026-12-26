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
        if visible && opens.value {
            return Ok(());
        }
        assume(Assumption::ControlExprXor);
        al_builtins::assumptions::inherited_in(self.engine.target.as_ref(), opens);
        Err(Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
            "Expression:Parse",
            "control-expr-xor",
        ))))
    }

    /// Whether the `xor` property of the measured page is Visible (`None`: not that page): a TestPage's OpenEdit of a Card with
    /// no source table, no property but PageType, no extension, subscriber or part, no page trigger but OnOpenPage, and
    /// one control expression, `A xor B` of two Boolean page variables, on a field in the content area bound to a page
    /// variable.
    fn client_xor_property(&self, st: &St, mode: PageMode, test_open: bool) -> Option<bool> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let mut expressions = page.controls.iter().enumerate().flat_map(|(i, c)| {
            c.props
                .iter()
                .filter(|(_, v)| !matches!(v, ir::PropVal::Lit(_)))
                .map(move |(name, v)| (i, name.as_str(), v))
        });
        let (Some((idx, prop, &ir::PropVal::Routine(routine))), None) = (expressions.next(), expressions.next()) else {
            return None;
        };
        let boolean = |p: &ir::Expr| {
            matches!(p, ir::Expr::Load(ir::Place::Global(g))
                if o.globals.get(*g).is_some_and(|s| s.ty == al_builtins::value::RtType::Boolean))
        };
        // `get`: the routine of an extension's control is a number of the extension object, not of the page.
        let xor = match o.routines.get(routine)?.body.stmts().as_slice() {
            [ir::Stmt::Exit(Some(ir::Expr::Binary(ir::BinOp::Xor, a, b)))] => boolean(a) && boolean(b),
            _ => false,
        };
        let c = &page.controls[idx];
        let measured = xor
            && ["visible", "editable", "enabled"].contains(&prop)
            && test_open
            && mode == PageMode::Edit
            && self.is_card(st)
            && self.page_source_table(st).is_none()
            && c.kind == ir::ControlKind::Field
            && c.parent.is_none()
            && c.owner.is_none()
            && matches!(c.binding, ir::Binding::Var(_))
            && page.extensions.is_empty()
            && !engine.events.any_subscriber_of(object)
            && o.properties.iter().all(|(k, _)| k.eq_ignore_ascii_case("pagetype"))
            && page.triggers.iter().all(|(t, _)| t.as_str() == "onopenpage")
            && !page.controls.iter().any(|c| c.kind == ir::ControlKind::Part);
        measured.then_some(prop == "visible")
    }
}

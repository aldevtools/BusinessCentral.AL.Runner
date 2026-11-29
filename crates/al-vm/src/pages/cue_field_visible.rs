//! The Visible of a field control in a CardPart's cuegroup whose own Visible compares a field of the row with a constant: a
//! TestPage reads it from the row the page shows now, not from the value frozen at open (`frozen_visible`). Pinned on BC 29
//! by pages/controls/KeywordMemberExpressions.al: page 75683 (:73-97, a CardPart, a cuegroup in area(Content), field
//! controls bound to fields of Rec with `Visible = Rec."Exit" > 0;` and `Visible = Rec.Opt = Rec.Opt::"Do";`) after the
//! test's own OpenEdit and GoToRecord reads Yes on the true row (:129-145) and No on the false row after the true row was
//! shown first (:213-236). A Card's field control of the same shape keeps the open-time value (:340-372, page 75685).
//!
//! The rule enters only on that shape, each fact by equality (`live_cue_field_visible`); every other control keeps main's
//! frozen value. Entry point: `Session::cue_field_visible_live`.

use super::*;

impl Session {
    /// Whether control `idx` of `st` reads its own Visible from the row shown now (module comment): BC 29
    /// (`al_version::cardpart_cue_field_visible_live`), a page the test's own OpenEdit opened (`test_open_edit`), a CardPart,
    /// a page's own field control bound to a field of Rec, in a cuegroup at the top of the content area, whose own Visible
    /// is `exit(<Rec field> > <constant>)` or `exit(<Rec field> = <constant>)`.
    pub(super) fn cue_field_visible_live(&self, st: &St, idx: usize) -> bool {
        if !al_version::cardpart_cue_field_visible_live(self.engine.target.as_ref()) || !st.borrow().test_open_edit() {
            return false;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if engine.object_facts[object].page_type != Some(al_ir::PageType::Other("cardpart".into())) {
            return false;
        }
        let page = page_of(&engine, st);
        let c = &page.controls[idx];
        let in_top_cuegroup = c.parent.is_some_and(|p| {
            let g = &page.controls[p];
            g.kind == ir::ControlKind::CueGroup && g.parent.is_none() && !g.factbox && g.owner.is_none()
        });
        let o = &engine.program.objects[object];
        let visible = c.props.iter().find(|(n, _)| n == "visible").map(|(_, v)| v);
        c.kind == ir::ControlKind::Field
            && c.owner.is_none()
            && !c.factbox
            && matches!(c.binding, ir::Binding::Field(_))
            && in_top_cuegroup
            && matches!(visible, Some(ir::PropVal::Routine(r)) if o.rec_slot.is_some_and(|rec| field_compare_routine(o, *r, rec)))
    }
}

/// Routine `r` of `o` is `exit(<field of Rec> > <constant>)` or `exit(<field of Rec> = <constant>)`, the two forms
/// KeywordMemberExpressions.al:87 and :92 measured (a conversion around either side allowed).
fn field_compare_routine(o: &ir::Object, r: usize, rec: usize) -> bool {
    let strip = |e: &ir::Expr| -> ir::Expr {
        let mut e = e;
        while let ir::Expr::Convert(_, inner) = e {
            e = inner;
        }
        e.clone()
    };
    let Some(routine) = o.routines.get(r) else {
        return false;
    };
    let mut body = routine.body.stmts().iter().filter(|s| !matches!(s, ir::Stmt::Pos(_)));
    let (Some(ir::Stmt::Exit(Some(e))), None) = (body.next(), body.next()) else {
        return false;
    };
    let ir::Expr::Binary(op, a, b) = strip(e) else {
        return false;
    };
    let rec_field = matches!(strip(&a), ir::Expr::Load(ir::Place::Field(base, _)) if *base == ir::Place::Global(rec));
    matches!(op, ir::BinOp::Gt | ir::BinOp::Eq) && rec_field && matches!(strip(&b), ir::Expr::Const(_))
}

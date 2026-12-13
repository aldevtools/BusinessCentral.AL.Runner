//! The Visible a TestPage reads for a field control directly in a cuegroup of a CardPart opened as a TestPage of its own,
//! when its own Visible is an expression that compares a field of Rec (al-runner issue 8650, assumption
//! `keyword-property-members`). On BC 29 the control shows the state of the row the page stands on, not the state at open:
//! `Visible = Rec."Exit" > 0` reads Yes after `OpenEdit` and `GoToRecord` of a row whose `Exit` is 1
//! (corpus:"PGC Keyword Member Tests"/KeywordMemberExpressions_TestPage_ReadsVisibleStatesOfQuotedKeywordMembers,
//! KeywordMemberExpressions.al:139-142, also `Rec.Opt = Rec.Opt::"Do"`; the file header :8-9 gives the false row No).
//! Main froze the state at open, before any row, and read No. BC 27 and 28 were not measured on a CardPart (their Card
//! shape raises, :11-13): they keep the frozen state (gate `ProbedValuesDifferFrom29`). Entry point: `cue_part_field_visible`
//! (by `control_visible`).

use super::*;

/// The expression forms of the two measured controls: a field of Rec (an Integer or an Option field) and a constant,
/// compared with `>` or `=`.
fn compares_a_field_of_rec(engine: &crate::Engine, object: usize, routine: usize) -> bool {
    use ir::BinOp::{Eq, Gt};
    let o = &engine.program.objects[object];
    let mut fields = 0;
    let mut plain = true;
    al_ir::types::for_each_expr_post(o.routines[routine].body.stmts(), &mut |e| {
        plain &= match e {
            ir::Expr::Const(_) | ir::Expr::Convert(..) => true,
            ir::Expr::Binary(op, ..) => matches!(op, Gt | Eq),
            ir::Expr::Load(ir::Place::Field(rec, _)) => {
                fields += 1;
                matches!(**rec, ir::Place::Global(g) if Some(g) == o.rec_slot)
            }
            _ => false,
        };
    });
    plain && fields > 0
}

impl Session {
    /// The Visible of field control `idx` of page `st` read from the row the page stands on, when `st` is a CardPart opened
    /// by the test with OpenEdit, `idx` a field bound to a field of Rec directly in a cuegroup, and its own Visible an
    /// expression of `compares_a_field_of_rec`, on a BC where the gate is on; `None` for every other control and run.
    pub(super) fn cue_part_field_visible(&mut self, st: &St, idx: usize) -> Result<Option<bool>, Signal> {
        if !self.has(al_version::Gate::ProbedValuesDifferFrom29) {
            return Ok(None);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let c = &page.controls[idx];
        let measured = {
            let s = st.borrow();
            s.opened_by_test && s.mode == PageMode::Edit && s.host.is_none() && s.cursor == Cursor::Row
        } && engine.object_facts[object].page_type == Some(al_ir::PageType::Other("cardpart".into()))
            && c.kind == ir::ControlKind::Field
            && c.owner.is_none()
            && matches!(c.binding, ir::Binding::Field(_))
            && c.parent.is_some_and(|p| page.controls[p].kind == ir::ControlKind::CueGroup)
            && matches!(c.prop("visible"), Some(ir::PropVal::Routine(r)) if compares_a_field_of_rec(&engine, object, *r));
        if !measured {
            return Ok(None);
        }
        self.prop_bool_now(st, idx, "visible", true).map(Some)
    }
}

//! The Visible a TestPage reads for a field control directly in a cuegroup of a CardPart opened as a TestPage of its own,
//! when its own Visible is an expression (al-runner issue 8650, assumption `keyword-property-members`). On BC 29 the
//! control evaluates the expression for the row the page stands on, not once at open:
//! `Visible = Rec."Exit" > 0` reads Yes after `OpenEdit` and `GoToRecord` of a row whose `Exit` is 1
//! (corpus:"PGC Keyword Member Tests"/KeywordMemberExpressions_TestPage_ReadsVisibleStatesOfQuotedKeywordMembers,
//! KeywordMemberExpressions.al:139-142, also `Rec.Opt = Rec.Opt::"Do"`; the file header :8-9 gives the false row No).
//! Main froze the state at open, before any row, and read No. BC 27 and 28 keep main's open-time value (gate
//! `ProbedValuesDifferFrom29`); that value is not BC's: a probe measured the per-row value there too (runner issue 10839
//! tracks serving it). Entry point: `cue_part_field_visible`
//! (by `control_visible`).

use super::*;

impl Session {
    /// The Visible of field control `idx` of page `st` read from the row the page stands on, when `st` is a CardPart opened
    /// by the test with OpenEdit, `idx` a field bound to a field of Rec directly in a cuegroup, and its own Visible an
    /// expression, on a BC where the gate is on; `None` for every other control and run.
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
            && c.parent
                .is_some_and(|p| page.controls[p].kind == ir::ControlKind::CueGroup)
            && matches!(c.prop("visible"), Some(ir::PropVal::Routine(_)));
        if !measured {
            return Ok(None);
        }
        self.prop_bool_now(st, idx, "visible", true).map(Some)
    }
}

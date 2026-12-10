//! A ListPart that fills its own temporary source in its OnOpenPage reads its rows when its Card host, opened for view,
//! shows no row (al-runner issue 10655). Business Central reads such a part in full, as on a host that stands on a row:
//! corpus PR 2072 (merged into corpus master as e5f2752, not in the pin), tests/al-language/pages/onopenpage-moves-rec/
//! OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow (`open` `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`,
//! `current` `R1`), the same on BC 27.5, 28.5 and 29.0. Until that file is in the corpus pin the shape runs under
//! Assumption::HostNoRowSelfFilledPartReads.
//!
//! Every other part of a Document, Card or ListPlus host opened for view on no row keeps the pinned "no row"
//! (`page_first_row_from`; pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by
//! SubPageLink over a stored table whose rows have the blank key; :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over
//! an empty stored table). Entry point: `Session::self_filled_part_reads` (by `page_first_row_from`).

use super::super::pinned_shape::PinnedPart;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// The pages of the cell, as `part_pages_are` checks them: the host 68779 "LT OFR Host No Row" (OpenFirstRowWhich.al:480), a
/// Card over a temporary table that declares no trigger, whose controls are one field of Rec and the part; the part 68773
/// "LT OFR Part" (:241), a ListPart over a temporary table with no SubPageLink, whose controls are a repeater and fields of
/// Rec, declaring the four logging triggers of the cell (:261-:288) and no other. No page extension or subscriber of either
/// page or of the part's table. The test's own filter on the part is let through here so that a later landing under it is
/// refused (`self_filled_part_reads`); the open itself requires none.
const PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"],
    part_properties: &["sourcetabletemporary"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: true,
    sibling_parts: false,
    user_filter: true,
    temporary: true,
};

impl Session {
    /// Whether part `st` reads its rows although its host shows no row, as the cell measures (see the file header): every
    /// fact required.
    /// - The host is the test's own OpenView (`test_open_view`) on no row, and the test made no call on it or its parts yet
    ///   (`part_steps`, else refused below): the part lands as the host opens.
    /// - The pages are the cell's (`PAGES`), the part declaring all four of its triggers. The part control declares nothing but ApplicationArea: no SubPageLink,
    ///   SubPageView or Provider.
    /// - The part's view holds a row, Rec has no filter and stands on the first row of its view, in the primary key ascending. The host declares no trigger and the part no OnInit, and neither
    ///   page has an extension or a subscriber, so only the part's own OnOpenPage can have put a row in its table (the cell's
    ///   `Log.Fill`, :101).
    ///
    /// When they hold, the shape is marked under Assumption::HostNoRowSelfFilledPartReads. A part with an empty view keeps
    /// the no-row landing: whether BC reads it is not measured, and so does a part whose own OnOpenPage set a filter. The same
    /// part landing again later, after a call of the test (a filter, a refresh), while its table holds a row is refused:
    /// main's "no row" there would contradict the rows the open showed, and no cell measures it.
    pub(in crate::pages) fn self_filled_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        let route = {
            let h = host.borrow();
            h.test_open_view() && h.cursor == Cursor::None
        };
        let plain_control = {
            let engine = self.engine();
            let c = &page_of(&engine, &host).controls[control];
            c.part_link
                .as_ref()
                .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none())
                && c.props.iter().all(|(k, _)| k == "applicationarea")
        };
        let cell_triggers = PAGES.part_triggers.iter().all(|t| self.declares(st, t));
        if !route || !plain_control || !cell_triggers || !self.part_pages_are(st, &PAGES)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let filtered = !rec.borrow().filters.is_empty();
        // Whether the part's table holds a row, whatever Rec's filters.
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.clear();
        self.ret_used = true;
        let table_holds_a_row = matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        );
        if !table_holds_a_row {
            return Ok(false);
        }
        if !Self::part_steps(st).is_some_and(|steps| steps.is_empty()) {
            return unsupported(
                "a part that filled itself in its own OnOpenPage, landing again after a call of the test while its host shows no row (not measured)",
            );
        }
        // The cell's OnOpenPage leaves Rec on the first row by FindFirst (`Log.Fill`, :101, mode FirstRow), in the primary key
        // ascending: another place, key or order keeps the no-row landing.
        let primary_ascending = {
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0
        };
        if filtered || !primary_ascending || !self.on_first_row_of_view(&rec)? {
            return Ok(false);
        }
        assume(Assumption::HostNoRowSelfFilledPartReads);
        Ok(true)
    }
}

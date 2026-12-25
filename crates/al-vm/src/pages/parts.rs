//! Page parts (ADR-012 follow-up): a `part(...)` control of an open page owns a child page state
//! (the `TestPart` handle is that child's `Value::TestPage`). The child opens right after the
//! host's OnOpenPage, and its rows follow the host's current row through `SubPageLink`.

use super::new_row_focus::TypedRow;
use super::part_filter_find::FindPartAt;
use super::part_reload_reads::Reread;
use super::provider_hidden::ProviderPass;
use super::*;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// A part's view (its rows) and the part's place in it (`both_later_row`).
type PartView = (Vec<Vec<Value>>, usize);

/// The filter group `SubPageLink` filters live in
/// (corpus:"SPLG Tests": `FilterGroup(4)` answers the link).
pub(super) const LINK_GROUP: i32 = 4;

/// Which parts [`Session::sync_parts_with`] re-points, and how they read.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Sync {
    /// The host opens: hidden parts read too.
    Open,
    /// Every visible part, first to last.
    Plain,
    /// As `Plain`, for the parts of a host that moves: after a move of its own, a filter set on it. Only this call leaves parts without a source table out, never a `Plain` one of another page that runs
    /// inside the move.
    HostRows,
    /// A row the host's walk passes: the parts read as at `HostRows`. A part that holds an entry keeps it, `move_with_held_parts`
    /// decides about it at the end of the walk.
    PassedRow,
    /// As `Plain`, at a row the host's walk passes: a part that holds an entry keeps it, as at `PassedRow`.
    PlainPassedRow,
    /// The host's GoToKey moved it to another row: as `Plain`, except a part without a link that serves its rows from
    /// OnFindRecord and OnNextRecord (`find_list_part`), which keeps what it shows and runs no trigger
    /// (corpus:"TP PF Part Filter Expression"/Periods_ReadBeforeFilter_ThenFilter_ThenFirst `before`
    /// `expr=0 var=0 item=I1`: the part still shows what it read while the host stood on I1). Another part without a link is not
    /// pinned and reads as before.
    GoToKeyMoved,
    /// The host moved with First, Last, Next or Previous: only the linked parts, hidden ones included.
    Move { backward: bool },
    /// The host's GoToKey or GoToRecord stayed on its row: every visible part as `Plain`, except a list part with OnFindRecord, a
    /// filtered SourceTableView and no row trigger, which is not asked again (corpus branch al-runtime-rs-staging-qc eca98051,
    /// corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH1: OpenEdit, GoToKey('H1'), `part_log = find(=><)=Yes:10000;`
    /// once).
    Stayed,
}

impl Session {
    /// Sets `open = false` on `st` and on the pages it shows as parts, shown or hidden (a part a Visible expression hid
    /// opened with its host and closes with it, its close triggers included: corpus:"W1 Parts Tests"/Part_HiddenByExpressionOrStatically_OnInit); the shown ones move
    /// to `closed_parts`, where the page's own code may still reach them (`held_page_part.rs`). Called again on a closed
    /// page (`page_close` after `close_with`), it keeps them. The close counts as `ClosedBy::Other` unless the caller names
    /// the cause (`mark_closed_as`).
    pub(super) fn mark_closed(&mut self, st: &St) {
        st.borrow_mut().open = false;
        st.borrow_mut().card_landed = false;
        st.borrow_mut().card_landed_flag_field = None;
        st.borrow_mut().card_set_filter_fields.clear();
        st.borrow_mut().closed_by = Some(ClosedBy::Other);
        st.borrow_mut().page_run = None;
        st.borrow_mut().test_filters = Vec::new();
        st.borrow_mut().test_filter_named = None;
        st.borrow_mut().filter_reading = Default::default();
        st.borrow_mut().ws_trigger_order = None;
        st.borrow_mut().factbox_line = Default::default();
        st.borrow_mut().factbox_blank_landing = false;
        st.borrow_mut().left_view_test_filter = Default::default();
        st.borrow_mut().left_view_asked_by = Default::default();
        st.borrow_mut().part_kept_view = Default::default();
        st.borrow_mut().part_open_row = None;
        st.borrow_mut().part_first_fill = None;
        st.borrow_mut().open_read_asks.clear();
        st.borrow_mut().test_writes = Vec::new();
        st.borrow_mut().take_after_new();
        st.borrow_mut().forget_code_inserted_line();
        self.prune_page_held();
        let parts = std::mem::take(&mut st.borrow_mut().parts);
        let hidden = st.borrow().hidden_parts.clone();
        for (_, child) in parts.iter().chain(&hidden) {
            self.mark_closed(child);
        }
        st.borrow_mut().closed_parts.extend(parts);
    }

    /// Creates the page of every part control, before the host's own triggers run: the host's
    /// OnInit and OnOpenPage reach it through `CurrPage.<Part>.Page` (corpus
    /// corpus:page:"TP SrcTemp Host": OnOpenPage hands rows to the part page). A part whose
    /// `Visible` is the literal false is not in the control tree
    /// (corpus:"Test TestPart"/TestPart_InvisiblePart_IsNotInTheControlTreeAtAll).
    pub(super) fn create_parts(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        for (i, c) in page.controls.iter().enumerate() {
            if c.kind != ir::ControlKind::Part || self.part_eliminated(st, i) || self.part_removed(st, i)? {
                continue;
            }
            let Some(part_page) = c.part_page else {
                return unsupported(format!("part {} shows no page", c.name));
            };
            // A part page the host's code reached before the host ran (see `part_page`, pinned by pages/parts) is the
            // one the page opens with: what that call set on it stays (Warehouse Pick Summary.SetRecords hands the summary
            // rows to its part before the page runs).
            let early = {
                let mut s = st.borrow_mut();
                let at = s
                    .hidden_parts
                    .iter()
                    .position(|(c, p)| *c == i && !p.borrow().open && !p.borrow().ran);
                at.map(|at| s.hidden_parts.remove(at).1)
            };
            if let Some(child) = early {
                st.borrow_mut().parts.push((i, child));
                continue;
            }
            let child = Rc::new(RefCell::new(PageState::closed(part_page as u32)));
            child.borrow_mut().host = Some((Rc::downgrade(st), i));
            self.page_instance(&child)?;
            st.borrow_mut().parts.push((i, child));
        }
        Ok(())
    }

    fn init_one_part(&mut self, child: &St) -> Result<(), Signal> {
        if !std::mem::replace(&mut child.borrow_mut().inited, true) {
            self.page_trigger(child, "oninit", vec![])?;
        }
        Ok(())
    }

    /// Runs the OnInit of every part page that has not run it yet.
    pub(super) fn init_parts(&mut self, st: &St) -> Result<(), Signal> {
        let parts = st.borrow().parts.clone();
        for (_, child) in parts {
            if !std::mem::replace(&mut child.borrow_mut().inited, true) {
                self.page_trigger(&child, "oninit", vec![])?;
            }
        }
        Ok(())
    }

    /// Opens the parts right after the host's OnOpenPage: the ones whose `Visible` came out false
    /// are dropped, the others run their OnInit and OnOpenPage.
    pub(super) fn open_parts(&mut self, st: &St) -> Result<(), Signal> {
        // A part is opened inside its host, so the host's read-only state reaches it (corpus
        // corpus:"Test Page New Row Line Tests"/ReadOnlyHostPart_NextPastLastDataRow_ReturnsFalse).
        let mode = if self.page_editable(st) {
            PageMode::Edit
        } else {
            PageMode::View
        };
        let parts = st.borrow().parts.clone();
        let mut kept = Vec::new();
        let mut hidden = Vec::new();
        for (i, child) in parts {
            if self.control_visible(st, i)? {
                kept.push((i, child));
            } else {
                hidden.push((i, child));
            }
        }
        self.refuse_unpinned_hidden_part_on_new_host(st, &hidden)?;
        st.borrow_mut().parts = kept.clone();
        st.borrow_mut().hidden_parts = hidden.clone();
        let mut all: Vec<(usize, St)> = kept.into_iter().chain(hidden).collect();
        all.sort_by_key(|(i, _)| *i);
        for (_, child) in all {
            // A filter the host's OnOpenPage set on the part's Rec (through a procedure of the part) does not narrow the rows the
            // part shows: it opens on all rows and a new line (corpus:"LT Y61 RunPageLink CopyFilter"/G616_PartUpdateForm_VarRec
            // G616_PartUpdateForm_VarRec `part filters=Parent Code: P1` read in the procedure, `part rows` = `P1/A,P1/B,P2/C,/,`).
            if child.borrow().instance.is_some() && self.has_source(&child) {
                self.page_rec(&child).borrow_mut().filters.retain(|f| f.group != 0);
            }
            let writes = self.tx.write_counts.all;
            self.open_page_as(&child, mode, None, None, true)?;
            child.borrow_mut().part_first_fill = Some(self.tx.write_counts.all - writes);
            self.note_part_opened_view(&child);
            self.note_part_open_row(&child);
        }
        Ok(())
    }

    /// Sets the mode of the pages `st` shows as parts, and of theirs.
    pub(super) fn set_part_modes(&mut self, st: &St, mode: PageMode) {
        let parts = st.borrow().parts.clone();
        for (_, child) in parts {
            child.borrow_mut().mode = mode;
            self.set_part_modes(&child, mode);
        }
    }

    /// Whether the part control that shows `st` says `Editable = false`. What that does to the
    /// part's rows is pinned for SetValue, which writes, and for Next from the last row, which answers No
    /// (corpus:"LT R6926 Tests"); New() on such a part is refused.
    pub(super) fn part_control_read_only(&self, st: &St) -> bool {
        let Some((host, idx)) = st.borrow().host.clone() else {
            return false;
        };
        let Some(host) = host.upgrade() else { return false };
        let engine = self.engine();
        matches!(
            page_of(&engine, &host).controls[idx].prop("editable"),
            Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("false")
        )
    }

    pub(super) fn refuse_read_only_part(&self, st: &St, what: &str) -> Result<(), Signal> {
        if self.part_control_read_only(st) {
            return unsupported(format!(
                "{what} through a part whose control says Editable = false (not pinned)"
            ));
        }
        Ok(())
    }

    /// Next from the last row of a page that has a new-row line: it lands on that line and answers Yes. A part whose control
    /// says Editable = false has none: Next answers No and the part stays on its last row, as on a part page that is not
    /// editable or allows no insert (corpus:"LT R6926 Tests"/R6926_CtlRO_Walk `next_walk = Yes[L2] No`,
    /// corpus:"LT R6926 Tests"/R6926_CtlRO_LastNextPrevious `next_after_last = No[L2]`, corpus:"LT R6926 Tests"/R6926_CtlRO_GoToRecord `next_after_goto = No[L2]`).
    pub(super) fn walk_onto_new_line(&mut self, st: &St) -> Result<bool, Signal> {
        if self.part_control_read_only(st) {
            return Ok(false);
        }
        self.land_on_new_line(st)?;
        Ok(true)
    }

    /// The `SubPageView` of the part control that shows `st`.
    pub(super) fn sub_page_view(&self, st: &St) -> Option<String> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let engine = self.engine();
        page_of(&engine, &host).controls[idx].part_link.as_ref()?.view.clone()
    }

    /// Whether `st` is a page that ran modally and closed with OK (or LookupOK), or a part it showed while open. Its code may
    /// still call `CurrPage.Update` and `CurrPage.SaveRecord` then: they do nothing and raise no error (pages/
    /// corpus:"LT Y37 PC Tests"/LT_C314_AfterRunModalOK_UpdateAndSave, the stored row unchanged).
    pub(super) fn closed_after_modal_ok(&self, st: &St) -> bool {
        let closed_ok = |p: &St| {
            let s = p.borrow();
            !s.open && s.ran && s.last_run_modal == Some(true) && matches!(s.result.as_deref(), Some("OK" | "LookupOK"))
        };
        let host = st.borrow().host.clone();
        match host {
            None => closed_ok(st),
            Some((h, _)) => h.upgrade().is_some_and(|h| {
                h.borrow().host.is_none()
                    && closed_ok(&h)
                    && h.borrow().closed_parts.iter().any(|(_, c)| Rc::ptr_eq(c, st))
            }),
        }
    }

    /// The filter a `field(filter(F))` link entry puts on a part's (or a run page's) field of type `ty`, from host field `hf` of
    /// `host`: the host field's value read as a filter text, as SetFilter reads it (corpus:"LT Y37 LF Tests":
    /// 183-202 `A1`, `A1|A3`, `A1..A3`, `A*`, `<>A2`; corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter a formatted RecordId on a RecordId field; corpus:"LT Y37 LF Tests"/LT_C311_Link_FlowFilterTarget a FlowFilter
    /// target); a blank value sets no filter (corpus:"LT Y37 LF Tests"/LT_C311_Link_FilterBlank); a FlowFilter host field gives its filter text (corpus:"LT Y37 LF Tests"/LT_C311_Link_HostFlowFilter). A value too
    /// long for a Code or Text target raises no error and finds no row (corpus:"LT Y37 LF Tests"/LT_C311_Link_FilterNotParsable). `None` for no filter.
    pub(super) fn link_filter_of_host_field(
        &mut self,
        host: &Rec,
        hf: usize,
        ty: &RtType,
    ) -> Result<Option<FilterExpr>, Signal> {
        let host_table = self.table(host)?;
        let text = if host_table.fields[hf].stored {
            match &host.borrow().fields[hf] {
                Value::Text(t) | Value::Code(t) => t.to_string(),
                other => {
                    return unsupported(format!(
                        "a link field(filter(...)) from a host value {} (not pinned)",
                        other.describe()
                    ));
                }
            }
        } else {
            let filters: Vec<FilterExpr> = host
                .borrow()
                .filters
                .iter()
                .filter(|f| f.field == hf)
                .map(|f| f.expr.clone())
                .collect();
            match filters.as_slice() {
                [] => String::new(),
                [one] => self.filter_text(one)?,
                _ => {
                    return unsupported(
                        "a link field(filter(...)) from a FlowFilter host field filtered in two filter groups (not pinned)",
                    );
                }
            }
        };
        if text.is_empty() {
            return Ok(None);
        }
        // A value longer than the target field finds no row and raises no error (:206-225, letters only); a longer value with
        // filter characters is not pinned.
        if let RtType::Code(Some(n)) | RtType::Text(Some(n)) = ty {
            if text.chars().count() > *n as usize {
                if text.chars().all(|c| c.is_ascii_alphanumeric()) {
                    return Ok(Some(FilterExpr::Or(Vec::new())));
                }
                return unsupported(
                    "a link field(filter(...)) whose value is longer than the part's field (not pinned)",
                );
            }
        }
        // A RecordId target reads the text as SetFilter does (corpus:"LT WC Record Id Filter"; corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter).
        if matches!(ty, RtType::Library(al_builtins::library_kind::LibraryKind::RecordId)) {
            return match self.record_id_filter_text(&text)? {
                Some(Ok(expr)) => Ok(Some(expr)),
                _ => unsupported(
                    "a link field(filter(...)) on a RecordId field of a text other than one RecordId (not pinned)",
                ),
            };
        }
        self.parse_filter_text(&text, ty)
            .map(Some)
            .map_err(|e| Signal::unsupported(format!("SubPageLink field(filter(...)): {e}")))
    }

    /// Whether the link of part control `control` of `host` has a `field(filter(F))` entry whose host (or provider) value is blank.
    fn field_filter_link_blank(&mut self, host: &St, control: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
            return Ok(false);
        };
        let hfs: Vec<usize> = link
            .entries
            .iter()
            .filter_map(|e| match e {
                ir::LinkEntry::FieldFilter(_, hf) => Some(*hf),
                _ => None,
            })
            .collect();
        if hfs.is_empty() {
            return Ok(false);
        }
        let Some(src) = self.link_page(host, control).filter(|p| self.has_source(p)) else {
            return Ok(false);
        };
        let rec = self.page_rec(&src);
        for hf in hfs {
            if self.link_filter_of_host_field(&rec, hf, &RtType::Text(None))?.is_none() {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The page shown by part control `control` of `st`.
    pub(super) fn part_page(&mut self, st: &St, control: usize, runtime: bool) -> Result<St, Signal> {
        // A Page variable's procedure that reaches a part before the page ever ran (Check Credit Limit.PopulateDataOnNotification,
        // which Cust-Check Cr. Limit calls on a Page variable to fill a notification) gets the part page created and not opened, as
        // a hidden part is (corpus:"LT NeverRan ReadRec", corpus:"LT NeverRan Update", corpus:"LT NeverRan GetRecord", corpus:"LT NeverRan SetRecord"); after the page ran and closed, `closed_page_part` decides.
        let never_ran = runtime && !st.borrow().open && !st.borrow().ran;
        if never_ran {
        } else {
            match self.require_open(st) {
                // The page ran and is closed: what its code reaches through the part (`held_page_part.rs`).
                Err(Signal::Error(e)) if runtime && e.code == "TestPageNotOpened" => {
                    return self.closed_page_part(st, control);
                }
                r => r?,
            }
        }
        let found = st
            .borrow()
            .parts
            .iter()
            .find(|(i, _)| *i == control)
            .map(|(_, c)| c.clone());
        // The page's own code reaches a part whose Visible came out false (Base Application's journals call
        // `CurrPage.WorkflowStatusBatch.PAGE.SetFilterOnWorkflowRecord` behind `Visible = <variable>`; Tests-General
        // Journal, 7 tests; corpus:"LT HP Editable Tests").
        // A part whose Visible expression came out false is in the test page too, answering Visible() No and First() Yes
        // (corpus:"LT PnG Part Triggers"/HiddenPartExpression); only a literal `Visible = false` leaves it out
        // (testpart/TestPartNotOnThePage, which never creates the part).
        let found = found.or_else(|| {
            // Test code finds it only when the Visible expression hid it; a part a literal `Visible = false` left out, which page
            // code created on first reach, stays "not found" (corpus:"LT P99 InvisiblePart"/P99_StaticInvisible).
            st.borrow()
                .hidden_parts
                .iter()
                .find(|(i, _)| *i == control)
                .map(|(_, c)| c.clone())
                // A part the session's application areas removed is not on the test page either (types/operators-expressions/
                // corpus:"LT P142 Hidden Part Tests"/P142_ServiceAreaPartRemoved: `The part with ID = n was not found on the page.`).
                .filter(|_| runtime || !(self.part_eliminated(st, control) || self.off_page(st, control)))
        });
        // A part the control tree dropped (Visible = false, or an ApplicationArea the session does not enable) is
        // still there for the page's own code: Base Application's Sales Credit Memo calls
        // `CurrPage.IncomingDocAttachFactBox.Page.LoadDataFromRecord(Rec)` in OnAfterGetCurrRecord. It is created on the first such reach, not opened, and kept out of the tree (corpus:"LT HP Editable Tests": Editable_LiteralInvisible_OpenEdit, Editable_ExprInvisible_OpenEdit).
        let found = match found {
            None if runtime => {
                let engine = self.engine();
                let part_page = page_of(&engine, st).controls[control].part_page;
                match part_page {
                    Some(pp) => {
                        let child = Rc::new(RefCell::new(PageState::closed(pp as u32)));
                        child.borrow_mut().host = Some((Rc::downgrade(st), control));
                        self.page_instance(&child)?;
                        st.borrow_mut().hidden_parts.push((control, child.clone()));
                        self.init_one_part(&child)?;
                        // It is not opened: its OnOpenPage and OnAfterGetRecord do not run, only the call that reached it
                        // (corpus:"LT P99 InvisiblePart"/P99_StaticInvisible, the log is
                        // `host-OnAfterGetCurrRecord | part-Ping | host-after-Ping`).
                        Some(child)
                    }
                    None => None,
                }
            }
            other => other,
        };
        match found {
            Some(c) => Ok(c),
            None => {
                // Text and code: corpus:"Probe Part Triggers"/Part_BlankLine_RunsOnNewRecord, corpus:"Probe Part Triggers"/TestPart_NotOnThePage_FullTextShapeAndCode. The id is
                // `control_id` of the declaring object and the part's name (corpus:"Test TestPart"/TestPart_Visible_AnswersTrueForAReachablePart).
                let engine = self.engine();
                let ctl = &page_of(&engine, st).controls[control];
                let declaring = self.object_id_of(ctl.owner.unwrap_or(st.borrow().object as usize) as u32)?;
                Err(error_code(
                    format!(
                        "The part with ID = {} was not found on the page.",
                        control_id(declaring, &ctl.name)
                    ),
                    "TestPartNotFound",
                ))
            }
        }
    }

    /// Reads the link of every part off the host's current row and loads the parts' first rows.
    /// Providers go first: a part linked through `Provider` reads the provider's current row.
    pub(super) fn sync_parts(&mut self, st: &St) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::Plain)
    }

    /// [`Self::sync_parts`] for the parts of a host that moves (`Sync::HostRows`).
    pub(super) fn sync_parts_of_host_rows(&mut self, st: &St) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::HostRows)
    }

    /// [`Self::sync_parts_of_host_rows`] at a row the host's walk passes (`Sync::PassedRow`).
    pub(super) fn sync_parts_of_passed_row(&mut self, st: &St) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::PassedRow)
    }

    /// [`Self::sync_parts`] at a row the host's walk passes (`Sync::PlainPassedRow`).
    pub(super) fn sync_parts_at_passed_row(&mut self, st: &St) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::PlainPassedRow)
    }

    /// [`Self::sync_parts`] as the host opens: the parts hidden by a Visible expression read their rows too, in the order of the
    /// controls (corpus:"LT P99 InvisiblePart"/P99_FlagFalseAtOpen).
    pub(super) fn sync_parts_at_open(&mut self, st: &St) -> Result<(), Signal> {
        let before = std::mem::replace(&mut self.part_open_running, true);
        let r = self.sync_parts_with(st, Sync::Open);
        self.part_open_running = before;
        r
    }

    /// [`Self::sync_parts`] after the host moved to another row with First, Last, Next or Previous. Only the parts with a
    /// SubPageLink read their rows again; a part without one keeps what it shows and runs no trigger
    /// (corpus:"LT PartReads Open"/Next_SixParts_ReadsPerPartAfterHostMove, corpus:"LT PartReads Open"/LastPrevious_SixParts_ReadsPerPartAfterHostMove, corpus:"LT PartReads Open"/OpenView_SixParts_RowsPerPartAtEachHostRow, corpus:"LT PartReads Open"/OpenView_SixParts_ReadsAfterPartNavigation, `-Plain` and `-View` empty;
    /// corpus:"LT PartView Filter"/Next_GreaterThanTenView_ReadsAfterHostMove#'next-GtOnly' `next-GtOnly`; types/operators-expressions/
    /// corpus:"LT P142 Hidden Part Tests"/P142_BasicAreaPartKept, corpus:"LT P142 Hidden Part Tests"/P142_NoAreaPart). A linked part hidden by a Visible expression reads too (corpus:"LT PartReads Open" `-Hidden`).
    /// After Previous and First the linked parts read their rows last to first, once each (corpus:"LT PartReads Open"/OpenView_SixParts_RowsPerPartAtEachHostRow, corpus:"LT PartReads Open"/OpenView_SixParts_ReadsAfterPartNavigation: 1, 2
    /// and 3 rows; corpus:"LT PartView Filter"/Next_GreaterThanTenView_ReadsAfterHostMove); after Next and Last first to last, then the first row once more.
    pub(super) fn sync_parts_after_move(&mut self, st: &St, backward: bool) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::Move { backward })
    }

    /// [`Self::sync_parts`] after a GoToKey or GoToRecord of the host that stayed on its row (`Sync::Stayed`).
    /// A host's Next() from a row whose part showed no row: the part's triggers on the row it lands on see as xRec the row the
    /// part held before it landed on its blank line, not the blank line (corpus:"LT QJ Part Propagation Tests"/QN_EmptyPart_HostNext_ThenNextAgain
    /// QN_EmptyPart_HostNext_ThenNextAgain `log-move = S.AGCR(50000 r=5 x=3)` from H3 without lines after H2's line 30000 r=3;
    /// corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostNext_Steps `log-next-3`). Pinned for Next only; the other moves keep the blank xRec as before.
    pub(super) fn restore_held_xrec_of_empty_parts(&mut self, st: &St) {
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for child in parts {
            let held = {
                let c = child.borrow();
                (c.open && c.cursor == Cursor::NewLine && c.draft && !c.dirty && c.window.is_empty())
                    .then(|| c.empty_part_xrec.clone())
                    .flatten()
            };
            if let Some(x) = held {
                self.set_xrec_fields(&child, x);
            }
        }
    }

    /// [`Self::sync_parts`] after a host move other than Next, Previous, a First or Last that moved, a GoToKey or GoToRecord that
    /// stayed and New: a GoToKey that left the row (`left_row`) and walked no parts is `Sync::GoToKeyMoved`.
    pub(super) fn sync_parts_after_other_move(
        &mut self,
        st: &St,
        name: PageMethod,
        left_row: bool,
    ) -> Result<(), Signal> {
        if name == PageMethod::GoToKey && left_row && !st.borrow().walk_synced_parts {
            return self.sync_parts_with(st, Sync::GoToKeyMoved);
        }
        self.sync_parts_of_host_rows(st)
    }

    pub(super) fn sync_parts_stayed(&mut self, st: &St) -> Result<(), Signal> {
        self.sync_parts_with(st, Sync::Stayed)
    }

    fn sync_parts_with(&mut self, st: &St, how: Sync) -> Result<(), Signal> {
        // Every part reads its rows now, so the reload a drilldown's Update left (`part_reload_two_parts.rs`) is done.
        st.borrow_mut().part_pass.deferred = false;
        Self::clear_write_marks(st);
        let engine = self.engine();
        let page = page_of(&engine, st);
        let opening = how == Sync::Open;
        let mut parts = st.borrow().parts.clone();
        // A part a Visible expression hid stays in the TestPage tree and follows its host like a shown one, on a GoToKey and a
        // GoToRecord too, inside a Provider chain (corpus:"LT PV Provider Matrix" Provider_BothHidden_OpenViewAndGoToKey
        // `h2` after GoToKey: `lines-row(0) | detail-row()`) and outside every chain (corpus:"LT HO Outside Chain"/Plain_FbHidden_OpenEditGoToKeyNext
        // Plain_FbHidden_OpenEditGoToKeyNext `gotokey_h2` `host-row(H1) | host-row(H2) | fb-row(H2)`, the same as its shown twin
        // corpus:"LT HO Outside Chain"/Plain_FbShown_OpenEditGoToKeyNext; the variable in a page extension, after an action too: corpus:"TP HX Hidden Ext Part"/Hidden_OpenEdit_HostActions, corpus:"TP HX Hidden Ext Part"/Hidden_OpenEdit_GoToKey_Log).
        let hidden = st.borrow().hidden_parts.clone();
        parts.extend(
            hidden
                .into_iter()
                .filter(|(i, c)| !self.part_eliminated(st, *i) && (opening || c.borrow().open)),
        );
        parts.sort_by_key(|(i, _)| *i);
        // Whether this call can leave the row a part's held entry belongs to (`keeps_held_part`). Every kind chooses.
        let left_row = match how {
            Sync::Move { .. } | Sync::GoToKeyMoved | Sync::Plain => !st.borrow().draft,
            // Only New() keeps the part's save: a filter that leaves no row also stands on a new line, and fails it
            // (standalone-r6-host-moves-11383, `FiltNone`).
            Sync::HostRows => {
                let s = st.borrow();
                !(s.draft && s.draft_from_new)
            }
            Sync::Open | Sync::Stayed | Sync::PassedRow | Sync::PlainPassedRow => false,
        };
        let mut reading = Vec::with_capacity(parts.len());
        for (i, child) in parts {
            if !self.keeps_held_part(st, &child, left_row)? {
                reading.push((i, child));
            }
        }
        let mut parts = reading;
        if opening {
            self.refuse_factbox_vs_extension_chain(st)?;
            self.read_blank_before_parts_turning_visible(st)?;
        }
        self.note_hidden_part_found_visible(st, &parts, opening)?;
        // A part without a source table has no rows: BC reads nothing of it when its host moves, neither a row nor its
        // triggers (corpus PR 2693 "LT GKM"; al-runner issue 11548). A row its Document walk passes and a
        // filter set on it are moves too.
        let document_host = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Document | al_ir::PageType::Card | al_ir::PageType::ListPlus)
        );
        // A move of `Sync::Move` and a Document host that stayed leave these parts out below, so they need no assumption there.
        // The call says whose parts read: the session's `host_move_running` also holds while a page opened inside the move
        // reads its own.
        // A filter that leaves the host without a row is no such move: the part runs its OnAfterGetCurrRecord there
        // (corpus PR 2698 "LT SLH Matrix Tests", the FilterNone cells).
        let host_moves = st.borrow().cursor == Cursor::Row
            && (matches!(how, Sync::HostRows | Sync::PassedRow | Sync::GoToKeyMoved)
                || (how == Sync::Stayed && !document_host));
        if host_moves {
            // Only a dropped part whose row read would run code makes the outcome differ from reading it.
            if parts
                .iter()
                .any(|(_, child)| !self.has_source(child) && self.no_source_row_runs_code(child))
            {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessPartNotReadAtHostMove);
            }
            parts.retain(|(_, child)| self.has_source(child));
        }
        if how == Sync::GoToKeyMoved {
            let mut read = Vec::new();
            for (i, child) in parts {
                let linked = page.controls[i]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| !l.entries.is_empty());
                if linked || !Self::find_part_calls(&child, FindPartAt::HostGoToKey) || !self.find_list_part(&child)? {
                    read.push((i, child));
                }
            }
            parts = read;
        }
        if let Sync::Move { .. } = how {
            let mut linked = Vec::new();
            for (i, child) in parts {
                let entries = page.controls[i]
                    .part_link
                    .as_ref()
                    .map(|l| &l.entries[..])
                    .unwrap_or(&[]);
                if entries.is_empty() {
                    continue;
                }
                // A part linked by `const` and `filter` terms only reads nothing off the host's row; whether it reads its rows
                // again after a move is not pinned.
                let reads_a_field = entries.iter().any(|e| e.host_field().is_some());
                if !reads_a_field && child.borrow().open {
                    return unsupported(
                        "a host move with a part linked by const or filter terms only (whether it reads its rows again is not pinned)",
                    );
                }
                linked.push((i, child));
            }
            parts = linked;
        }
        let has_provider = |i: usize| {
            page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_some())
        };
        for pass in [false, true] {
            for (i, child) in &parts {
                // A part the host's read of this move refilled is read already (`part_refill_from_host.rs`).
                let refilled = child.borrow().host_refill.refilled_in_running_move();
                if has_provider(*i) == pass && !child.borrow().quiet_at_close && !refilled {
                    // A part's view set back as its host opens or moves (`part_kept_view.rs`).
                    let kept_view_back = if opening {
                        self.opened_view_at_host_open(st, *i, child)?
                    } else {
                        (self.host_move_running.is_some() || matches!(how, Sync::Move { .. }))
                            && self.kept_view_at_host_move(st, *i, child)?
                    };
                    // A GoToKey of a Document host onto the row it stands on reads the host again, not its parts (pages/
                    // lt-qj-part-propagation/QjPartPropagation.al:485 QJ_Both_PartModifiesHost_ThenHostSave `log-open`, :714
                    // QJ_SubformSaveRecord_StoredRow `log-open = S.AGCR(10000 r=1 x=0)`). So does a Card or ListPlus host
                    // (:3963 QT_HostCard_OpenEdit_GoToKey_PartUpdate and :4135 QT_HostListPlus_ `log-gotokey = H.AGR(H1 t=1
                    // x=H1) H.AGCR(H1 t=1 x=H1)`, with Both :4049 and :4221; :2128 QN_Card_PartUpdate_HostRowUnchanged `log-open`).
                    // A part with a field(filter(...)) entry whose host value is blank (it sets no filter) reads its row again
                    // (corpus:"LT Y37 LF Tests": after OpenEdit and GoToKey on the same row, `LP.c A1 ...;
                    // LP.c A1 ...` on a Card whose second entry is blank, corpus:"LT Y37 LF Tests"/LT_C311_Link_FilterValue, corpus:"LT Y37 LF Tests"/LT_C311_Link_FilterBlank, corpus:"LT Y37 LF Tests"/LT_C311_Link_FlowFilterTarget; on a Document with a blank value, corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter and
                    // corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter_Blank, the provider-linked part too); with every such value set it does not (corpus:"LT Y37 LF Tests"/LT_C311_Provider_RecordIdFilter `EP.c 1` once, corpus:"LT Y37 LF Tests"/LT_C311_Provider_LineFilterOnDocument).
                    let blank_field_filter = how == Sync::Stayed && self.field_filter_link_blank(st, *i)?;
                    if how == Sync::Stayed && child.borrow().open && document_host && !blank_field_filter {
                        continue;
                    }
                    if how == Sync::Stayed && child.borrow().open && self.filtered_find_list_without_row_triggers(child)
                    {
                        // The part asks its page nothing while the host stays (corpus:"LT QC Find View Tests"/DocPart_OpenEdit_LinesOfH2, `part_walk_log` empty).
                        continue;
                    }
                    if opening && self.view_names_link_field(st, *i, child)? {
                        child.borrow_mut().read_backwards = Some(crate::pages::ReadBackwards::AtOpen);
                    }
                    if let Sync::Move { backward: true } = how {
                        // The pinned parts walk the table backwards. A part with its own OnFindRecord or OnNextRecord reads as after
                        // a forward move, `Find(=><)`, OnAfterGetRecord, `Next(1)`, `Next(-1)` (corpus:"LT PartReads Open"
                        // SH_FindRecordPart_HostFirstAfterGoToKey `first part log`, SH_FindRecordPart_HostNextLastPrevious
                        // `previous part log`).
                        if !(self.declares(child, "onfindrecord") || self.declares(child, "onnextrecord")) {
                            child.borrow_mut().read_backwards = Some(crate::pages::ReadBackwards::AfterMove);
                        }
                    }
                    // A FactBox part of a Provider chain does not read again when the host it stands on is inserted by the first
                    // call on a part (corpus:"LT PV Provider Matrix" Provider_PartsAddedByPageExtensionInFactBoxes_OpenNew `new`
                    // ends at `detail-row()`, the read follows with the key: `keyed` `lines-row(0)`).
                    if matches!(
                        how,
                        Sync::Plain | Sync::PlainPassedRow | Sync::HostRows | Sync::PassedRow | Sync::GoToKeyMoved
                    ) && child.borrow().chain_refill == ChainRefill::Skipped
                    {
                        continue;
                    }
                    if matches!(
                        how,
                        Sync::Plain | Sync::PlainPassedRow | Sync::HostRows | Sync::PassedRow | Sync::GoToKeyMoved
                    ) && self.chain_part_back_walk(st, *i, child)
                    {
                        child.borrow_mut().read_backwards = Some(crate::pages::ReadBackwards::AfterMove);
                    }
                    // Such a part reads nothing on a host move that keeps its link values, forward or back (corpus:"LT PartReads Open"
                    // SH_FindRecordPart_HostNextLastPrevious `next x3 part log`: one read for three moves, two of them inside
                    // H1).
                    self.part_sync_keeps_same_link = (matches!(how, Sync::Move { .. })
                        && (self.declares(child, "onfindrecord") || self.declares(child, "onnextrecord")))
                    .then_some(false)
                    // A part linked through a Provider whose row did not change keeps what it shows (see `keeps_provider_link`).
                    .or_else(|| (has_provider(*i) && self.link_by_fields_only(st, *i)).then_some(true));
                    let r = self.sync_part(st, *i, child);
                    self.part_sync_keeps_same_link = None;
                    r?;
                    if kept_view_back {
                        self.kept_view_link_first(child);
                    }
                    // A part that found no row to fill does not carry the order to a later fill.
                    child.borrow_mut().read_backwards = None;
                }
            }
        }
        Ok(())
    }

    /// A host of another type than Document: the parts with a SubPageLink read their rows again from the first, as after a
    /// refresh of the host (corpus:"Probe Part Triggers": HostCurrPageUpdate_ReReadsThePart), without the host
    /// reading its own row. Not pinned: assumption host-save-record-refreshes-linked-parts.
    fn refresh_linked_parts_after_save(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let parts: Vec<(usize, St)> = st
            .borrow()
            .parts
            .iter()
            .filter(|(i, c)| {
                c.borrow().open
                    && page.controls[*i]
                        .part_link
                        .as_ref()
                        .is_some_and(|l| l.entries.iter().any(|e| e.host_field().is_some()))
            })
            .cloned()
            .collect();
        if parts.is_empty() {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HostSaveRecordRefreshesLinkedParts);
        let has_provider = |i: usize| {
            page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_some())
        };
        for pass in [false, true] {
            for (i, child) in &parts {
                if has_provider(*i) == pass && !child.borrow().quiet_at_close {
                    self.sync_part(st, *i, child)?;
                }
            }
        }
        Ok(())
    }

    /// A host control's OnValidate called `CurrPage.SaveRecord` (and no `CurrPage.Update`), whether the row changed or not:
    /// every part of the host reads its rows again where it stands, the linked and the unlinked ones, and the host reads
    /// nothing (corpus:"LT QI SP Tests"/QI_HostSaveRecord_ChangedValue, corpus:"LT QI SP Tests"/QI_HostSaveRecord_SameValue _SameValue, corpus:"LT QI SP Tests"/QI_HostSaveRecord_PartMovedToSecondRow _PartMovedToSecondRow,
    /// corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSaveRecord). Pinned for a Document host whose parts are ListParts of 2 to 4 rows standing
    /// on a stored row; any other shape is refused.
    pub(super) fn reread_parts_after_host_save_record(&mut self, st: &St) -> Result<(), Signal> {
        let parts: Vec<(usize, St)> = st
            .borrow()
            .parts
            .iter()
            .filter(|(_, c)| c.borrow().open)
            .cloned()
            .collect();
        if parts.is_empty() {
            return Ok(());
        }
        let facts = &self.engine.object_facts;
        let object = st.borrow().object as usize;
        if facts[object].page_type != Some(al_ir::PageType::Document) {
            // Kept, not pinned: a host of another type reads its linked parts again from their first rows, as before the
            // Document host was pinned (baseline case 60412 testpart/... NewHostRowSavedByItsOwnTrigger_IsInsertedOnce).
            return self.refresh_linked_parts_after_save(st);
        }
        if !st.borrow().hidden_parts.is_empty() {
            // A host with a part hidden by a Visible expression is not pinned: its linked parts read again from their first
            // rows as before, under assumption host-save-record-refreshes-linked-parts (Microsoft's Tests-ERM ERM Purchase
            // Subform 134394 and Document Totals Pages: Purchase documents have such parts; 30 tests pass through it).
            return self.refresh_linked_parts_after_save(st);
        }
        for (_, child) in &parts {
            let o = child.borrow().object as usize;
            let list_part =
                matches!(&self.engine.object_facts[o].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart");
            let (cursor, draft, dirty) = {
                let c = child.borrow();
                (c.cursor, c.draft, c.dirty)
            };
            if !list_part
                || !self.has_source(child)
                || cursor != Cursor::Row
                || draft
                || dirty
                || self.declares(child, "onfindrecord")
                || self.declares(child, "onnextrecord")
            {
                return unsupported(
                    "CurrPage.SaveRecord in a host control's OnValidate with a part that is not a ListPart standing on a stored row (the part reads are not pinned)",
                );
            }
        }
        for (_, child) in &parts {
            self.reread_part_in_place(child, Reread::AfterSaveRecord)?;
        }
        Ok(())
    }

    /// The open parts of `st` (shown, and hidden by a Visible expression) whose `CurrPage.Update` waits for its refresh.
    pub(super) fn parts_waiting_refresh(&self, st: &St) -> Vec<(usize, St)> {
        let s = st.borrow();
        s.parts
            .iter()
            .chain(s.hidden_parts.iter())
            .filter(|(_, c)| c.borrow().open && c.borrow().refresh.asked())
            .cloned()
            .collect()
    }

    /// The host's own code (its OnAfterGetCurrRecord as it opens or moves) called a procedure of a part that ran
    /// `CurrPage.Update`: once the host's parts have followed its row, such a part fills its rows again from the first, as
    /// it does when it opens (corpus:"LT HP UpdateFalse Tests"/UpdateFalse_ExprInvisible_OpenEdit and
    /// HiddenPartCurrPageUpdateTrue.al:196-198: `part-OnAfterGetRecord:1 | :2 | :1` after `host-end`, twice at open, once
    /// after Next). `before` are the parts that waited already before the host's code ran. Pinned for a part without a
    /// SubPageLink hidden by a Visible expression, standing on no row typed into; any other part is refused.
    /// `pinned` is false for a host move other than Next; `skipped_unlinked` says the move left the parts without a link alone.
    pub(super) fn refresh_parts_asked_by_host(
        &mut self,
        st: &St,
        before: &[(usize, St)],
        pinned: bool,
        skipped_unlinked: bool,
    ) -> Result<(), Signal> {
        let asked = self.parts_waiting_refresh(st);
        if asked.is_empty() {
            return Ok(());
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        for (i, child) in asked {
            let newly = !before.iter().any(|(b, _)| *b == i);
            let hidden = st.borrow().hidden_parts.iter().any(|(h, _)| *h == i);
            let linked = page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| !l.entries.is_empty() || l.provider.is_some());
            let (draft, dirty) = {
                let c = child.borrow();
                (c.draft, c.dirty)
            };
            let shape_pinned = newly
                && pinned
                && hidden
                && !linked
                && !draft
                && !dirty
                && !self.declares(&child, "onfindrecord")
                && !self.declares(&child, "onnextrecord");
            if !shape_pinned {
                // Kept, not pinned: before this refresh was pinned such a request was not carried out on its own. Refusing it
                // loses baseline cases, so the earlier behavior stays: at open nothing more happens (handlers/
                // corpus:"TPAROKP Tests"/PrecompiledPageRunObjectNamingASharedNameAsAPageOpensThePage, Base Application's Receivables-Payables); after a
                // host move that left a shown part without a link alone, that part fills again, as every move made it do
                // before (crates/al-test-cli/tests/suite/list_read_order.rs, Microsoft's ERM Base Calendar 134233).
                if skipped_unlinked && !hidden && !linked {
                    child.borrow_mut().refresh.cancel();
                    if !self.refill_part_after_host_next(st, i, &child)? {
                        self.sync_part(st, i, &child)?;
                    }
                }
                continue;
            }
            child.borrow_mut().refresh.cancel();
            self.sync_part(st, i, &child)?;
        }
        Ok(())
    }

    /// Whether the part control's SubPageView restricts, with any condition, a field its SubPageLink also names.
    /// Such a part reads its rows last to first, once each, when the host opens (corpus:"LT PartReads Open":
    /// OpenView_SixParts_ReadsPerPartLogged `open-Same`, 3 rows; corpus:"LT PnG Part Triggers":
    /// OpenOrderOfHostWithSixParts, 2 rows). The link overrides the view on that field, whatever the condition: filter('H1|H2'),
    /// filter('<>H1'), filter('H2') and filter('H2..H3') give the reads and rows of the host's key
    /// (corpus:"LT Y80 SV Tests", Y80_SV_F1_* to Y80_SV_F4_* and Y80_SV_All_*; needs corpus bump).
    fn view_names_link_field(&self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, host);
        let Some(link) = page.controls[control].part_link.as_ref() else {
            return Ok(false);
        };
        let Some(view) = link.view.as_ref() else {
            return Ok(false);
        };
        if !self.has_source(child) {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(child))?;
        let view = view.to_ascii_lowercase();
        let mut found = false;
        for entry in &link.entries {
            let ir::LinkEntry::Field(pf, _) = entry else { continue };
            let name = table.fields[*pf].name.to_ascii_lowercase();
            for form in [format!("\"{name}\""), name.clone()] {
                let Some(at) = view
                    .find(&format!("{form} ="))
                    .or_else(|| view.find(&format!("{form}=")))
                else {
                    continue;
                };
                let after = view[at + form.len()..]
                    .trim_start()
                    .trim_start_matches('=')
                    .trim_start();
                // A single value (`const(..)` or `filter('H2')`) reads like a const; a list, a range or a negation reads like a
                // part with no condition on the field (Y80_SV_F1..F4).
                found = after.starts_with("const(") || single_value_filter(after);
                // Pinned for a part that serves its rows from the table (Y80_SV_*). A part with OnFindRecord or OnNextRecord reads
                // and logs its filter groups differently (corpus:"LT SM F3 Part Filters", F3PartTests.al): refused as before.
                if !after.starts_with("const(")
                    && (self.declares(child, "onfindrecord") || self.declares(child, "onnextrecord"))
                {
                    return unsupported(format!(
                        "a SubPageView condition other than const on the linked field {name} of a part with OnFindRecord or OnNextRecord (not pinned)"
                    ));
                }
                break;
            }
        }
        Ok(found)
    }

    /// Whether a part linked on host field `pos` links a field whose TableRelation names a table other than the host's.
    fn part_link_relates_elsewhere(&self, st: &St, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let host_table = self.table(&self.page_rec(st))?.name.to_ascii_lowercase();
        let parts = st.borrow().parts.clone();
        for (i, child) in &parts {
            let Some(link) = page.controls[*i].part_link.as_ref() else {
                continue;
            };
            if link.provider.is_some() || !self.has_source(child) {
                continue;
            }
            let ti = self.page_rec(child).borrow().table as usize;
            let Some(table) = engine.program.objects[ti].table.as_ref() else {
                continue;
            };
            for e in &link.entries {
                if let ir::LinkEntry::Field(pf, hf) = e
                    && *hf == pos
                    && table.fields[*pf]
                        .relation_table
                        .as_ref()
                        .is_some_and(|t| *t != host_table)
                {
                    return Ok(true);
                }
            }
        }
        Ok(false)
    }

    /// Refuses a call on a page, or on a part of a page, that reached a state whose behavior is not pinned.
    pub(super) fn refuse_unpinned_state(&self, st: &St) -> Result<(), Signal> {
        self.refuse_after_failed_close_save(st)?;
        self.refuse_unpinned_state_only(st)
    }

    /// `refuse_unpinned_state` without the check of a failed save at Close.
    pub(super) fn refuse_unpinned_state_only(&self, st: &St) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let why = st
            .borrow()
            .unpinned_state
            .clone()
            .or_else(|| host.and_then(|h| h.borrow().unpinned_state.clone()));
        match why {
            Some(why) => unsupported(why),
            None => Ok(()),
        }
    }

    /// A write into part `child` moves the focus out of its sibling parts: a row typed into one of them is saved first
    /// (pages/parts/PagePartLinkUnsavedHost.al:242, the line typed into LinesG is stored once LinesH is
    /// written, LinesH's own line is not).
    pub(super) fn save_sibling_parts(&mut self, child: &St) -> Result<(), Signal> {
        let Some(host) = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        let siblings: Vec<St> = host
            .borrow()
            .parts
            .iter()
            .map(|(_, c)| c.clone())
            .filter(|c| !Rc::ptr_eq(c, child) && c.borrow().open && c.borrow().dirty)
            .collect();
        for sibling in siblings {
            self.save_row(&sibling)?;
        }
        Ok(())
    }

    /// A write into part `child` (SetValue, New) while its host stands on a typed row that is not stored yet: the host row is
    /// saved first, and the parts link to it (pages/parts/PartLineBeforeHostKey.al:406
    /// `HP.OnInsertRecord:D2 | H.OnInsert:D2 | L.OnValidate(Document No.):D2 | ...` for New(); handlers/
    /// corpus:"ONPL Tests"/OpenNew_NumberTyped_PartWriteCarriesTheNumber for a write).
    pub(super) fn save_unsaved_host_first(&mut self, child: &St) -> Result<(), Signal> {
        let Some(host) = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        // The row the SetValue after New() inserted (`new_row_focus.rs`) is main's unsaved row with a field typed before
        // its key: a write keeps main's answer for it, the refusal below.
        let (unsaved, typed_new_row) = {
            let h = host.borrow();
            let draft = h.draft && !h.draft_stored && h.dirty;
            let typed_new_row = h.typed_new_row != TypedRow::None && !h.typed_row_inserted_on_main;
            (
                h.open && h.host.is_none() && (draft || typed_new_row) && h.cursor != Cursor::None,
                typed_new_row,
            )
        };
        if !unsaved || !self.has_source(&host) {
            return Ok(());
        }
        // A new host whose fields were typed before its key: what BC stores then is not known (pages/
        // corpus:"LT New Line Stamps Filters"/PartB_OpenNewHeader_TypeThenNo stores the line with a
        // blank link though the key was typed; the rule is not found).
        if typed_new_row || host.borrow().typed_before_key {
            return unsupported(
                "a part written into while its new host row had a field typed before its key (what is stored is not pinned)",
            );
        }
        self.save_row(&host)
    }

    /// Last() or New() on the only part of a new Document host that nothing was typed into yet, the part showing no row: the
    /// client inserts the host's blank row first, and the part, linked afresh, lands on its blank line three times as at open
    /// (corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostOpenNew_LastOnly `heads-before-close = [] [H1]
    /// [H2] [H3]`, `log-last` = five `S.NEW(x=0 x.ln=0) S.AGCR(0 r=0 x=0)`; corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostOpenNew_NewOnly `log-new` = four
    /// of them; corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostOpenNew_LastThenNew `log-new` = one after the Last; corpus:"LT QJ Part Propagation Tests"/QN_EmptyPart_HostOpenNew; corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostOpenNew_CloseOnly
    /// _CloseOnly and corpus:"LT QJ Part Propagation Tests"/QT_EmptyPart_HostOpenNew_ReadHostOnly _ReadHostOnly store nothing). The pinned host declares no trigger and its table has no insert code:
    /// a host or table that could observe the insert or a read after it, and a host with more than one part, are refused.
    /// Answers whether the host row was inserted.
    pub(super) fn insert_untouched_new_host(&mut self, child: &St) -> Result<bool, Signal> {
        let Some(host) = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let untouched = {
            let h = host.borrow();
            h.open && h.host.is_none() && h.draft && !h.draft_stored && !h.dirty && h.cursor != Cursor::None
        };
        let part_empty = {
            let c = child.borrow();
            c.open && c.cursor == Cursor::NewLine && c.draft && !c.dirty && c.window.is_empty()
        };
        if !untouched || !part_empty || !self.has_source(&host) || self.is_list(&host) {
            return Ok(false);
        }
        let o = host.borrow().object as usize;
        if self.engine.object_facts[o].page_type != Some(al_ir::PageType::Document) {
            return unsupported(
                "Last() or New() on an empty part of a new host other than a Document page that nothing was typed into (whether the host row is inserted is not pinned)",
            );
        }
        let rec = self.page_rec(&host);
        let table = self.table(&rec)?;
        let host_observes = !page_of(&self.engine(), &host).triggers.is_empty()
            || host.borrow().parts.len() != 1
            || self.table_trigger(&table, "OnInsert").is_some()
            || ["OnBeforeInsert", "OnInsert", "OnAfterInsert"]
                .iter()
                .any(|n| !self.ext_triggers(&table, n).is_empty())
            || self.listened(&table, "onbeforeinsertevent", None)?
            || self.listened(&table, "onafterinsertevent", None)?;
        if host_observes {
            return unsupported(
                "Last() or New() on an empty part of a new Document host that nothing was typed into, whose host has page triggers, insert code or more than one part (only the plain insert is pinned)",
            );
        }
        host.borrow_mut().dirty = true;
        // The insert links the part to the stored row afresh (`insert_draft` syncs the parts).
        self.insert_draft(&host)?;
        Ok(true)
    }

    /// A write to a field outside the key on the blank line a part's Last() ran on a view without rows: a part without
    /// DelayedInsert and AutoSplitKey inserts the line as it is first, the write then changes the stored row, which is saved at
    /// Close (corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_ThenType `log-type = V.INSR(H1 0
    /// a=0 below=Yes) T.INS(H1 0 a=0)`, `lines-after-type = [H1:0:a=0]`, `log-close = V.MODR(H1 0 a=7)`). With DelayedInsert or
    /// AutoSplitKey the line is inserted at Close (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_ThenType QT_ValPartSplit_, corpus:"LT QJ Part Propagation Tests"/QT_ValPartDelayed_Empty_Last_ThenType QT_ValPartDelayed_). After New() a plain part
    /// does not insert at once (corpus:"LT QJ Part Propagation Tests"/QN_PartPlain_NewTyped_ThenNew), so only this blank line is served.
    pub(super) fn insert_blank_after_empty_last(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let on_it = {
            let s = st.borrow();
            s.blank_after_empty_last && s.cursor == Cursor::NewLine && s.draft && !s.dirty
        };
        st.borrow_mut().blank_after_empty_last = false;
        if !on_it {
            return Ok(());
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let on = |name: &str| {
            engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case("true"))
        };
        if on("DelayedInsert") || on("AutoSplitKey") {
            return Ok(());
        }
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if self.table(&rec)?.keys[0].contains(&pos) {
            return unsupported(
                "a key field typed on the blank line a part's Last() ran on a view without rows, without DelayedInsert and AutoSplitKey (not pinned)",
            );
        }
        self.insert_draft(st)
    }

    /// A field typed on the current row of part `child`: the parts that take their link from it (`Provider`) and link on that
    /// field, or on a field the typing changed through an OnValidate of the table field or of the page control (`before`
    /// holds the row as it was before the SetValue), read their rows again with the new value, before the row is stored
    /// (al-runner issue 6377; corpus writer Y5, branch al-runtime-rs-staging-y5, corpus:"LT Y5 PL Tests"/Y5_ProviderLink_PlainFieldTypedOnTheCurrentRow
    /// (plain field), corpus:"LT Y5 PL Tests"/Y5_ProviderLink_FieldWhoseOnValidateCallsCurrPageUpdate (OnValidate calls CurrPage.Update), corpus:"LT Y5 PL Tests"/Y5_ProviderLink_ReadWithoutFirstAfterTheEdit, corpus:"LT Y5 PL Tests"/Y5_ProviderLink_PlainFieldTypedBlank, corpus:"LT Y5 PL Tests"/Y5_ProviderLink_EditThenMoveAndBack; codeunit 90980; and branch
    /// al-runtime-rs-staging-y5b, corpus:"LT Y5 IL Tests", codeunit 90988: Quantity whose table OnValidate sets
    /// the linked Qty. (Base), a page control whose OnValidate sets it, and a value with no matching row). A part linked on
    /// fields that did not change keeps its rows.
    fn resync_dependents_linked_by(
        &mut self,
        child: &St,
        control: usize,
        before: Option<&[Value]>,
    ) -> Result<(), Signal> {
        let Some((host, idx)) = child.borrow().host.clone() else {
            return Ok(());
        };
        let Some(host) = host.upgrade() else { return Ok(()) };
        if !child.borrow().open || !host.borrow().open {
            return Ok(());
        }
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, child).controls[control].binding else {
            return Ok(());
        };
        let page = page_of(&engine, &host);
        let now = self.page_rec(child).borrow().fields.clone();
        let changed = |hf: usize| {
            hf == pos
                || before.is_some_and(|b| {
                    b.get(hf).is_some_and(|was| {
                        now.get(hf)
                            .is_some_and(|v| !Self::same_values(std::slice::from_ref(was), std::slice::from_ref(v)))
                    })
                })
        };
        let parts = Self::open_parts_with_hidden(&host);
        for (i, sibling) in &parts {
            let follows = page.controls[*i].part_link.as_ref().is_some_and(|l| {
                l.provider == Some(idx) && l.entries.iter().any(|e| e.host_field().is_some_and(changed))
            });
            if follows {
                self.sync_part(&host, *i, sibling)?;
            }
        }
        Ok(())
    }

    /// `control_eliminated` for a part, except that a part a literal `Visible = false` hides stays in the tree while another part
    /// that is itself in the tree names it as its Provider: it opens, runs its triggers and shows its rows
    /// (corpus:"LT PV Provider Matrix"/Provider_LiteralOnlyProviderHidden_OpenView `lines-open()`, `vis(lines=No`;
    /// when the linked part is hidden too, corpus:"LT PV Provider Matrix"/Provider_LiteralBothHidden_OpenView, neither is in the tree).
    pub(super) fn part_eliminated(&self, st: &St, idx: usize) -> bool {
        if !self.control_eliminated(st, idx) {
            return false;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut seen = vec![idx];
        let mut at = vec![idx];
        while let Some(p) = at.pop() {
            for (j, c) in page.controls.iter().enumerate() {
                if c.part_link.as_ref().is_some_and(|l| l.provider == Some(p)) && !seen.contains(&j) {
                    if !self.control_eliminated(st, j) {
                        return false;
                    }
                    seen.push(j);
                    at.push(j);
                }
            }
        }
        true
    }

    /// The shown parts of `host` and the open ones a Visible expression hid, in control order: a part hidden by an
    /// expression stays in the TestPage tree and follows its Provider like a shown one
    /// (corpus:"LT PV Provider Matrix" Provider_BothHidden_OpenViewAndGoToKey).
    pub(in crate::pages) fn open_parts_with_hidden(host: &St) -> Vec<(usize, St)> {
        let h = host.borrow();
        let mut parts = h.parts.clone();
        parts.extend(h.hidden_parts.iter().filter(|(_, c)| c.borrow().open).cloned());
        parts.sort_by_key(|(i, _)| *i);
        parts
    }

    /// After part `child` moved, the parts that take their link from it follow.
    pub(super) fn sync_dependents(&mut self, child: &St) -> Result<(), Signal> {
        let Some((host, idx)) = child.borrow().host.clone() else {
            return Ok(());
        };
        let Some(host) = host.upgrade() else { return Ok(()) };
        let engine = self.engine();
        let page = page_of(&engine, &host);
        let parts = Self::open_parts_with_hidden(&host);
        for (i, sibling) in &parts {
            let provider = page.controls[*i].part_link.as_ref().and_then(|l| l.provider);
            if provider == Some(idx) {
                // A Provider part that stays on the row it stands on (First on its first row) leaves the part linked to it
                // alone (corpus:"LT PV Provider Matrix"/Provider_BothHidden_OpenViewAndGoToKey `lines-row(10) |
                // detail-row(ten) | lines-row(20)`: no second read of detail for row 10).
                self.part_sync_keeps_same_link = Some(true);
                let r = self.sync_part(&host, *i, sibling);
                self.part_sync_keeps_same_link = None;
                r?;
            }
        }
        Ok(())
    }

    /// The page part `control` of `host` reads its link from: the Provider part, else the host.
    pub(in crate::pages) fn link_page(&self, host: &St, control: usize) -> Option<St> {
        let engine = self.engine();
        let page = page_of(&engine, host);
        match page.controls[control].part_link.as_ref().and_then(|l| l.provider) {
            // A Provider part that a Visible expression hid stays in the tree and keeps its rows, so the linked part reads it
            // like a visible one (corpus:"LT PV Provider Matrix" Provider_OnlyProviderHidden_OpenViewAndGoToKey).
            Some(pi) => {
                let h = host.borrow();
                h.parts
                    .iter()
                    .chain(h.hidden_parts.iter().filter(|(i, c)| c.borrow().open && *i == pi))
                    .find(|(i, _)| *i == pi)
                    .map(|(_, c)| c.clone())
            }
            None => Some(host.clone()),
        }
    }

    /// Points part `child` (control `control` of `host`) at the host's current row and loads its
    /// first row.
    pub(in crate::pages) fn sync_part(&mut self, host: &St, control: usize, child: &St) -> Result<(), Signal> {
        // Any read ends what the part's OnOpenPage left on Rec (`host_moved_part_rec.rs`), also one that returns before it reads.
        let open_row = child.borrow_mut().part_open_row.take();
        // Any sync ends the part's first fill, also one that returns before it fills; the fill below reads it.
        let first_fill = std::mem::take(&mut child.borrow_mut().part_first_fill);
        if !child.borrow().open {
            return Ok(());
        }
        // A measured unlinked part on a host with no row reads nothing at the host's filter (`unlinked_part.rs`).
        if self.unlinked_part_keeps_at_host_filter(host, child)? {
            return Ok(());
        }
        if child.borrow().link_validate_failed {
            return unsupported(
                "a part read again after its link value failed its validation as the host opened (not pinned)",
            );
        }
        // What was typed into the row the part stands on is saved before it moves on.
        self.save_row(child)?;
        // The filter `SetSelectionFilter(Rec)` left on the part's own record is gone once the part refreshes with its host
        // (corpus:"LT HPSF Tests"/SelectionFilter_VisiblePart_FilterAndCount `rec-before=/3` after Next).
        if std::mem::take(&mut child.borrow_mut().selection_on_rec) {
            self.page_rec(child)
                .borrow_mut()
                .filters
                .retain(|f| f.group == LINK_GROUP);
        }
        let engine = self.engine();
        let page = page_of(&engine, host);
        if let (Some(link), true) = (page.controls[control].part_link.as_ref(), self.has_source(child)) {
            let (fresh, fields) = self.link_filters(host, control, child, link)?;
            let rec = self.page_rec(child);
            let keeps_link = self.part_sync_keeps_same_link.take();
            if keeps_link.is_some() && !child.borrow().dirty {
                let same = {
                    let r = rec.borrow();
                    let old: Vec<&FieldFilter> = r
                        .filters
                        .iter()
                        .filter(|f| f.group == LINK_GROUP && fields.contains(&f.field))
                        .collect();
                    old.len() == fresh.len()
                        && old.iter().zip(&fresh).all(|(a, b)| {
                            a.field == b.field
                                && match (&a.expr, &b.expr) {
                                    (FilterExpr::Range(Some(x1), Some(y1)), FilterExpr::Range(Some(x2), Some(y2))) => {
                                        Self::same_values(std::slice::from_ref(x1), std::slice::from_ref(x2))
                                            && Self::same_values(std::slice::from_ref(y1), std::slice::from_ref(y2))
                                    }
                                    // Both name no row: the Provider still passes none.
                                    (FilterExpr::Or(x), FilterExpr::Or(y)) => x.is_empty() && y.is_empty(),
                                    _ => false,
                                }
                        })
                };
                if same && (child.borrow().cursor == Cursor::Row || keeps_link == Some(true)) {
                    return Ok(());
                }
            }
            let mut r = rec.borrow_mut();
            r.filters
                .retain(|f| !(f.group == LINK_GROUP && fields.contains(&f.field)));
            r.filters.extend(fresh);
        }
        // A part linked by field(filter(...)) that stands on a row is read again from that row, `=><` as a page opened
        // on a record (corpus:"LT Y37 LF Tests"/LT_C311_Link_HostFlowFilter `LP.c A2` after the host's filter left B2
        // out, corpus:"LT Y37 LF Tests"/LT_C311_Link_ValueChangedOnPage `LP.c B2` after CurrPage.Update). The part
        // still holds the rows of the host's row before, which the cell's facts read (`moved_rec_linked_return`).
        let linked_return = self.moved_rec_linked_return(host, control, child)?;
        let inserted_before = std::mem::take(&mut child.borrow_mut().inserted_before_host_action);
        let from_row = {
            let c = child.borrow();
            c.cursor == Cursor::Row && !c.draft
        } && (inserted_before
            || page.controls[control]
                .part_link
                .as_ref()
                .is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::FieldFilter(..)))));
        {
            let mut s = child.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.dirty = false;
            s.window.clear();
            // The blank line the part stood on goes with its rows: a row the refill lands on is no placeholder line.
            // (testpage/parts/corpus:"LT PV Provider Matrix"/Provider_BothHidden_OpenEditNextPreviousGoToRecord#'previous' `previous`).
            s.placeholder_line = false;
            s.empty_part_xrec = None;
            s.blank_after_empty_last = false;
            s.focus = None;
            s.focus_in_row = false;
            s.refused = false;
            s.pending = None;
        }
        self.part_rec_back_to_open_row(host, control, child, open_row)?;
        let mode = child.borrow().mode;
        // The refill runs the CaptionClass expressions with its first row only (corpus:"LT QD CaptionClass Areas"/QO_Doc_OpenEdit_HostSteps, corpus:"LT QD CaptionClass Areas"/QO_Doc_OpenNew
        // QO_Doc_OpenEdit_HostSteps `host_next = rest=70@3;71@3;`, `host_next_exprA = Line 3`).
        {
            let mut c = child.borrow_mut();
            c.field_captions_settled = false;
            c.field_captions_fill_first = true;
            c.part_first_fill = first_fill;
        }
        let loaded = match linked_return {
            Some(rows) => self.load_moved_rec_linked_return(child, rows),
            None => self.load_first_row(child, mode, from_row),
        };
        let no_row =
            self.part_is_provider(host, control) && self.provider_passes(host, control, child) != ProviderPass::Row;
        {
            let mut c = child.borrow_mut();
            c.provider_loaded_no_row = no_row;
            c.part_first_fill = None;
            c.field_captions_settled = true;
            c.field_captions_fill_first = false;
        }
        if no_row && loaded.is_ok() {
            self.refuse_typed_card_left_without_provider_row(host, control, child)?;
        }
        loaded
    }

    /// The link filters (filter group 4) part `child` (control `control` of `host`) takes from the host's current row, and the
    /// part fields they set: one per SubPageLink entry, read through a Provider where the link names one.
    pub(in crate::pages) fn link_filters(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        link: &ir::PartLink,
    ) -> Result<(Vec<FieldFilter>, Vec<usize>), Signal> {
        let engine = self.engine();
        let link_page = self.link_page(host, control);
        // Why the link has no page to read, for the refusals below: a Provider part that is not among the host's open
        // parts (hidden by its Visible expression, removed, or closed) is not a page without a source table (al-runner
        // issue 7362). How BC links a part to a hidden provider is not pinned.
        let no_source = if link.provider.is_some() && link_page.is_none() {
            "a SubPageLink through a Provider part that is not open on the page (hidden, removed or closed; not pinned)"
        } else {
            "a SubPageLink to a page without a source table"
        };
        let source = link_page.and_then(|p| {
            self.has_source(&p).then(|| {
                let t = self.page_rec(&p).borrow().table as usize;
                (p, t)
            })
        });
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let mut fresh: Vec<FieldFilter> = Vec::new();
        let mut fields = Vec::new();
        let mut empty = Vec::new();
        // Pinned by corpus:"LT UJ SubPageLink Tests" (was assumption `subpagelink-const-qualified-enum-value`).
        for (at, entry) in link.entries.iter().enumerate() {
            match entry {
                ir::LinkEntry::Field(pf, hf) => {
                    fields.push(*pf);
                    let ty = table.fields[*pf].ty.clone();
                    let Some((src_page, src_table)) = source.as_ref() else {
                        return unsupported(no_source);
                    };
                    // The row the link reads, else the type's blank value: a page that shows
                    // no row links to nothing (corpus:"PVD Provider Move Tests":
                    // ProviderLinkedPart_HostMovesToAnEmptyProvider_ReadsBlank).
                    // A host row that is not stored yet links to nothing either, also after its key was typed: the
                    // part's blank line takes the blank value and validates it (pages/parts/
                    // PartLineBeforeHostKey.al:398, :400 `H.OnValidate(No.):D2 | L.OnValidate(Document No.): | ...`).
                    let unsaved_host = {
                        let p = src_page.borrow();
                        p.host.is_none() && p.draft && !p.draft_stored
                    };
                    self.refuse_read_only_card_provider_without_row(host, control, link, src_page)?;
                    // A Provider that shows no row: the linked part shows no row, also where a stored row holds the blank link value
                    // (corpus:"LT PX Provider Outside FB"/ExtContent_OpenEditGoToKey#'h2' `h2`, `next-host`: `detail=` with a `Line Ref` 0 row stored at
                    // corpus:"LT PX Provider Outside FB"/Seed). The entry passes no row once the link is built.
                    let no_provider_row = link
                        .provider
                        .is_some_and(|provider| self.provider_passes(host, provider, src_page) == ProviderPass::NoRow);
                    if no_provider_row {
                        empty.push(fresh.len());
                    }
                    let value = if src_page.borrow().cursor == Cursor::None || unsaved_host || no_provider_row {
                        let host_ty = engine.program.objects[*src_table]
                            .table
                            .as_ref()
                            .map(|t| t.fields[*hf].ty.clone())
                            .ok_or_else(|| Signal::Unsupported("a link to a table without a schema".into()))?;
                        Value::default_for(&host_ty)
                    } else {
                        self.page_rec(src_page).borrow().fields[*hf].clone()
                    };
                    let value = ops::convert(value, &ty)?;
                    fresh.push(FieldFilter {
                        equal_ends: None,
                        lang: al_builtins::filter::filter_language(),
                        field: *pf,
                        expr: FilterExpr::Range(Some(value.clone()), Some(value)),
                        group: LINK_GROUP,
                    });
                }
                ir::LinkEntry::FieldFilter(pf, hf) => {
                    fields.push(*pf);
                    let Some((src_page, _)) = source.as_ref() else {
                        return unsupported(no_source);
                    };
                    let unsaved_host = {
                        let p = src_page.borrow();
                        p.host.is_none() && p.draft && !p.draft_stored
                    };
                    if src_page.borrow().cursor == Cursor::None || unsaved_host {
                        return unsupported(
                            "a SubPageLink field(filter(...)) from a host that shows no stored row (not pinned)",
                        );
                    }
                    let ty = table.fields[*pf].ty.clone();
                    let src_rec = self.page_rec(src_page);
                    if let Some(expr) = self.link_filter_of_host_field(&src_rec, *hf, &ty)? {
                        fresh.push(FieldFilter {
                            equal_ends: None,
                            lang: al_builtins::filter::filter_language(),
                            field: *pf,
                            expr,
                            group: LINK_GROUP,
                        });
                    }
                }
                ir::LinkEntry::Filter(pf, text) => {
                    // Not blank (assumption link-filter-not-blank, corpus PR 1548).
                    if link.not_blank.contains(&at) {
                        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LinkFilterNotBlank);
                    }
                    // An empty term selects the rows whose field is blank (corpus:"LT AO TestPage Probes"/RunLinked, corpus:"LT AO TestPage Probes"/RunPageLink_ConstBlank, corpus:"LT AO TestPage Probes"/RunPageLink_FilterBlank, corpus:"LT AO TestPage Probes"/FindList_OpenNew_EmptyTable RunPageLink, corpus:"LT AO TestPage Probes"/SF_SubPageLink_ConstBlank, corpus:"LT AO TestPage Probes"/SF_SubPageLink_FilterBlank, corpus:"LT AO TestPage Probes"/SF_SubPageLink_ConstBlank_OpenEdit
                    // SubPageLink).
                    fields.push(*pf);
                    let ty = table.fields[*pf].ty.clone();
                    let expr = match blank_record_id_link(text, &ty) {
                        Some(expr) => expr,
                        None => self
                            .parse_filter_text(text, &ty)
                            .map_err(|e| Signal::unsupported(format!("SubPageLink filter: {e}")))?,
                    };
                    fresh.push(FieldFilter {
                        equal_ends: None,
                        lang: al_builtins::filter::filter_language(),
                        field: *pf,
                        expr,
                        group: LINK_GROUP,
                    });
                }
            }
        }
        if !empty.is_empty() {
            self.note_editable_factbox_provider_without_row(host, control, link);
            // The blank value and "no row" differ only while a row is stored under the blank value.
            if !self.pinned_empty_provider(host, control, link) && self.stored_rows_passing(&rec, fresh.clone())? != 0 {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
            }
            for at in empty {
                fresh[at].expr = FilterExpr::Or(Vec::new());
            }
        }
        Ok((fresh, fields))
    }

    /// A field the host just changed is read by the link of some parts: they follow the new value
    /// (corpus:"ONPL Tests"/OpenNew_NumberTyped_PartWriteCarriesTheNumber).
    pub(super) fn resync_parts_linked_by(
        &mut self,
        st: &St,
        control: usize,
        before: Option<&[Value]>,
    ) -> Result<(), Signal> {
        self.resync_dependents_linked_by(st, control, before)?;
        self.read_chain_parts_skipped_at_refill(st)?;
        // A part a Visible expression hid at open is a part of the host here (corpus:"LT PV Provider Matrix"/Provider_BothVisible_OpenNewSetKeyClose
        // Provider_BothVisible_OpenNewSetKeyClose: the key typed on a stored blank-key host is dropped, whatever the expressions say).
        let no_parts = st.borrow().parts.is_empty() && !st.borrow().hidden_parts.iter().any(|(_, c)| c.borrow().open);
        if no_parts && st.borrow().open {
            let engine = self.engine();
            if let ir::Binding::Field(pos) = page_of(&engine, st).controls[control].binding {
                self.drop_key_typed_on_stored_blank_row(st, pos)?;
            }
        }
        if no_parts || !st.borrow().open {
            return Ok(());
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ir::Binding::Field(pos) = page.controls[control].binding else {
            return Ok(());
        };
        if self.stored_blank_key_retyped(st, pos)? {
            return Ok(());
        }
        // A key field typed on a host row that is stored (a new row the host inserted when a field outside the key was
        // typed first): BC keeps the parts' blank lines on the old link value (pages/triggers/
        // corpus:"LT New Line Stamps Filters"/PartB_OpenNewHeader_TypeThenNo, the line is stored with a blank "Document No."): the card
        // drops the key (`revert_key_typed_on_stored_row`).
        let key_of_stored_row = {
            let s = st.borrow();
            !s.draft && s.cursor == Cursor::Row
        } && self.has_source(st)
            && self.table(&self.page_rec(st))?.keys[0].contains(&pos)
            && st.borrow().typed_before_key;
        // A new Card row whose key is typed while two or more parts link on it: BC stores the row at once
        // (pages/parts/PagePartLinkUnsavedHost.al:178, :201, :218 `a_hosts = 1`), and then shows a blank key
        // and parts without rows (:181-183); what the page does after that is not understood (the shape conflicts with
        // pages/parts/PartLineBeforeHostKey.al:401, a Document page that stores nothing). The row is
        // stored, and every later call on the page or its parts but Close is refused.
        // A part a Visible expression hid reads again like a shown one (testpage/parts/HiddenPartOutsideChain.al:320
        // Chain_FbHidden_OpenNewTypeKey `keyed` `[fb-row()]`, as its shown twin :334; :348 and :362 on a Card without a Provider).
        let parts = Self::open_parts_with_hidden(st);
        let linked_on_key = parts_linked_on(page, &parts, pos);
        let new_card = {
            let s = st.borrow();
            s.host.is_none() && s.draft && !s.draft_stored && s.cursor != Cursor::None
        } && matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::Card)
        ) && self.has_source(st)
            && self.table(&self.page_rec(st))?.keys[0].contains(&pos);
        // Only the shape of that file: one of the parts links a field whose TableRelation names another table than the
        // host's (its "Group Code"). A Card whose two parts both relate to the host (pages/triggers/
        // corpus:"LT New Line Stamps Filters"/PartB_OpenNewHeader_NoThenType) carries on as before.
        // A Card with a SourceTableView: typing the key stores a header with a blank key, and the card and its parts' lines keep
        // the blank key (NewLineStampsFilters.al:534-597 QO_HostB_OpenNew_DelayedPart_NoThenType, QO_HostB_OpenNew_PartB_NoThenType:
        // `after_no.headers = 1 [|A]`, `typed = |A|A`, corpus bump 45). The rule is not understood: refused.
        if new_card && linked_on_key >= 1 && self.engine.object_facts[st.borrow().object as usize].has_source_table_view
        {
            return unsupported(
                "a key field typed on a new Card row of a page with a SourceTableView, with parts linked on it (BC stores a row with a blank key; not modelled)",
            );
        }
        let foreign_relation = new_card && linked_on_key >= 2 && self.part_link_relates_elsewhere(st, pos)?;
        if foreign_relation {
            st.borrow_mut().dirty = true;
            self.save_row(st)?;
            st.borrow_mut().unpinned_state = Some(
                "a new Card row whose key was typed while two parts link on it (what the page shows afterwards is not pinned)"
                    .into(),
            );
            return Ok(());
        }
        for (i, child) in &parts {
            if key_of_stored_row
                && page.controls[*i]
                    .part_link
                    .as_ref()
                    .is_some_and(|l| l.entries.iter().any(|e| e.host_field() == Some(pos)))
            {
                return self.revert_key_typed_on_stored_row(st, pos);
            }
            let reads = page.controls[*i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_none() && l.entries.iter().any(|e| e.host_field() == Some(pos)));
            if reads {
                child.borrow_mut().field_captions_link_refill = true;
                let r = self.sync_part(st, *i, child);
                child.borrow_mut().field_captions_link_refill = false;
                r?;
            }
        }
        Ok(())
    }

    /// `First()` on a part that shows no row but holds a line typed into its blank line, whose host row a part access stored with
    /// its blank key: it answers No, and the line stays unsaved until something else leaves it (pages/new-host-key-entry/
    /// corpus:"LT Y80 NH Tests" Y80_NH_Card_NameNoThenLine `shown after line` = `|N1| part `, `close log` = `LI:/10000|d1`; _NameThenLineOnly,
    /// _LineOnlyThenNo).
    fn typed_line_of_blank_key_host(&self, st: &St) -> bool {
        let (shape, host) = {
            let s = st.borrow();
            (
                s.cursor == Cursor::NewLine && s.draft && s.dirty && s.window.is_empty(),
                s.host.as_ref().and_then(|(h, _)| h.upgrade()),
            )
        };
        shape && host.is_some_and(|h| h.borrow().host_stored_by_part_access)
    }

    /// A key typed on a host row that a part access stored with its blank key: the key's OnValidate has run (it logged the
    /// value), and then the page shows the old key again and stores nothing; an edit still waiting is dropped from the save
    /// though the page keeps showing it, and the parts do not follow (corpus:"LT Y80 NH Tests" Y80_NH_Card_NameThenNo
    /// `no log` = `HV:A1`, `shown after no` = `|N1|`, `close db` = `[||]`; _NoThenName, _LineOnlyThenNo). Answers whether it applied.
    fn stored_blank_key_retyped(&mut self, st: &St, pos: usize) -> Result<bool, Signal> {
        let (by_part, by_first_edit) = {
            let s = st.borrow();
            let stored = s.host.is_none() && !s.draft && s.cursor == Cursor::Row;
            (
                s.host_stored_by_part_access && stored,
                s.typed_before_key && stored && s.parts.len() == 1,
            )
        };
        if !(by_part || by_first_edit) || !self.has_source(st) {
            return Ok(false);
        }
        let in_key = self.table(&self.page_rec(st))?.keys[0].contains(&pos);
        // The row was stored with its blank key by a field outside the key typed first, nothing read the part before: the key typed
        // next behaves as after a part access. Only the Document page with one part and no SourceTableView is pinned
        // (corpus:"LT DL Tests"/PYB_OpenNew_NameTypedFirst_ThenKey_ThenLine:
        // `type_key_log` = `[H.OnValidate(No.):D7]`, `after_key_card_no` = `[]`, `after_key_header_rows` = `[|]`).
        if !by_part {
            let o = st.borrow().object as usize;
            let facts = &self.engine.object_facts[o];
            if !in_key || facts.page_type != Some(al_ir::PageType::Document) || facts.has_source_table_view {
                return Ok(false);
            }
        }
        if !in_key {
            // A field outside the key typed on that row: the parts read their rows again, three times as at the insert
            // (Y80_NH_Card_NameThenNo `name log` = `LN:;LN:;LN:`). A second edit is not pinned.
            if std::mem::replace(&mut st.borrow_mut().blank_key_edit_reread, true) {
                return unsupported(
                    "a second field typed on a new host row that a part access stored with a blank key (what the parts read is not pinned)",
                );
            }
            let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
            for c in &parts {
                c.borrow_mut().field_captions_link_refill = true;
            }
            let r = self.sync_parts(st);
            for c in &parts {
                c.borrow_mut().field_captions_link_refill = false;
            }
            r?;
            return Ok(true);
        }
        let old = self.page_xrec_fields(st);
        if let Some(v) = old.get(pos) {
            self.page_rec(st).borrow_mut().fields[pos] = v.clone();
        }
        st.borrow_mut().dirty = false;
        Ok(true)
    }

    /// A part list that shows rows of the host's own table, edited through SetValue on the host's current row: the host card reads that
    /// row's new values and runs its OnAfterGetCurrRecord once more, so its fields show the edit, whatever `UpdatePropagation` says
    /// (corpus:"LT AA Part List Tests"/AA_UpdatePropagation_Both line 191, _SubPart line 218, _Default line 245). The part
    /// saves its row later, when its cursor leaves it (testpage/parts/TestPartCloseLinkEditableContracts.al:Parts_EnabledReadsTheControl_
    /// EditableFalseDoesNotBlockWrites). Pinned for a host card over the same table, without OnFindRecord; any other pairing keeps the
    /// earlier behavior.
    pub(super) fn refresh_host_after_part_edit(&mut self, st: &St) -> Result<(), Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        // A part whose ModifyAllowed is false keeps its edit to itself: the host still shows the stored row
        // (corpus:"LT Y80 Modify Denied Tests" Y80_MD_Doc_PartSet_PartNext `shown after partset` = `10/r10 part 10/p`;
        // needs corpus bump).
        if flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")? {
            return Ok(());
        }
        if host.borrow().open
            && self.is_list(&host)
            && self.is_list(st)
            && self.has_source(&host)
            && self.has_source(st)
        {
            let (a, b) = (self.page_rec(&host), self.page_rec(st));
            if self.table(&a)?.object == self.table(&b)?.object {
                return unsupported("a part edit on a list host over the same table (not pinned)");
            }
        }
        if !host.borrow().open
            || self.is_list(&host)
            || !self.is_list(st)
            || !self.has_source(&host)
            || !self.has_source(st)
            || host.borrow().cursor != Cursor::Row
            || host.borrow().draft
            || self.declares(&host, "onfindrecord")
            || self.declares(&host, "onnextrecord")
        {
            return Ok(());
        }
        let (a, b) = (self.page_rec(&host), self.page_rec(st));
        let table = self.table(&a)?;
        if table.object != self.table(&b)?.object {
            return Ok(());
        }
        // Pinned for a host no page extension extends; on one that is extended the host did not show the part's edit on real BC
        // (corpus:"LT U Page Props Tests" Part_UpdatePropagation_BothAndSubPart `host_after_part_both_edit = first`), so
        // that case is refused until a probe tells the two apart.
        let host_object = host.borrow().object as usize;
        if self.engine.program.objects[host_object]
            .page
            .as_ref()
            .is_some_and(|p| !p.extensions.is_empty())
        {
            return unsupported(
                "a part edit on a host card over the same table that a page extension extends (the host's view of the edit is not pinned)",
            );
        }
        if !Self::same_key(
            &table.primary_key(&a.borrow().fields),
            &table.primary_key(&b.borrow().fields),
        ) {
            return Ok(());
        }
        if !Rc::ptr_eq(&a, &b) {
            a.borrow_mut().take_buffer(&b.borrow());
        }
        let r = (|| {
            self.populate_current(&host)?;
            self.page_trigger(&host, "onaftergetcurrrecord", vec![])?;
            self.page_event(&host, "onaftergetcurrrecordevent", None, None)
        })();
        self.torn_down_on_error(&host, r).map(|_| ())
    }

    /// A part ran `CurrPage.Update` in a trigger of a SetValue, and its code changed the host's stored row (another table): the host
    /// reads its row again in every UpdatePropagation mode, no 'changed by another user' follows, and the host's later save keeps the
    /// change. Over a stored part row the part's typed edit is dropped (Update(false) reads the line again; the part's
    /// OnAfterGetCurrRecord sees the typed row as xRec). With Both the host's triggers run first and then its parts read their rows;
    /// with SubPart or none the part reads its rows first, then the host's triggers run. Pinned by
    /// pages/parts/QjPartPropagation.al:508 (QJ_Both_), :545 (QJ_SubPart_) and :582 (QJ_Default_PartModifiesHost_
    /// ThenHostSave `log-part-edit`). A new part row with Both is pinned below; with SubPart or none it is refused (QjPartPropagation.al:
    /// 1034 and :1071 pin it, but their first observation, Last and New on the part, is not built yet).
    /// Returns whether the part's own refresh was done here.
    pub(super) fn host_after_part_update(&mut self, st: &St) -> Result<bool, Signal> {
        let Some((host, c)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        let both = {
            let engine = self.engine();
            matches!(page_of(&engine, &host).controls[c].prop("updatepropagation"), Some(ir::PropVal::Lit(v)) if v.eq_ignore_ascii_case("both"))
        };
        if !host.borrow().open
            || !self.has_source(&host)
            || !self.has_source(st)
            || host.borrow().cursor != Cursor::Row
            || host.borrow().draft
        {
            return Ok(false);
        }
        let hrec = self.page_rec(&host);
        if hrec.borrow().temporary {
            return Ok(false);
        }
        // A part over the host's own table: `refresh_host_after_part_edit` re-reads the host once, and only once
        // (corpus:"LT AA Part List Tests"/AA_UpdatePropagation_Both line 191: loads-after-part-edit = 2).
        if self.table(&hrec)?.object == self.table(&self.page_rec(st))?.object {
            return Ok(false);
        }
        let Some(stored) = self.stored_row(&hrec)? else {
            return Ok(false);
        };
        let read = self.page_xrec_fields(&host);
        if Self::same_values(&stored, &read) {
            return self.part_update_host_unchanged(st, &host, c, both);
        }
        if host.borrow().dirty {
            return unsupported(
                "a part's CurrPage.Update after its code changed the host's stored row while the host holds an unsaved edit (not pinned)",
            );
        }
        let prec = self.page_rec(st);
        let part_stored = !st.borrow().draft && st.borrow().cursor == Cursor::Row && self.stored_row(&prec)?.is_some();
        if !part_stored && !both {
            return self.new_part_row_update_without_both(st, &host, false, true);
        }
        // A new part row with Both: the part keeps its typed row (no read of the part, the row is inserted at Close) and the host
        // reads its row again, its triggers seeing the row read before as xRec (pages/parts/QjPartPropagation.al:997
        // QL_Both_NewPartRow_PartModifiesHost `log-part-edit` = `L.Qty.V(5 x=0) L.Qty.V.end H.AGR(t=6 ... x.t=1) H.AGCR(t=6 ... x.t=1)`,
        // `part-qty-after-part` 5.00, `lines-after-close` with 20000:q=5).
        if !part_stored {
            return self.new_part_row_update_both(st, &host);
        }
        let kept = self.tree_part_keeps_typed_row(st, both)?;
        {
            let mut p = st.borrow_mut();
            p.refresh.cancel();
            p.dirty = false;
        }
        let later = if both { self.both_later_row(st)? } else { None };
        self.set_xrec(st);
        if !both {
            self.sync_part(&host, c, st)?;
        }
        // The host's triggers still see the row it read before as xRec (`H.AGR(t=5 ... x.t=1)`); the next read sees the new one.
        self.refresh_host_after_part(st, &host, !both, later, kept)?;
        Ok(true)
    }

    /// A new part row with Both: the part keeps its typed row (no read of the part, the row is inserted at Close) and the host
    /// reads its row again, its triggers seeing the row read before as xRec (corpus:"LT QJ Part Propagation Tests" QL_Both_NewPartRow_PartModifiesHost,
    /// QN_Both_NewPartRow_PartUpdate_HostRowUnchanged).
    fn new_part_row_update_both(&mut self, st: &St, host: &St) -> Result<bool, Signal> {
        st.borrow_mut().refresh.cancel();
        let mut h = host.borrow_mut();
        h.refresh.ask_host_reread(true);
        drop(h);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        self.set_xrec(host);
        Ok(true)
    }

    /// A part ran `CurrPage.Update(false)` in a trigger of a SetValue on a stored part row, and its code left the host's stored row
    /// as the host read it. On a Document host the part reads its rows again and drops the typed value; with Both the host reads its
    /// row first (and its parts after it), with SubPart or none the host is not read again (pages/parts/
    /// QjPartPropagation.al:1106 QL_Both_PartUpdate_HostRowUnchanged `log-part-edit = N.Amt.V(5 x=1) N.Amt.V.end H.AGR(t=1 x.t=1)
    /// H.AGCR(t=1 x.t=1) N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=5)`, :1134 _SubPart_ and :1162
    /// _Default_ `N.Amt.V(5 x=1) N.Amt.V.end N.AGR(10000 a=1 x.a=1) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=5)`, `lines-after-
    /// close = 10000:q=1,a=1`). Another host type, a new part row and a host with an unsaved edit are refused.
    ///
    /// Card and ListPlus hosts behave as the Document host on a stored part row (QjPartPropagation.al:2128
    /// QN_Card_PartUpdate_HostRowUnchanged, :2156 QN_CardBoth_, :2184 QN_ListPlus_, :2212 QN_ListPlusBoth_). On a new part row the
    /// part does what it does when its code changed the host row: with Both on a Document or ListPlus host the host reads its row
    /// again and the part keeps the typed row (:2030 QN_Both_NewPartRow_PartUpdate_HostRowUnchanged `log-part-edit = N.Amt.V(5 x=0)
    /// N.Amt.V.end H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)`, `lines-after-close` with 20000:q=0,a=5; :2266 QN_ListPlusBoth_); with
    /// SubPart or not set on a Document host, or not set on a Card host, the part drops the typed row (:2061 QN_SubPart_, :2092
    /// QN_Default_, :2235 QN_Card_NewPartRow_). A new row of a Card host with Both, or of a ListPlus host without it, is not pinned.
    fn part_update_host_unchanged(&mut self, st: &St, host: &St, c: usize, both: bool) -> Result<bool, Signal> {
        let o = host.borrow().object as usize;
        let prec = self.page_rec(st);
        let part_stored = !st.borrow().draft && st.borrow().cursor == Cursor::Row && self.stored_row(&prec)?.is_some();
        let page_type = self.engine.object_facts[o].page_type.clone();
        let host_type_pinned = matches!(
            page_type,
            Some(al_ir::PageType::Document | al_ir::PageType::Card | al_ir::PageType::ListPlus)
        );
        if !host_type_pinned || host.borrow().dirty || self.is_list(host) {
            return unsupported(
                "a part's CurrPage.Update when the host row did not change, other than on a Document, Card or ListPlus host without an unsaved edit (not pinned)",
            );
        }
        // On a stored part row Card and ListPlus hosts read as a Document host does, at open and after the part's update
        // (corpus:"LT QJ Part Propagation Tests"/QN_Card_PartUpdate_HostRowUnchanged, corpus:"LT QJ Part Propagation Tests"/QN_CardBoth_PartUpdate_HostRowUnchanged QN_CardBoth_, corpus:"LT QJ Part Propagation Tests"/QN_ListPlus_PartUpdate_HostRowUnchanged QN_ListPlus_, corpus:"LT QJ Part Propagation Tests"/QN_ListPlusBoth_PartUpdate_HostRowUnchanged
        // QN_ListPlusBoth_; the host's reads at open alone: corpus:"LT QJ Part Propagation Tests"/QT_HostCard_OpenEdit_GoToKey_PartUpdate `log-openedit = H.OPEN()
        // H.AGR(H1 t=1 x=) H.AGCR(H1 t=1 x=) N.AGR(10000 a=1 x.a=0) N.AGR(10000 a=1 x.a=1) N.AGCR(10000 a=1 x.a=0)`, `log-gotokey =
        // H.AGR(H1 t=1 x=H1) H.AGCR(H1 t=1 x=H1)`, the same on corpus:"LT QJ Part Propagation Tests"/QT_HostCardBoth_OpenEdit_GoToKey_PartUpdate QT_HostCardBoth_, corpus:"LT QJ Part Propagation Tests"/QT_HostListPlus_OpenEdit_GoToKey_PartUpdate QT_HostListPlus_, corpus:"LT QJ Part Propagation Tests"/QT_HostListPlusBoth_OpenEdit_GoToKey_PartUpdate
        // QT_HostListPlusBoth_ and corpus:"LT QJ Part Propagation Tests"/QT_HostDoc_OpenEdit_GoToKey_PartUpdate QT_HostDoc_; without the GoToKey corpus:"LT QJ Part Propagation Tests"/QT_HostCard_OpenEdit_PartUpdate_NoGoToKey, corpus:"LT QJ Part Propagation Tests"/QT_HostCardBoth_OpenEdit_PartUpdate_NoGoToKey, corpus:"LT QJ Part Propagation Tests"/QT_HostListPlus_OpenEdit_PartUpdate_NoGoToKey, corpus:"LT QJ Part Propagation Tests"/QT_HostListPlusBoth_OpenEdit_PartUpdate_NoGoToKey).
        if !part_stored {
            let card = page_type == Some(al_ir::PageType::Card);
            let list_plus = page_type == Some(al_ir::PageType::ListPlus);
            if both && !card {
                return self.new_part_row_update_both(st, host);
            }
            if !both && !list_plus {
                return self.new_part_row_update_without_both(st, host, card, false);
            }
            return unsupported(
                "a part's CurrPage.Update on a new part row when the host row did not change, on a Card host with UpdatePropagation Both or a ListPlus host without it (not pinned)",
            );
        }
        let kept = self.tree_part_keeps_typed_row(st, both)?;
        {
            let mut p = st.borrow_mut();
            p.refresh.cancel();
            p.dirty = false;
        }
        let later = if both { self.both_later_row(st)? } else { None };
        self.set_xrec(st);
        if !both {
            if self.part_refresh_find_forward(host, c, st)? {
                return Ok(true);
            }
            // A part that opened on the row its OnOpenPage left Rec on and stands there still is on its first row for
            // main (main reads it from row 1): it takes main's path, no refusal and no keep (review of runner PR 10543,
            // round 10; as round 8c for the host's Update, `part_on_later_row`).
            if !self.moved_rec_validate_update(st)?
                && !self.moved_rec_part_on_opened_row(st)?
                && !self.part_keeps_later_row(st)?
            {
                self.sync_part(host, c, st)?;
            }
            return Ok(true);
        }
        self.refresh_host_after_part(st, host, false, later, kept)?;
        Ok(true)
    }

    /// A part with UpdatePropagation Both on a stored row other than the first of its view, after its code ran `CurrPage.Update`: it
    /// stays on that row on a Document, Card and ListPlus host, with or without a change of the host's stored row before. The host
    /// reads its row first (its triggers, no part read), then the part reads from its row, the row again, the rows before it back to
    /// the first, the row twice and OnAfterGetCurrRecord, as without Both (corpus:"LT R6877 Probe"/R_Doc_Nav1_Ctl1
    /// R_Doc_, R_Card_, R_Plus_Nav1..3_Ctl1..2, BC 28.5: `Q.V Q.V.end HR HC R2 R3 R2 R1 R2 R2 C2`; the next SetValue lands on the same
    /// row; al-runner issue 6877). A part that
    /// serves its rows from OnNextRecord, one that is not a list, a row its view no longer holds and a view longer than
    /// a window are refused. Returns the view and the part's place in it when the part stands on a later row (the caller reads the
    /// host, then calls `read_part_rows_around`), `None` on the first row.
    fn both_later_row(&mut self, st: &St) -> Result<Option<PartView>, Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let held = self.row_key(&rec)?;
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &held));
        if at == Some(0) {
            return Ok(None);
        }
        // A part with OnFindRecord (and no OnNextRecord) stays on its row too; its trigger runs with '=>' and '=' among the reads
        // (`read_part_rows_around`; corpus the file header of corpus:"PG R7099 Probe", corpus:"PG R7099 Probe", al-runner
        // issue 7099). A part with OnNextRecord is not pinned.
        if !self.is_list(st) || self.declares(st, "onnextrecord") {
            return unsupported(
                "a part with UpdatePropagation Both that runs CurrPage.Update on a row other than its first, other than a list part without OnNextRecord (which row it shows then is not pinned)",
            );
        }
        let Some(at) = at else {
            return unsupported(
                "a part with UpdatePropagation Both that runs CurrPage.Update after the part's view left its row (which row it shows then is not pinned)",
            );
        };
        if exceeds_a_load(rows.len()) {
            return unsupported(
                "a part with UpdatePropagation Both that runs CurrPage.Update on a row other than its first of a view longer than a window (not pinned)",
            );
        }
        Ok(Some((rows, at)))
    }

    /// The host reads its row again after a part's `CurrPage.Update`, its triggers seeing the row read before as xRec. `without_parts`:
    /// its parts are not read with it. `later`: the part stood on a later row (`both_later_row`); it reads around that row after the host.
    fn refresh_host_after_part(
        &mut self,
        st: &St,
        host: &St,
        without_parts: bool,
        later: Option<PartView>,
        kept: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let mut h = host.borrow_mut();
        // A tree part that keeps its typed row reads its rows after the host, here, on its first row too
        // (corpus:"PG R6889 RS Probe"/PG6889RS_Step4_EmptyPartFilteredHostTypeResetsFields PG6889RS_Step4_ `log type` `TV;TY.V;TY.V.end;HR;HC;SE;M10:Resource/N10;R10;...`).
        h.refresh
            .ask_host_reread(without_parts || later.is_some() || kept.is_some());
        drop(h);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        let later = match (later, kept) {
            // The typed row of a tree part is saved after the host read, before the part reads its rows (`part_tree_typed.rs`).
            (Some(_), Some(before)) => Some(self.save_typed_tree_row(st, before)?),
            // On its first row (`read_typed_tree_first_row`).
            (None, Some(before)) => {
                let (rows, at) = self.save_typed_tree_row(st, before)?;
                if at != 0 {
                    return unsupported(
                        "a tree part on its first row whose code ran CurrPage.Update after a typed value (not pinned)",
                    );
                }
                self.read_typed_tree_first_row(st, &rows)?;
                self.set_xrec(host);
                return Ok(());
            }
            (later, None) => later,
        };
        if let Some((rows, at)) = later {
            self.read_part_rows_around(st, &rows, at)?;
        }
        self.set_xrec(host);
        Ok(())
    }

    /// A ListPart on a stored row other than the first of its view, after its control's OnValidate ran `CurrPage.Update` on a
    /// Document host whose row did not change: it stays on its row (`read_part_rows_around`; writer TH, pages/lt-th-part-update-
    /// corpus:"LT TH Part Update Cursor", al-runner issue 6038, assumption part-keeps-row-after-update-in-validate). On the first row it
    /// reads as the part read again with its host (`sync_part`, pinned: pages/parts/QjPartPropagation.al:1134,
    /// :1162). Another host type, a part that serves its rows from OnFindRecord or OnNextRecord, a row its view no longer holds
    /// and a view longer than a window are refused. Returns whether it handled the part.
    fn part_keeps_later_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let held = self.row_key(&rec)?;
        let at = rows.iter().position(|r| Self::same_key(&table.primary_key(r), &held));
        if at == Some(0) {
            return Ok(false);
        }
        if !self.is_list(st)
            || !self.list_part_on_document_host(st)
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return unsupported(
                "a part's CurrPage.Update in a control's OnValidate on a row other than its first, other than a list part on a Document host without OnFindRecord (which row it shows then is not pinned)",
            );
        }
        let Some(at) = at else {
            return unsupported(
                "a part's CurrPage.Update in a control's OnValidate after the part's view left its row (which row it shows then is not pinned)",
            );
        };
        if exceeds_a_load(rows.len()) {
            return unsupported(
                "a part's CurrPage.Update in a control's OnValidate on a row other than its first of a view longer than a window (not pinned)",
            );
        }
        if self.part_update_unsettled(st, &rows, at)? {
            self.read_part_rows_unsettled(st, &rows, at)?;
        } else {
            self.read_part_rows_around(st, &rows, at)?;
        }
        Ok(true)
    }

    /// The page is a ListPart shown in a Document page.
    pub(super) fn list_part_on_document_host(&self, st: &St) -> bool {
        let engine = self.engine();
        let own = &engine.object_facts[st.borrow().object as usize].page_type;
        matches!(own, Some(al_ir::PageType::Other(o)) if o == "listpart")
            && st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, _)| h.upgrade())
                .is_some_and(|h| {
                    engine.object_facts[h.borrow().object as usize].page_type == Some(al_ir::PageType::Document)
                })
    }

    /// A new part row whose code changed the host's stored row and ran `CurrPage.Update(false)`, UpdatePropagation SubPart or not
    /// set: the part reads its rows again and drops the typed row (it is never inserted), comes back to its blank line, then the
    /// host reads its row again, its triggers seeing the row read before as xRec (pages/parts/
    /// QjPartPropagation.al:1032 QL_SubPart_NewPartRow_PartModifiesHost and :1069 QL_Default_ `log-part-edit = L.Qty.V(5 x=0)
    /// L.Qty.V.end L.AGR(10000 q=1 x.q=0) L.AGR(10000 q=1 x.q=1) L.AGR(10000 q=1 x.q=1) L.AGCR(10000 q=1 x.q=1) L.AGCR(0 q=0
    /// x.q=0) H.AGR(t=6 ... x.t=1) H.AGCR(t=6 ... x.t=1)`, `part-qty-after-part = 0.00`, `lines-after-close = 10000:q=1,a=1`).
    /// The pinned part declares no OnNewRecord: whether it runs on the way back to the blank line is not pinned, so a part that
    /// can observe it is refused, and so is a part whose whole view the client does not hold or that shows more than one row (one row is pinned).
    /// `card_ok`: a Card host is pinned too; `read_host`: the host reads its row again after the part (not when the host row did
    /// not change: QjPartPropagation.al:2061 QN_SubPart_NewPartRow_PartUpdate_HostRowUnchanged, :2092, :2235 end their `log-part-edit`
    /// with the part's `N.AGCR(0 a=0 x.a=0)`).
    fn new_part_row_update_without_both(
        &mut self,
        st: &St,
        host: &St,
        card_ok: bool,
        read_host: bool,
    ) -> Result<bool, Signal> {
        let o = host.borrow().object as usize;
        let part_object = st.borrow().object as usize;
        let observes_new =
            self.declares(st, "onnewrecord") || self.engine().events.is_subscribed(part_object, "onnewrecordevent");
        let page_type = self.engine.object_facts[o].page_type.clone();
        if !(page_type == Some(al_ir::PageType::Document) || card_ok && page_type == Some(al_ir::PageType::Card))
            || self.is_list(host)
            || observes_new
            || !self.part_view_held(st)
            || st.borrow().window.len() != 1
        {
            return unsupported(
                "a part's CurrPage.Update on a new part row after its code changed the host's stored row, UpdatePropagation not Both, other than on a Document host with a part without OnNewRecord (not pinned)",
            );
        }
        // The typed row is dropped: the part reads its one row three times, the first OnAfterGetRecord seeing the new line as it
        // was set up as xRec, runs OnAfterGetCurrRecord on it and comes back to its blank line.
        let set_up = self.page_xrec_fields(st);
        {
            let mut p = st.borrow_mut();
            p.refresh.cancel();
            p.draft = false;
            p.dirty = false;
            p.cursor = Cursor::Row;
            p.agr_xrec = Some(set_up);
        }
        self.reread_held_row(st, 0)?;
        for _ in 0..3 {
            self.populate_current(st)?;
        }
        let shown = self.page_rec(st).borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(0) {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, None)?;
        self.land_on_new_line(st)?;
        if !read_host {
            return Ok(true);
        }
        let mut h = host.borrow_mut();
        h.refresh.ask_host_reread(true);
        drop(h);
        let r = self.run_refresh(host);
        host.borrow_mut().refresh.host_reread_done();
        r?;
        self.set_xrec(host);
        Ok(true)
    }

    /// A part control is about to take a value while its Document/card host holds an unsaved edit of a stored row: the host saves
    /// it first (its OnModifyRecord and the table's OnModify run), then the part's validation runs, and the typed host field stays
    /// (pages/parts/QjPartPropagation.al:623, :661, :699 QJ_Both_ / QJ_SubPart_ / QJ_Default_HostEdited_
    /// PartModifiesHost_ThenHostSave `log-part-edit=H.MODR(...) T.H.MOD(...) L.Qty.V(...)`).
    /// A new host row, or a list host, keeps the earlier behavior.
    pub(super) fn save_host_before_part_edit(&mut self, st: &St) -> Result<(), Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        if !host.borrow().open
            || !host.borrow().dirty
            || host.borrow().draft
            || host.borrow().cursor != Cursor::Row
            || self.is_list(&host)
            || !self.has_source(&host)
        {
            return Ok(());
        }
        let hrec = self.page_rec(&host);
        if hrec.borrow().temporary || self.stored_row(&hrec)?.is_none() {
            return Ok(());
        }
        self.save_row(&host)?;
        // The host's next read sees the saved row as xRec (QjPartPropagation.al:2297 QN_Both_HostEdited_PartUpdate_HostRowUnchanged
        // `H.MODR(t=9 x.t=1) ... H.AGR(t=9 x.t=9)`; :1332 QJ_Both_HostEdited_PartModifiesHost_ThenHostSave `H.AGR(t=5 ... x.t=1)`
        // after saving t=1): the saved row counts as the host's last read.
        let saved = hrec.borrow().fields.clone();
        host.borrow_mut().agr_xrec = Some(saved.into_vec());
        // The host row a part access stored with its blank key: after the save the parts read their rows again, three times as at
        // the insert (corpus:"LT Y80 NH Tests" Y80_NH_Card_NameThenLineOnly `line log` = `HM:|N1;LN:;LN:;LN:`).
        if host.borrow().host_stored_by_part_access {
            self.sync_parts(&host)?;
        }
        Ok(())
    }

    /// A host control is about to take a value: the open parts that hold a typed row that is not saved save it first
    /// (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue, corpus:"LT QI SP Tests"/QI_PartEditedRow_ThenHostSetValue on a Document host; other hosts: assumption part-row-saved-before-host-set-value).
    pub(super) fn save_parts_before_host_edit(&mut self, st: &St) -> Result<(), Signal> {
        let parts = st.borrow().parts.clone();
        for (_, child) in parts {
            let pending = {
                let c = child.borrow();
                c.open && c.dirty
            };
            if pending {
                let o = st.borrow().object as usize;
                if self.engine.object_facts[o].page_type != Some(al_ir::PageType::Document) {
                    // Pinned for a card host stored with its blank key (corpus:"LT Y80 NH Tests"
                    // Y80_NH_Card_LineOnlyThenNo `no log` = `LI:/10000|d1;HV:A1`).
                    if !st.borrow().host_stored_by_part_access {
                        al_builtins::assumptions::assume(
                            al_builtins::assumptions::Assumption::PartRowSavedBeforeHostSetValue,
                        );
                    }
                    self.save_row(&child)?;
                    continue;
                }
                let inserted = child.borrow().draft;
                self.save_row(&child)?;
                self.siblings_read_saved_row(st, &child, inserted)?;
            }
        }
        Ok(())
    }

    /// Part `child` saved a row just before a host SetValue: an unlinked ListPart of the host over the same table reads that
    /// row, twice for an inserted row and once for a modified one, then runs OnAfterGetCurrRecord with a blank xRec
    /// (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue `U.AGR(D1/30000 x=D1/10000);U.AGR(D1/30000 x=D1/30000);
    /// U.AGCR(D1/30000 x=/0)`, corpus:"LT QI SP Tests"/QI_PartEditedRow_ThenHostSetValue `U.AGR(D1/10000 x=D1/10000);U.AGCR(D1/10000 x=/0)`, the row
    /// the unlinked part stood on). Its cursor stays on its own row: the next refresh or the host's Close reads it again (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue,
    /// corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSaveRecord). Any other sibling over that table is refused.
    fn siblings_read_saved_row(&mut self, host: &St, child: &St, inserted: bool) -> Result<(), Signal> {
        if !self.has_source(child) {
            return Ok(());
        }
        let saved = self.page_rec(child).borrow().fields.clone();
        let table = self.page_rec(child).borrow().table;
        let engine = self.engine();
        let page = page_of(&engine, host);
        let siblings: Vec<(usize, St)> = {
            let h = host.borrow();
            h.parts
                .iter()
                .chain(h.hidden_parts.iter())
                .filter(|(_, c)| !Rc::ptr_eq(c, child) && c.borrow().open)
                .cloned()
                .collect()
        };
        for (i, sib) in siblings {
            if !self.has_source(&sib) || self.page_rec(&sib).borrow().table != table {
                continue;
            }
            let o = sib.borrow().object as usize;
            let list_part =
                matches!(&self.engine.object_facts[o].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart");
            let linked = page.controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| !l.entries.is_empty() || l.provider.is_some());
            let (cursor, draft, dirty, stale, hidden) = {
                let c = sib.borrow();
                let hidden = host.borrow().hidden_parts.iter().any(|(h, _)| *h == i);
                (c.cursor, c.draft, c.dirty, c.shows_sibling_save.is_some(), hidden)
            };
            if linked
                || !list_part
                || hidden
                || cursor != Cursor::Row
                || draft
                || dirty
                || stale
                || self.declares(&sib, "onfindrecord")
                || self.declares(&sib, "onnextrecord")
            {
                return unsupported(
                    "a part row saved before a host SetValue while another part over the same table is not an unlinked ListPart on a stored row (its reads are not pinned)",
                );
            }
            let srec = self.page_rec(&sib);
            let tdef = self.table(&srec)?;
            let at = srec.borrow().fields.clone();
            let same_row = Self::same_key(&tdef.primary_key(&at), &tdef.primary_key(&saved));
            if inserted == same_row {
                return unsupported(
                    "a part row saved before a host SetValue that is a modified row other than the one an unlinked sibling part stands on (not pinned)",
                );
            }
            for _ in 0..if inserted { 2 } else { 1 } {
                srec.borrow_mut().fields = saved.clone();
                self.populate_current(&sib)?;
            }
            let blank = self.blank_fetch_xrec(&sib, true)?;
            sib.borrow_mut().agcr_xrec = Some(blank);
            self.page_trigger(&sib, "onaftergetcurrrecord", vec![])?;
            self.page_event(&sib, "onaftergetcurrrecordevent", None, None)?;
            if inserted {
                let mut s = sib.borrow_mut();
                s.shows_sibling_save = Some(at.into_vec());
                s.unpinned_state = Some(
                    "a part that shows a row another part saved, other than the row it stands on (what it reads next is not pinned)".into(),
                );
            } else {
                self.set_xrec(&sib);
            }
        }
        Ok(())
    }

    /// The host closes after it saved its row: an unlinked part that shows a row a sibling saved reads the row it stands on
    /// once (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue `H.MOD(D1);T.HeadModify(D1);U.AGR(D1/10000 x=D1/30000)`). A close that saves no
    /// host row is refused.
    pub(super) fn stale_parts_read_at_close(&mut self, host: &St, host_saved: bool) -> Result<(), Signal> {
        let parts: Vec<St> = host.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for part in parts {
            let Some(at) = part.borrow_mut().shows_sibling_save.take() else {
                continue;
            };
            part.borrow_mut().unpinned_state = None;
            if !host_saved {
                return unsupported(
                    "closing a host that saves nothing while a part shows a row another part saved (not pinned)",
                );
            }
            self.page_rec(&part).borrow_mut().fields = at.into();
            self.populate_current(&part)?;
        }
        Ok(())
    }

    /// The first call that reaches part `child` since its host opened, while the Document host holds an unsaved edit of a
    /// stored row: a read of a part field saves the host first, its OnModifyRecord and the table's OnModify, and nothing reads
    /// again (corpus:"LT QI SP Tests"/QI_HostModify_ChangedValue and corpus:"LT QI SP Tests"/QI_HostPlain_ChangedValue
    /// `after-part-read=H.MOD(D1);T.HeadModify(D1);`). A part reached before saves nothing (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue
    /// `after-part-read=` after Lines.Last, New and SetValue, the host saved at Close). A SetValue goes its own way
    /// (`save_host_before_part_edit`); any other first call, a host of another type, and a first call while another part was
    /// reached before are refused. The row the SetValue after New() inserted has its own rule (`TypedRow`).
    ///
    /// A part without a link saves the host's edit at any first call corpus PR 2213 measures, on the ListPlus, Card and
    /// Document hosts of its cells, and a part linked to the host's key by SubPageLink at any first call corpus PRs 2245,
    /// 2508 and 2723 measure (`save_host_edit_at_part_call`).
    ///
    /// Every test call on a part passes here (`test_page_op` with no control target, `test_control_op` with its target and
    /// `args`), so it first asks `refuse_row_access_on_part_left_by_its_view`, then notes a SetValue
    /// (`note_test_write_on_part`).
    pub(super) fn first_part_access(
        &mut self,
        child: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
        args: &[Value],
    ) -> Result<(), Signal> {
        let host_of = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        if let Some(host) = &host_of {
            self.run_deferred_part_pass(host)?;
        }
        self.refuse_row_access_on_part_left_by_its_view(child, m, target, field_read)?;
        self.note_call_on_part_without_provider_row(child)?;
        self.forget_provider_loaded_no_row(child);
        if let (PageMethod::SetValue, Some(target)) = (m, target) {
            self.note_test_write_on_part(child, target, args)?;
        }
        let Some(host) = child.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        let reached_before = std::mem::replace(&mut child.borrow_mut().part_accessed, true);
        // The cells read a part field with Value() and write no part field: any other reader is in none.
        let reads_field = target.is_some() && args.is_empty() && Self::field_read(m);
        // A part write keeps main's answer (`.Value :=` arrives as Value with an argument).
        if m == PageMethod::SetValue || (m == PageMethod::Value && !args.is_empty()) {
            Self::note_new_row_part_write(&host);
        }
        if self.new_host_on_part_access(&host, child, m, target, field_read, reached_before)? {
            return Ok(());
        }
        const TYPED_UNMEASURED: &str = "a first field read on a part after the SetValue that inserted the new row, with a call or a read no corpus cell has (whether the host saves first is not pinned)";
        if reached_before {
            // A part reached by a call no cell makes after the typed insert: its read has no measured answer either.
            let h = host.borrow();
            if field_read && h.dirty && h.typed_new_row == TypedRow::Unmeasured {
                return unsupported(TYPED_UNMEASURED);
            }
            return Ok(());
        }
        let edited = {
            let h = host.borrow();
            h.open && h.host.is_none() && h.dirty && !h.draft && h.cursor == Cursor::Row
        };
        // No cell calls a second part after a served call (PR 2646). The mark stays when the host saves in between, so a later
        // edit is refused the same way.
        if edited && !self.has_source(child) && Self::any_part_served_unsaved(&host) {
            return unsupported(
                "a first call on a second part without a source table while its host holds a typed, unsaved edit (whether \
                 the host saves is not measured)",
            );
        }
        if !edited || !self.has_source(&host) || m == PageMethod::SetValue {
            return Ok(());
        }
        let hrec = self.page_rec(&host);
        if hrec.borrow().temporary
            || self.stored_row(&hrec)?.is_none()
            || (self.has_source(child) && self.first_part_call_fails_host(&host, m, target, field_read)?)
        {
            return Ok(());
        }
        // A part write, a restore or a served read leaves nothing of its own once main has inserted the row.
        let typed = match host.borrow().typed_new_row {
            TypedRow::AsMain if host.borrow().typed_row_inserted_on_main => TypedRow::None,
            typed => typed,
        };
        let o = host.borrow().object as usize;
        let other_reached = host
            .borrow()
            .parts
            .iter()
            .chain(host.borrow().hidden_parts.iter())
            .any(|(_, c)| !Rc::ptr_eq(c, child) && c.borrow().part_accessed);
        // After the typed insert after New(), a read that follows a call no cell takes (`new_row_focus.rs`), or that is not
        // the Value() of one part the cells read, has no measured answer: whether the client saves the edit first.
        // The cells read with Value(): a typed getter keeps main's answer, as a read after a part write does.
        if typed == TypedRow::AsMain || (typed != TypedRow::None && reads_field && !field_read) {
            return Ok(());
        }
        if typed == TypedRow::Unmeasured {
            return if field_read {
                unsupported(TYPED_UNMEASURED)
            } else {
                Ok(())
            };
        }
        // The first call on a part without a link saves the host's edit (`part_call_saves_host_edit.rs`, corpus PRs 2053,
        // 2142 and 2213), and so does the first call on a part linked to the host's key (`linked_part_saves_host_edit.rs`,
        // corpus PRs 2245, 2508 and 2723).
        if !other_reached && self.save_host_edit_at_part_call(&host, child, m, target, field_read)? {
            return Ok(());
        }
        if !field_read {
            // The cells read a field: after another first call on the part, a later read is in none.
            Self::note_new_row_call_unmeasured(&host);
            // Kept, not pinned, only for shapes outside both part-call gates above (`save_host_edit_at_part_call`): a first
            // New, First, Last or GoToKey on a part while the stored host holds an edit saves
            // nothing, as before the field read was pinned (baseline cases 60868 OpenNew_NumberAssignedOnInsert_
            // FirstThenWriteCarriesTheNumber, _LinesInsertedInCode_LastThenWriteLandsOnTheLastLine; 71494, 71495 P182b_*;
            // 78622 DocumentHost_HeaderEditAndPartEdit; 60412 HostEdit_SurvivesAPartSavingItsOwnRow).
            return Ok(());
        }
        // After the typed insert after New() (`new_row_focus.rs`), corpus PRs 2241, 2584 and 2610 "NSI Tests"/*_PartValue: Value() of a
        // field of a part in the content saves the inserted row's edit, linked to the host key or not, of a FactBox part
        // without a link saves nothing. No other read is in a
        // cell.
        if typed != TypedRow::None {
            if m != PageMethod::Value || target.is_none() || other_reached {
                return unsupported(TYPED_UNMEASURED);
            }
            let factbox = child
                .borrow()
                .host
                .as_ref()
                .is_some_and(|&(_, i)| page_of(&self.engine(), &host).controls[i].factbox);
            if factbox && !self.part_is_linked(&host, child) {
                return Ok(());
            }
        } else if self.engine.object_facts[o].page_type != Some(al_ir::PageType::Document) || other_reached {
            // The host's validate wrote the part's rows and the part reloaded: nothing is saved by this read, as the
            // reload re-read the rows already (matrix cells A, LP2, WS2).
            if self.first_read_follows_reload(&host, child)? {
                return Ok(());
            }
            return unsupported(
                "a first field read on a part while its host holds an unsaved edit, other than on the only part reached of a Document page (whether the host saves first is not pinned)",
            );
        }
        if typed != TypedRow::None {
            host.borrow_mut().typed_new_row = TypedRow::Saving;
        }
        let used = self.ret_used;
        let r = self.save_row(&host);
        self.ret_used = used;
        if typed != TypedRow::None {
            // Main has saved nothing here, so a later part write still keeps its answer for the unsaved row.
            host.borrow_mut().typed_new_row = TypedRow::AsMain;
        }
        r
    }

    /// Whether `host` shows part `child` with a link to its own fields.
    pub(super) fn part_is_linked(&self, host: &St, child: &St) -> bool {
        child.borrow().host.as_ref().is_some_and(|&(_, i)| {
            page_of(&self.engine(), host).controls[i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::Field(..))))
        })
    }

    /// The client's whole view of a part that offers the blank line, held from its first row and asked of no page trigger: the
    /// shape the Last, First and New counts of corpus:"LT QJ Part Propagation Tests" pin (a ListPart with
    /// AutoSplitKey and DelayedInsert in a Document host opened for edit, without OnFindRecord and OnNextRecord).
    pub(super) fn part_view_held(&self, st: &St) -> bool {
        let s = st.borrow();
        s.host.is_some()
            && s.open
            && s.new_line
            && s.window.from_start
            && s.window.short_or_whole()
            && self.is_list(st)
            && self.has_source(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
    }

    /// `First()` on a ListPart opened for view (no blank line) that stands on its first row, holding its whole view read from the
    /// start and asking no page trigger: it reads nothing and answers Yes (corpus:"LT Y80 SV Tests"
    /// Y80_SV_F1_OpenView `open log reading rows`, `F1.agr(H1/20000);F1.agr(H1/20000);F1.agcr(H1/20000)` for Next only; needs
    /// corpus bump). The same for an edit part is `part_last_first`.
    fn view_part_on_first_row(&self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            s.host.is_some()
                && s.open
                && !s.new_line
                && s.window.short_from_start()
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.dirty
        } && self.is_list(st)
            && self.has_source(st)
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord");
        if !shape {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let s = st.borrow();
        Ok(s.window.first().is_some_and(|w| Self::same_key(&w.key, &key)))
    }

    /// `part_view_held` for a part that declares OnFindRecord (not OnNextRecord), shown on a Document or Card page that links it
    /// by fields and has no other part: the shape of corpus:"LT Y17 RF Tests" (page 91752 in page 91753).
    fn find_part_view_held(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.host.is_some() && s.open && s.new_line && s.window.from_start && s.window.short_or_whole()
        } && self.is_list(st)
            && self.has_source(st)
            && self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.declares(st, "onaftergetcurrrecord");
        if !shape {
            return false;
        }
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)))
        else {
            return false;
        };
        let engine = self.engine();
        host.borrow().host.is_none()
            && host.borrow().parts.len() == 1
            && matches!(
                engine.object_facts[host.borrow().object as usize].page_type,
                Some(al_ir::PageType::Document | al_ir::PageType::Card)
            )
            && page_of(&engine, &host).controls[idx]
                .part_link
                .as_ref()
                .is_some_and(|l| {
                    l.view.is_none()
                        && l.provider.is_none()
                        && !l.entries.is_empty()
                        && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
                })
    }

    /// First and Last on a part of `find_part_view_held` that stands on a stored row it did not change:
    /// - First on the first row runs nothing and the row keeps the values it shows, also when the table changed
    ///   (Y17ExprRefresh.al:711 RF_PartFirst_Linked `first` `true/10000/10.00` after the test stored 100, `first log` empty);
    /// - Last runs the blank line below the last row once (OnNewRecord, OnAfterGetCurrRecord) and comes back to the last row, read
    ///   as a move onto a row the client holds, through OnFindRecord (:583 RF_PartNext_NewLineSaved `last log`
    ///   `new 30000;agcr 30000;agr 20000;find;agr 20000;agcr 20000`, `last` `true/20000`).
    ///
    /// `None` (the usual move, as before) for any other state, and for First from another row.
    fn find_part_last_first(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let (cursor, draft, dirty, empty) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.dirty, s.window.is_empty())
        };
        if cursor != Cursor::Row || draft || dirty || empty {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let window = st.borrow().window.to_vec();
        let Some(at) = window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        if how == PageMethod::First {
            if at != 0 {
                return Ok(None);
            }
            return Ok(Some(true));
        }
        let last = window.len() - 1;
        self.set_xrec_fields(st, window[last].stored.clone());
        self.land_on_new_line(st)?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        self.read_client_row(st, last)?;
        Ok(Some(true))
    }

    fn observes_new_record(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.declares(st, "onnewrecord") || self.engine().events.is_subscribed(object, "onnewrecordevent")
    }

    /// `Last()` and `First()` on a part whose whole view the client holds (`part_view_held`). `None` for any other call.
    ///
    /// - Last() from a stored row: the client runs the blank line below the last row once (OnNewRecord with the last row as
    ///   xRec, OnAfterGetCurrRecord on the blank row with a blank xRec) and comes back to the last row, read as a move from the
    ///   row it stood on (QjPartPropagation.al:1290 QL_PartLastNew_TwoLines `log-1-last = S.NEW(x=4 x.ln=40000) S.AGCR(0 r=0
    ///   x=0) S.AGCR(40000 r=4 x=3)`, from row 30000; :1374 QL_PartLastNewNew and :925 QJ_SubformSaveRecord_NewRow on the only
    ///   row; :995 QL_Both_NewPartRow_PartModifiesHost `log-new` with OnAfterGetRecord: `L.AGCR(0 q=0 x.q=0) L.AGR(10000 q=1
    ///   x.q=0) L.AGR(10000 q=1 x.q=1) L.AGCR(10000 q=1 x.q=1)`). It answers Yes.
    /// - First() on the first row of a part without OnAfterGetRecord reads nothing and answers Yes (:1318
    ///   QL_PartFirstNew_TwoLines `log-1-first` empty).
    /// - Last() on a part that shows no row runs OnNewRecord and OnAfterGetCurrRecord twice, OnNewRecord with the xRec of
    ///   `PageState::empty_part_xrec`, and answers No (:1346 QL_PartLastNew_NoLines `log-1-last = S.NEW(x=3 x.ln=30000)
    ///   S.AGCR(0 r=0 x=0) S.NEW(x=3 x.ln=30000) S.AGCR(0 r=0 x=0)`, `last-result = No`).
    pub(super) fn part_last_first(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        if matches!(how, PageMethod::Last | PageMethod::First) && self.part_stays_after_lookup_refresh(st) {
            return Ok(Some(true));
        }
        if how == PageMethod::Last
            && !self.part_view_held(st)
            && st.borrow().host.is_some()
            && self.observes_new_record(st)
        {
            let empty_line = {
                let s = st.borrow();
                s.cursor == Cursor::NewLine && s.draft && !s.dirty && s.window.is_empty()
            };
            // Last() on a part whose view holds no row runs its blank line again and answers No: twice on a stored host
            // (QjPartPropagation.al:2441 QN_EmptyPart_OpenEdit_FirstHostEmpty `log-last = S.NEW(x=0 x.ln=0) S.AGCR(0 r=0 x=0)` two
            // times), OnNewRecord seeing the xRec the part held as it
            // landed on the blank line (`PageState::empty_part_xrec`, blank in both probes).
            let view_empty = empty_line && {
                let rec = self.page_rec(st);
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                self.ret_used = true;
                !matches!(
                    self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
                    Value::Boolean(true)
                )
            };
            if view_empty {
                let x = st.borrow().empty_part_xrec.clone();
                let Some(x) = x else {
                    return unsupported(
                        "Last() on a part that shows no row it did not land on through a host move or open (the xRec OnNewRecord sees is not pinned)",
                    );
                };
                // On a new host the host row is inserted first and the part lands on its blank line three more times
                // (`insert_untouched_new_host`: five runs in all on :2596 QN_EmptyPart_HostOpenNew).
                self.insert_untouched_new_host(st)?;
                let x = st.borrow().empty_part_xrec.clone().unwrap_or(x);
                for _ in 0..2 {
                    self.set_xrec_fields(st, x.clone());
                    self.land_on_new_line(st)?;
                }
                st.borrow_mut().blank_after_empty_last = true;
                return Ok(Some(false));
            }
        }
        if matches!(how, PageMethod::Last | PageMethod::First) && self.find_part_view_held(st) {
            return self.find_part_last_first(st, how);
        }
        if how == PageMethod::First && self.view_part_on_first_row(st)? {
            return Ok(Some(true));
        }
        if how == PageMethod::First && self.typed_line_of_blank_key_host(st) {
            return Ok(Some(false));
        }
        if !matches!(how, PageMethod::Last | PageMethod::First) || !self.part_view_held(st) {
            return Ok(None);
        }
        let (cursor, draft, dirty, empty) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.dirty, s.window.is_empty())
        };
        if cursor == Cursor::NewLine && draft && !dirty && empty && how == PageMethod::Last {
            let Some(x) = st.borrow().empty_part_xrec.clone() else {
                if self.observes_new_record(st) {
                    return unsupported(
                        "Last() on a part that shows no row it did not land on through a host move or open (the xRec OnNewRecord sees is not pinned)",
                    );
                }
                return Ok(None);
            };
            for _ in 0..2 {
                self.set_xrec_fields(st, x.clone());
                self.land_on_new_line(st)?;
            }
            st.borrow_mut().blank_after_empty_last = true;
            return Ok(Some(false));
        }
        if cursor != Cursor::Row || draft || dirty || empty {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let window = st.borrow().window.to_vec();
        let Some(at) = window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return Ok(None);
        };
        if how == PageMethod::First {
            if at != 0 {
                return Ok(None);
            }
            // Also with OnAfterGetRecord or without OnAfterGetCurrRecord (QjPartPropagation.al:2824 QN_PartAGR_First_OnFirstRow
            // `log-first` empty, :2860 QN_PartNoAGCR_First_OnFirstRow).
            return Ok(Some(true));
        }
        // Without OnAfterGetCurrRecord too: OnNewRecord runs once with the last row as xRec and the part lands on the last row
        // (QjPartPropagation.al:2644 QN_PartNoAGCR_Last_TwoLines `log-last = A.NEW(x=4 x.ln=40000 b=Yes)`, :2674 _OneLine, :2734
        // QN_PartNewOnly_Last_TwoLines, :2764 _OneLine).
        let before = self.page_xrec_fields(st);
        let last = window.len() - 1;
        self.set_xrec_fields(st, window[last].stored.clone());
        self.land_on_new_line(st)?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        // The last row is read twice; the first OnAfterGetRecord sees the blank line as xRec, the row fetched before it
        // (`L.AGR(10000 q=1 x.q=0) L.AGR(10000 q=1 x.q=1)`), and OnAfterGetCurrRecord the row the move came from.
        // Without OnAfterGetCurrRecord the client reads nothing on its way back to the last row: no OnAfterGetRecord
        // (QjPartPropagation.al:2644 QN_PartNoAGCR_Last_TwoLines on a part that declares OnAfterGetRecord).
        if !self.declares(st, "onaftergetcurrrecord") {
            self.reread_held_row(st, last)?;
            self.set_xrec(st);
            let shown = self.page_rec(st).borrow().fields.clone();
            if let Some(w) = st.borrow_mut().window.get_mut(last) {
                w.shown = shown.into_vec();
            }
            return Ok(Some(true));
        }
        let landed_xrec = self.page_xrec_fields(st);
        st.borrow_mut().agr_xrec = Some(landed_xrec);
        self.reread_held_row(st, last)?;
        self.populate_current(st)?;
        self.populate_current(st)?;
        let shown = self.page_rec(st).borrow().fields.clone();
        if let Some(w) = st.borrow_mut().window.get_mut(last) {
            w.shown = shown.into_vec();
        }
        self.current_record_trigger(st, Some(before))?;
        Ok(Some(true))
    }

    /// The xRec OnNewRecord of `New()` on a part sees: the last row of the part's view, also when the cursor stands on another
    /// row or on the untouched blank line (QjPartPropagation.al:1318 QL_PartFirstNew_TwoLines `log-2-new = S.NEW(x=4 x.ln=40000)`
    /// after First on row 30000; :1374 QL_PartLastNewNew `log-3-new = S.NEW(x=1 x.ln=10000)` from the blank line; :1266
    /// QL_PartNew_WithoutLast); on a part that shows no row, `PageState::empty_part_xrec` (:1346 QL_PartLastNew_NoLines
    /// `log-2-new = S.NEW(x=3 x.ln=30000)`). `None` for any other page or state.
    pub(super) fn part_new_xrec(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        if !self.part_view_held(st) {
            // A part that shows no row, also one the client does not count as holding its view: OnNewRecord sees the blank xRec
            // the part held as it landed on its blank line (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType
            // `log-new = T.Doc.V(H1 x= ln=0) V.NEW(H1 0 x= 0 below=Yes) ...`).
            let held = {
                let s = st.borrow();
                (s.host.is_some() && s.cursor == Cursor::NewLine && s.draft && !s.dirty && s.window.is_empty())
                    .then(|| s.empty_part_xrec.clone())
                    .flatten()
            };
            return Ok(held.filter(|x| self.blank_held_xrec(st, x).is_some()));
        }
        let (cursor, draft, dirty) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.dirty)
        };
        let on_row = cursor == Cursor::Row && !draft;
        let on_blank = cursor == Cursor::NewLine && draft && !dirty;
        if !on_row && !on_blank {
            return Ok(None);
        }
        let last = match self.split_view_last_row(st)? {
            Some(row) => Some(row),
            None => st.borrow().window.last().map(|w| w.stored.clone()),
        };
        if let Some(last) = last {
            // Every part shape: AutoSplitKey and DelayedInsert (the `LT QJ Save Lines` part), DelayedInsert only, AutoSplitKey
            // only, neither, with OnAfterGetRecord, without OnAfterGetCurrRecord (QjPartPropagation.al:2921
            // QN_PartDelayedOnly_New_FromFirstRow `D.NEW(x=4 x.ln=40000 b=Yes)` from row 30000, :3027 QN_PartSplitOnly_*, :3133
            // QN_PartPlain_*, :3239 QN_PartAGR_*, :3345 QN_PartNoAGCR_*; each also after Next, Last and a typed New).
            return Ok(Some(last));
        }
        // Only OnNewRecord's xRec comes from here; the link value is stamped and validated as for any New() (`start_draft`).
        let x = st.borrow().empty_part_xrec.clone().filter(|_| on_blank);
        if x.is_none() && on_blank && self.observes_new_record(st) {
            return unsupported(
                "New() on a part that shows no row it did not land on through a host move or open (the xRec OnNewRecord sees is not pinned)",
            );
        }
        Ok(x)
    }

    /// Saves what was typed into the rows the parts stand on.
    pub(super) fn save_parts(&mut self, st: &St) -> Result<(), Signal> {
        let parts = st.borrow().parts.clone();
        for (_, child) in parts {
            // A part whose ModifyAllowed is false with a typed row: the Close raises `Page cannot be saved.` (TestWrapped), as for a
            // page of its own (corpus:"LT Y80 Modify Denied Tests" Y80_MD_Doc_PartSet_HostNext `close`; needs corpus bump).
            if child.borrow().open {
                self.close_denied_modify(&child)?;
                self.reread_part_at_close(&child)?;
                self.save_row(&child)?;
            }
        }
        Ok(())
    }
}

/// How many of `parts` take a SubPageLink value from host field `pos`.
fn parts_linked_on(page: &ir::Page, parts: &[(usize, St)], pos: usize) -> usize {
    parts
        .iter()
        .filter(|(i, _)| {
            page.controls[*i]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_none() && l.entries.iter().any(|e| e.host_field() == Some(pos)))
        })
        .count()
}

/// Whether `after` (a lower-cased SubPageView condition after the `=`) starts with `filter('V')` where V is one plain value: no
/// list, range, comparison, wildcard or quote inside.
fn single_value_filter(after: &str) -> bool {
    let Some(rest) = after.strip_prefix("filter(") else {
        return false;
    };
    let Some(rest) = rest.trim_start().strip_prefix('\'') else {
        return false;
    };
    let Some(end) = rest.find('\'') else {
        return false;
    };
    let value = &rest[..end];
    !value.is_empty() && !value.contains(['|', '&', '<', '>', '=', '*', '?', '@', '(', ')', '.'])
}

/// `const()` on a RecordId field selects the rows whose RecordId is blank (corpus:page:"PAG RecordId Link Card"
/// and corpus:"PAG RecordId Link Tests"/SubPageLink_BlankRecordId_SelectsBlankRow, corpus pull request 1199, al-runner issue 7267). Every other text on a
/// RecordId field goes on to the filter parser, which refuses it.
fn blank_record_id_link(text: &str, ty: &al_builtins::value::RtType) -> Option<FilterExpr> {
    use al_builtins::library_kind::LibraryKind;
    use al_builtins::value::RtType;
    // `const()` and `const('')` both come here as `''` (al-sema lower/pages.rs, "An empty `const('')`").
    if text != "''" || !matches!(ty, RtType::Library(LibraryKind::RecordId)) {
        return None;
    }
    let blank = Value::default_for(ty);
    Some(FilterExpr::Range(Some(blank.clone()), Some(blank)))
}

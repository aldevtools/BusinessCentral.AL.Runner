//! A ListPart that serves its rows from OnFindRecord and OnNextRecord, after a TestPart filter (al-runner issue 7476): the
//! client reads the rows again from the first row of the view, and the function controls' first repeated read of each window of a part. The function controls of such a
//! read are `fn_controls.rs`.
//!
//! A ListPart with OnFindRecord, OnNextRecord and both row triggers after a TestPart filter (al-
//! runner issue 7476): it reads again from OnFindRecord(`-`) without the step back of
//! OnNextRecord(-1) (`find_list_part`, `open_read_steps_back`), and runs its function controls once
//! on no row (`part_filter_runs_fn_on_new_line`); each window a part reads skips the function
//! controls at its first repeated read (`part_window_read_starts`). Only on the pinned pages
//! (`FIND_PAGES`, `find_list_part`) after the pinned calls of each rule (`find_part_calls`). Entry
//! points: `find_list_part`, `find_part_calls`, `part_window_read_starts`, `open_read_steps_back`.
//!
//! Also the unlinked ListPart on a Card or Document page that the test filters on an OpenEdit page (al-runner issue 12840):
//! `card_part_filter_lands_at_start`, `card_find_part`.

use super::pinned_shape::{PartStep, PinnedPart, TestCall, props_in};
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The pages of the pin (PartFilterExpressionControl.al, host 62656 and parts 62653, 62655), see `part_pages_are`: a ListPlus
/// host whose only trigger is OnAfterGetRecord (:278), with fields of Rec and several parts (:261..:270); a ListPart with
/// `Editable = false` (:103) that declares OnFindRecord, OnNextRecord, OnAfterGetRecord, OnAfterGetCurrRecord and, one of
/// them, OnOpenPage (:126); controls over fields of Rec, expressions and page variables, none with a trigger (:111..:114); no
/// SubPageLink (:261) or `"Item No." = field("No.")` (:273), no view; no filter but the link's and filter group 0 (the test's
/// filter; the Periods part sets its own there in OnFindRecord, :135); no page extension, table extension or subscriber.
const FIND_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::ListPlus,
    host_triggers: &["onaftergetrecord"],
    part_triggers: &[
        "onopenpage",
        "onfindrecord",
        "onnextrecord",
        "onaftergetrecord",
        "onaftergetcurrrecord",
    ],
    part_properties: &["editable"],
    part_variable_controls: true,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: true,
    unlinked: true,
    card_part: false,
    view_filter: false,
    source_view_filter: false,
    sibling_parts: true,
    user_filter: true,
    host_temporary: false,
    part_temporary: false,
};

/// The pages of corpus PR 3216 (PartClearFilterFirst.al), see `card_find_part`, which sets the host's type and whether the
/// part's Rec is temporary (both measured).
const CARD_FIND_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &[
        "onopenpage",
        "onfindrecord",
        "onnextrecord",
        "onaftergetrecord",
        "onaftergetcurrrecord",
    ],
    part_properties: &["sourcetabletemporary", "sourcetableview"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: true,
    card_part: false,
    view_filter: false,
    source_view_filter: true,
    sibling_parts: false,
    user_filter: true,
    host_temporary: false,
    part_temporary: true,
};

/// The rule that asks `Session::find_part_calls`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum FindPartAt {
    /// The read after `Filter.SetFilter` (`filter_changed`).
    FilterLanding,
    /// `First()` that reads nothing (`end_move_no_read.rs`).
    First,
    /// `Last()` that reads nothing.
    Last,
    /// The host's `GoToKey` moved: a part without a link is not read again (`parts.rs`).
    HostGoToKey,
    /// The host's `Next` moved: the open read of the part starts at the view's start (`open_read_steps_back`).
    HostNext,
}

impl Session {
    /// A ListPart with OnFindRecord, OnNextRecord, OnAfterGetRecord and OnAfterGetCurrRecord reads its rows again after a
    /// TestPart filter with OnFindRecord(`-`), then OnNextRecord(1) to the end of the view or of the window, then the tail of an
    /// open read without the step back of OnNextRecord(-1) (corpus:"TP PF Part Filter Expression"/Periods_FilterOneDay_First_Read
    /// Periods_FilterOneDay_First_Read `filter log` `[P.find(-)=1 P.agr=2 calc=5 P.next=1 P.find(=)=1 P.agcr=1 ]`, corpus:"TP PF Part Filter Expression"/Periods_FilterThreeDays_FirstNextNextNext
    /// Periods_FilterThreeDays `row 1 log` `P.next=3`, corpus:"TP PF Part Filter Expression"/Periods_FilterThenClearFilter_Read `cleared log` a full window
    /// `P.next=19`, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterOneDay_First_Read, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterTwoDays_FirstNextNext). A top-level list
    /// and a part without one of the four triggers are not pinned and keep `=><` (`page_first_row`).
    /// The same part after its host moved reads `=><` and steps back with OnNextRecord(-1), which answers 0 on the first row
    /// of the view (corpus:"TP PF Part Filter Expression"/EntriesFind_FilterOneDay_HostMovesToNextItem `I3 no move log` `F.find(=><)=1 F.agr=2 F.next=2`): that window
    /// starts at the view's start too.
    ///
    /// Every fact the corpus pins is required (`FIND_PAGES`, the `TP PF Host` page, corpus:page:"TP PF Host"): the
    /// test opened the ListPlus host with OpenView (`OpenHost`, corpus:"TP PF Part Filter Expression"/OpenHost); the part declares the four triggers and reads in its
    /// primary key, ascending. The rules that ask this also require the test's calls of their pin (`find_part_calls`). Any
    /// other host, open mode, part or call keeps `=><` and the step back.
    pub(super) fn find_list_part(&self, st: &St) -> Result<bool, Signal> {
        let plain_order = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0 && r.ascending
        };
        Ok(Self::part_host_opened(st) == Some((true, PageMode::View, false, false))
            && plain_order
            && [
                "onfindrecord",
                "onnextrecord",
                "onaftergetrecord",
                "onaftergetcurrrecord",
            ]
            .iter()
            .all(|t| self.declares(st, t))
            && self.part_pages_are(st, &FIND_PAGES)?)
    }

    /// Whether the test's calls on the host and the part since the host opened, the running one last, are the ones `at` is
    /// pinned for (reads of the part's fields and of its filter stand between them). After `OpenHost`'s `GoToKey` (:338):
    /// - `FilterLanding`: `Filter.SetFilter` as the first call on the part (:361, :681), or after one `SetFilter` and `First`
    ///   (:501, :810 the filter cleared again);
    /// - `First`: after the landing (:363, :683, :718), after the landing, `First` and the landing of a second filter (:812),
    ///   or after the landing, `First` and a host `Next` that moved (:461, :769);
    /// - `Last`: after the landing, `First`, one or more `Next` that moved and one that answered No (:428);
    /// - `HostGoToKey`: the host's `GoToKey` itself, nothing on the part yet (:338);
    /// - `HostNext`: the host's `Next` after the landing and `First` (:766).
    ///
    /// A call on another part of the host, any other call, or a write to the store between two calls is not pinned.
    pub(super) fn find_part_calls(st: &St, at: FindPartAt) -> bool {
        use PageMethod as M;
        use PartStep::{Host, Own, OwnNo};
        use TestCall::{Other, Page};
        const GO: PartStep = Host(Page(M::GoToKey));
        const FILTER: PartStep = Own(Other(M::SetFilter));
        const FIRST: PartStep = Own(Page(M::First));
        let Some(steps) = Self::part_steps(st) else {
            return false;
        };
        match at {
            FindPartAt::FilterLanding => matches!(&steps[..], [GO, FILTER] | [GO, FILTER, FIRST, FILTER]),
            FindPartAt::First => matches!(
                &steps[..],
                [GO, FILTER, FIRST]
                    | [GO, FILTER, FIRST, FILTER, FIRST]
                    | [GO, FILTER, FIRST, Host(Page(M::Next)), FIRST]
            ),
            FindPartAt::Last => match &steps[..] {
                [GO, FILTER, FIRST, moved @ .., OwnNo(Page(M::Next)), Own(Page(M::Last))] => {
                    !moved.is_empty() && moved.iter().all(|c| *c == Own(Page(M::Next)))
                }
                _ => false,
            },
            FindPartAt::HostGoToKey => matches!(&steps[..], [GO]),
            FindPartAt::HostNext => matches!(&steps[..], [GO, FILTER, FIRST, Host(Page(M::Next))]),
        }
    }

    /// A ListPart on a ListPlus host opened for view, neither page with a page extension or an event subscriber (the host and the
    /// parts of corpus:page:"TP PF Host").
    fn part_on_list_plus_view_host(&self, st: &St) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        let engine = self.engine();
        let page_type = |p: &St| engine.object_facts[p.borrow().object as usize].page_type.clone();
        page_type(&host) == Some(ir::PageType::ListPlus)
            && host.borrow().mode == PageMode::View
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && self.unextended_unsubscribed(&host)
            && self.unextended_unsubscribed(st)
    }

    /// A `Filter.SetFilter` of the test on the part of `card_find_part`, or on that part page opened as the page itself
    /// (`card_find_page`), reads it again from the start of its view, OnFindRecord(`-`) and no step back, whatever row it
    /// stood on: Business Central does not keep that row (al-runner issue 12840; assumption
    /// testfilter-card-part-lands-at-start, corpus PR 3216 `TP PCF Part Clear Filter Tests` and corpus PR 3266
    /// `TP PCF Filter History Tests`). `before` is the number of group 0 filters before the change. Measured, each into a
    /// view that holds a row:
    /// - the first call on the page sets its only filter, dropping the row or keeping it
    ///   (Find_ClearedFilter_ReadShowsFirstRow); keeping the row, or from a later row, on the part of
    ///   `card_keeping_row_part` alone (Find_FilteredToFirstRow_ClearedFilter_ReadsFromStart, Middle_KeepingFilter_ReadShowsBike);
    /// - after that one, served, and a `First()`, the only filter is taken off (Find_ClearedFilter_FirstIsFirstRow and its
    ///   siblings); on the part of `card_keeping_row_part` also without the `First()`, or with a `SetValue` after it
    ///   (Find_SetValueUnderFilter_ClearedFilter_FirstIsFirstRow);
    /// - after that one and a `First()`, the filter is set again, the same text too, on the part of `card_keeping_row_part`
    ///   (Find_FilterChangedKeepingRow_ReadShowsFirstRow, Find_SameFilterAgain_ReadShowsWasher).
    ///
    /// Anything else, a filter that page code set in group 0 too, keeps `=><`.
    pub(super) fn card_part_filter_lands_at_start(&mut self, st: &St, before: usize) -> Result<bool, Signal> {
        use PageMethod as M;
        use TestCall::{Other, Page, Write};
        const FILTER: TestCall = Other(M::SetFilter);
        const FIRST: TestCall = Page(M::First);
        let after = self
            .page_rec(st)
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == 0)
            .count();
        let part = st.borrow().host.is_some();
        let Some(calls) = Self::card_filter_calls(st) else {
            return Ok(false);
        };
        let first_filter = matches!(&calls[..], [FILTER]);
        // `[FILTER, FIRST, FILTER]` is measured on every part; the other two histories only on the Find part's shape.
        let every_part = matches!(&calls[..], [FILTER, FIRST, FILTER]);
        let find_part_only = part && matches!(&calls[..], [FILTER, FILTER] | [FILTER, FIRST, Write(_), FILTER]);
        let admitted = first_filter || every_part || find_part_only;
        let page_ok = if part {
            self.card_find_part(st)?
        } else {
            self.card_find_page(st)?
        };
        if !(admitted && page_ok) || self.first_view_row_key(st)?.is_none() {
            return Ok(false);
        }
        // A later filter is measured only after a first one that this rule served.
        if !first_filter && (!st.borrow().card_filter_landing || (find_part_only && !self.card_keeping_row_part(st))) {
            return Ok(false);
        }
        Ok(match (first_filter, before, after) {
            // A kept row, and a start on a later row, are measured on the part of `card_keeping_row_part` alone.
            (true, 0, 1) => self.card_keeping_row_part(st) || self.filter_dropped_the_first_row(st)?,
            (false, 1, 0) => true,
            (false, 1, 1) => part && every_part && self.card_keeping_row_part(st),
            _ => false,
        })
    }

    /// Whether the part stands on the row that was first before the test's filter, and the filter left that row out.
    fn filter_dropped_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        if self.row_in_view(&rec, &key)?.is_some() {
            return Ok(false);
        }
        let mut unfiltered = rec.borrow().working_copy();
        unfiltered.filters.retain(|f| f.group != 0);
        let probe = Rc::new(RefCell::new(unfiltered));
        self.ret_used = true;
        match self.record_op(RecordOp::FindFirst, &probe, &mut [])? {
            Value::Boolean(true) => Ok(Self::same_key(&self.row_key(&probe)?, &key)),
            _ => Ok(false),
        }
    }

    /// The test's calls that tell the history of `card_part_filter_lands_at_start`, the running one last, reads left out: on a
    /// part the calls on that part alone (`None` after a call on the host or on another part), on a page opened as itself its
    /// own calls without the open.
    pub(super) fn card_filter_calls(st: &St) -> Option<Vec<TestCall>> {
        if st.borrow().host.is_none() {
            return super::pinned_shape::test_moves(&st.borrow());
        }
        Self::part_steps_past_reads(st)?
            .into_iter()
            .map(|step| match step {
                PartStep::Own(call) => Some(call),
                _ => None,
            })
            .collect()
    }

    /// The shape of the part of `TP PCF Find Host`, among the parts `card_find_part` admits.
    fn card_keeping_row_part(&self, st: &St) -> bool {
        let (host, _) = Self::tree_root(st);
        let object = host.borrow().object as usize;
        self.engine().object_facts[object].page_type == Some(ir::PageType::Card)
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
            && !self.declares(st, "onaftergetrecord")
            && self.page_rec(st).borrow().temporary
            && self.view_filters_rows(st)
    }

    /// An unlinked ListPart with OnFindRecord or OnNextRecord, alone on a Card or Document page that has no source table and
    /// no trigger, opened with OpenEdit by the test, in its primary key, ascending: the parts of corpus PR 3216
    /// (`TP PCF Part Clear Filter Tests`, `CARD_FIND_PAGES`) and corpus PR 3266 (`TP PCF Filter History Tests`). A Document
    /// host and a stored table are each measured with the part of `TP PCF Find Host` alone. The part control sets no property but ApplicationArea, its
    /// controls none but ApplicationArea and Editable. Any other page keeps main's path.
    pub(super) fn card_find_part(&self, st: &St) -> Result<bool, Signal> {
        let [find, next, agr, agcr] = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .map(|t| self.declares(st, t));
        // The row triggers were measured as a pair, beside both other triggers.
        if Self::part_host_opened(st) != Some((true, PageMode::Edit, false, false))
            || !(find || next)
            || agr != agcr
            || (agr && !(find && next))
            || !self.card_part_properties_are_plain(st)
        {
            return Ok(false);
        }
        let (host, _) = Self::tree_root(st);
        let (plain_order, part_temporary) = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            (r.key == 0 && r.ascending, r.temporary)
        };
        if !plain_order || self.has_source(&host) {
            return Ok(false);
        }
        let find_shape = find && next && !agr && self.view_filters_rows(st);
        for host_type in [ir::PageType::Card, ir::PageType::Document] {
            let document = host_type == ir::PageType::Document;
            if ((document || !part_temporary) && !find_shape) || (document && !part_temporary) {
                continue;
            }
            let pin = PinnedPart {
                host_type,
                part_temporary,
                ..CARD_FIND_PAGES
            };
            if self.part_pages_are(st, &pin)? {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The part page of `TP PCF Find Host` opened as the page itself with OpenEdit by the test
    /// (PageItself_ClearedFilter_ReadShowsFirstRow, PageItself_ClearedFilter_FirstIsFirstRow): a ListPart with OnFindRecord
    /// and OnNextRecord and no row trigger, a view with a `where`, over a temporary table, in its primary key, ascending.
    fn card_find_page(&self, st: &St) -> Result<bool, Signal> {
        let opened = {
            let s = st.borrow();
            s.open && s.opened_by_test && s.mode == PageMode::Edit && !s.modal && !s.lookup
        };
        let plain_order = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0 && r.ascending && r.temporary
        };
        let object = st.borrow().object as usize;
        let list_part = self.engine().object_facts[object].page_type == Some(ir::PageType::Other("listpart".into()));
        let plain_rec = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            !r.marked_only
                && r.filters
                    .iter()
                    .all(|f| f.group == 0 || f.group == super::filter_enum::VIEW_GROUP)
        };
        Ok(opened
            && plain_order
            && plain_rec
            && self.unextended_table(st)?
            && list_part
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && self.view_filters_rows(st)
            && self.page_declares_within(st, CARD_FIND_PAGES.part_triggers, CARD_FIND_PAGES.part_properties)
            && page_of(&self.engine(), st).controls.iter().all(|c| {
                let plain = match c.kind {
                    ir::ControlKind::Repeater => true,
                    ir::ControlKind::Field => matches!(c.binding, ir::Binding::Field(_)) && c.triggers.is_empty(),
                    _ => false,
                };
                plain && props_in(&c.props, &["applicationarea", "editable"])
            }))
    }

    /// Whether the part control sets no property but ApplicationArea, and the controls of the part page none but
    /// ApplicationArea and Editable: what the parts of `TP PCF Part Clear Filter Tests` set.
    fn card_part_properties_are_plain(&self, st: &St) -> bool {
        let (host, Some(idx)) = Self::tree_root(st) else {
            return false;
        };
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        props_in(&control.props, &["applicationarea"])
            && page_of(&engine, st)
                .controls
                .iter()
                .all(|c| props_in(&c.props, &["applicationarea", "editable"]))
    }

    /// `find_list_part` with a TestPart filter on the part (filter group 0, `filter.rs`): the open read after a host move then
    /// starts at the view's start (:758 EntriesFind_FilterOneDay_HostMovesToNextItem, the filter `03/16/25` still set). Without a
    /// filter the open read is not pinned to do so and keeps the step back.
    fn find_list_part_filtered(&self, st: &St) -> Result<bool, Signal> {
        Ok(self.page_rec(st).borrow().filters.iter().any(|f| f.group == 0)
            && Self::find_part_calls(st, FindPartAt::HostNext)
            && self.find_list_part(st)?)
    }

    /// A ListPart that a TestPart filter left on no row (pinned for the ListPlus host opened for view of `find_list_part`, where the part shows no blank line; for edit it is not pinned) runs its function
    /// controls once after OnAfterGetCurrRecord there, with OnFindRecord or without (corpus:"TP PF Part Filter Expression"/Entries_FilterAdmitsNoRow_First `filter log`
    /// `[E.agcr=1 calc=1 ]`, corpus:"TP PF Part Filter Expression"/EntriesFind_FilterAdmitsNoRow_First `[F.find(-)=1 F.agcr=1 calc=1 ]`). Nothing reads the
    /// control there, so what it shows is not noted.
    pub(super) fn part_filter_runs_fn_on_new_line(&self, st: &St) -> bool {
        st.borrow().cursor != Cursor::Row && self.part_on_list_plus_view_host(st)
    }

    /// A part starts to read a window. Each window a part reads runs no function control at its first repeated
    /// OnAfterGetRecord, not only the open's (`fn_controls.rs`; corpus:"TP PF Part Filter Expression"/EntriesFind_FilterTwoDays_FirstNextNext
    /// EntriesFind_FilterTwoDays_FirstNextNext `F.agr=4 calc=4` after a TestPart filter, corpus:"TP PF Part Filter Expression"/Entries_FilterTwoDays_FirstNextNext Entries_FilterTwoDays `E.agr=4
    /// calc=4`, corpus:"TP PF Part Filter Expression"/Periods_FilterOneDay_HostMovesToNextItem `I3 no move log` `E.agr=4 calc=8 ... F.agr=4` after the host moved).
    pub(super) fn part_window_read_starts(&self, st: &St) {
        let mut s = st.borrow_mut();
        if s.host.is_some() {
            s.fn_open_skipped = false;
        }
        s.find_window_at_view_start = s.landed_from_view_start;
    }

    /// Whether the open read of a list that serves its rows from OnFindRecord and OnNextRecord, having read `rows` rows to the
    /// end of the view, reads its first row again before the step back. A view of one row is not read again before
    /// OnNextRecord(-1) (corpus:"LT AI List Navigation Order"/Next_OneRow_Nav `F:=><=Yes;R:R1001;N:1=0;N:-1=0`,
    /// corpus:"LT AI List Navigation Order"/Next_OneRow_NavCurr; testpage/corpus:"LT AN TestPage Tests"/An11_DeleteOnlyRow
    /// `F=><>A;RA;N1>0A;N-1>0A;`); two rows are (corpus:"LT AI List Navigation Order"/Next_TwoRows_Nav). So is the first row
    /// of a window found with OnFindRecord(`-`) after a TestPart filter in a part with OnAfterGetCurrRecord
    /// (corpus:"TP PF Part Filter Expression"/Periods_FilterThreeDays_FirstNextNextNext `P.agr=5` for three rows). The
    /// measured unlinked part without that trigger is not (`unlinked_part.rs`, corpus PR 2107 NoRowHostNeighbors.al:569,
    /// :666 `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;`): only those two paths land from the view's start.
    pub(super) fn open_read_reads_first_again(&self, st: &St, rows: usize) -> bool {
        rows > 1 && !(st.borrow().landed_from_view_start && !self.declares(st, "onaftergetcurrrecord"))
    }

    /// The step back of the open read of a list that serves its rows from OnNextRecord: OnNextRecord(-1) after the first row
    /// is put back; whether it moved. A window found with OnFindRecord(`-`) after a TestPart filter starts at the first row of
    /// the view and asks nothing (`find_list_part`; :356 `P.next=1` for a view of one row).
    pub(super) fn open_read_steps_back(&mut self, st: &St, moved_open: bool) -> Result<bool, Signal> {
        let from_start = st.borrow().landed_from_view_start;
        let stepped_back = !from_start && self.declares(st, "onnextrecord") && self.nav_next(st, -1)?;
        if !stepped_back && !moved_open && self.find_list_part_filtered(st)? {
            st.borrow_mut().find_window_at_view_start = true;
        }
        Ok(stepped_back)
    }
}

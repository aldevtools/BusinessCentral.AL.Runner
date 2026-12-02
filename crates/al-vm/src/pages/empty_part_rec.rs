//! What Rec of a ListPart that shows no row holds once the part has read its (empty) view: the values its SubPageLink pins
//! (al-runner issue 6924; Base Application page 1178 "Doc. Attachment List Factbox" exits its OpenInDetail action on
//! `Rec."Table ID" = 0`).
//!
//! Measured on BC 27.5 and 28.5 by corpus pull request 1335, pages/parts/EmptyPartRecLink.al (an action of the part reads Rec):
//! a `const(..)`, a `field(..)` and a `filter(..)` of one value put their value on Rec, a `filter(..)` of a range does not
//! (:373 const + field `act=75160/A/0/`, :433 field only `act=0/A/0/`, :448 const only `act=75160//0/`, :463 filter of one
//! value, :478 filter of a range `act=0/A/0/`); in a FactBox and in the content area (:403, :418), on a Card and on a Document
//! host (:558, :573, :588), opened for view or for edit (:388), after GoToRecord of a host opened for view to a row without
//! lines (:509), on the new row of OpenNew (:528 `act=75160//0/`, the host's No. is blank), and again at a second action
//! (:634). The fields outside the link stay blank. The part's OnAfterGetCurrRecord sees the same values
//! (pages/parts/SelectionFilterLinkedPartNoRow.al:153).
//!
//! A SourceTableView on the part and a link on a field outside the key change nothing of that rule, measured on BC 29 by corpus
//! pull request 1844, pages/parts/EmptyPartRecLinkView.al (al-runner issue 10025; served under assumption
//! `empty-part-rec-view-or-non-key-link` until a corpus bump pins it): Rec holds the single values of the part's filters on
//! key fields, from the SubPageLink and from the SourceTableView alike, and a field outside the key stays blank, linked or not
//! (:1530 view and const outside the key `act=A/0/false/`, :1620 const outside the key, :1800 field() outside the key, :1845
//! view const on a key field `act=A/7/false/`, :2025 view filter() of one value, :2070 view range `act=A/0/false/`, :1890 view
//! that only sorts, :1935 every link field outside the key `act=0//`); temporary and stored (:1710), InsertAllowed at its
//! default (:1980), read by a host action through `CurrPage.<part>.Page` (:1560) and on the repro's route, Page.Run after
//! SetTableView and SetRecord behind TestPage.Trap (:2115), after GoToRecord (:2174), on OpenNew (:2192) and on a Document
//! host (:2314); as a FactBox as in the content area (:2344, :2389 `act=A/7/false/`, :2434). A key field named by the view
//! and by the link holds their value when they name the same one (:2479 `act=A/7/false/`) and stays blank when they differ
//! (:2524 `act=A/0/false/`), as `filter_stamps` stamps a field only when its filters in every group name one value.
//!
//! Only those shapes are changed (`card_part_shape`). The part has no PopulateAllFields and no OnNewRecord (trigger or
//! subscriber); its control has no SubPageView and no Provider; every filter is its SubPageLink, or exactly its SourceTableView
//! in filter group 2; a filter outside the key has one value, a view filter on a key field is a const, a filter() of one value
//! or a range, and a key field the view and the link both name has one value in each; the host is a top-level Card or
//! Document page; the part lands as the host opens or after a GoToRecord of a host opened for view. The values are those `stamp_from_filters` puts on a new line (key fields only). A part of a top-level List
//! host outside the cells gets the fields its filters name unknown, and a read of one is refused (al-runner issue 6924: the
//! blank record there was a wrong result on a List host whose part control has UpdatePropagation = Both). Every other part
//! keeps the blank record it had before (`suite/empty_part_rec_link.rs` `empty_list_part_rec_outside_the_measured_shape`).
//!
//! The List host (al-runner issue 6924, comment 6822249976: the reporter's host is a List page) is pinned by
//! tests/al-language/pages/parts/EmptyPartRecLinkList.al in the cells that file measures; its allowlist is
//! `empty_part_rec_list.rs`. There the landing leaves the fields the part's filters name unknown, and Rec holds the values
//! only while a read the cell measured runs: a test Invoke of an action of the part right after the landing, which ends at
//! any other test call on the host or its parts that starts inside it (`Session::reading_empty_list_rec`,
//! `Session::end_read_at_test_call`). Code that the Invoke runs itself (the action body and what it calls) reads the values.
//! The List-host part keeps the shape of probe 1335: no SourceTableView, the link its only filter, every link field in the key.
//! The read is a test call on a control (`reading_empty_list_rec`, called by `dirty_step.rs`) with the landing's facts unchanged
//! (`measured_read`; `PageState::empty_list_landing`, `EmptyListLanding`: the landing's step count, measured reads and store
//! state, which is the store's change counter and `Session::rollbacks`); the landing ends when the part reads its view again and
//! at a page-code call on the part (`end_empty_list_landing`).
//!
//! Entry points: `empty_part_rec` (by `page_first_row_from` and, for a part of a List host, by `filter.rs`);
//! `reading_empty_list_rec`; `Session::host_move_running` (`HostMove`, set in `pageops.rs`).

use super::empty_part_rec_list::ListCell;
use super::parts::LINK_GROUP;
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;
use al_data::TableDef;

impl Session {
    /// Rec of part `st`, which shows no row, is the blank record with the single values of its SubPageLink on it (see the
    /// module). On a top-level List host outside the measured cells, what BC puts on the fields the part's filters name is not
    /// known: each of them holds a `Value::Unknown` whose read is refused, with the first fact that left the cells (al-runner
    /// issue 6924: the blank record was a wrong result there). The other fields are blank, as in every measured cell
    /// (EmptyPartRecLink.al:373 `act=75160/A/0/`, the Line No. outside the link). A part of another host outside the measured
    /// shape keeps the blank record: on a ListPlus host, R6889RealShape.al:1405 (the part's action reads the link field and
    /// falls back to its filter) and TestStandardEmptyPages.Codeunit.al:33 (page 380's AutoFormatExpression reads it) pass
    /// through it on BC.
    pub(super) fn empty_part_rec(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let table_no = rec.borrow().table as usize;
        let fresh = self.initial_fields(table_no);
        rec.borrow_mut().fields = fresh;
        st.borrow_mut().empty_list_landing = None;
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        match self.empty_part_rec_shape(st, &host)? {
            Shape::Measured => self.stamp_from_filters(st, false)?,
            Shape::ListCell(cell) => {
                // The values are on Rec only inside a measured read (`reading_empty_list_rec`).
                unknown_filtered_fields(&rec, OUTSIDE_READ);
                st.borrow_mut().empty_list_landing = Self::part_steps(st).map(|steps| EmptyListLanding {
                    steps: steps.len(),
                    reads: cell.reads,
                    triggers: cell.triggers,
                    store: self.landing_store_state(),
                    reading: false,
                });
                // A part in edit mode (its host opened for edit with CurrPage.Editable true) lands here without running
                // OnAfterGetCurrRecord on its way; a part in view mode ran it already (`land`). On a host with the page triggers of
                // probe 1378 BC runs it once, with the link values on Rec (EmptyPartRecListHostTriggers.al:608 `open | hcur |
                // pcur=76860/A/0 | act=...`, the host opened for edit and editable; :2038 the reporter's form).
                if cell.triggers && st.borrow().mode == PageMode::Edit {
                    self.trigger_cell_curr_record(st)?;
                }
            }
            Shape::Miss(miss) if self.top_list(&host) => {
                let why = format!(
                    "a read of Rec of a part that shows no row, on a field its filters name, on a List host outside the cells \
                     BC was measured in ({miss}): whether BC puts the filter's value on Rec is not pinned"
                );
                unknown_filtered_fields(&rec, &why);
            }
            Shape::Miss(_) => {}
        }
        Ok(())
    }

    /// Runs `f`, the test's call `call` on a control of page `st`. When `st` is a part that landed in a List-host cell
    /// (`empty_part_rec`) and the call is a read the cells measured (`measured_read`), Rec holds the link's single values
    /// while `f` runs (EmptyPartRecLinkList.al, the action reads after each landing); before and after, the fields the part's filters name
    /// are unknown and a read of one is refused. A test call on the host or its parts that starts while `f` runs (from a UI
    /// handler) ends the read first (`end_read_at_test_call`). So host code that a test call runs, a control's source
    /// expression, a trigger outside such a call and any later call cannot read the values; code `f` itself runs can.
    pub(super) fn reading_empty_list_rec<T>(
        &mut self,
        st: &St,
        call: Option<TestCall>,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let Some(landing) = st.borrow().empty_list_landing else {
            return f(self);
        };
        if landing.reading {
            // A call on the part inside its own read (`end_read_at_test_call` ends the read at every test call first).
            self.end_empty_list_landing(st);
            return f(self);
        }
        if !self.measured_read(st, &landing, call) {
            return f(self);
        }
        if let Some(l) = st.borrow_mut().empty_list_landing.as_mut() {
            l.reading = true;
        }
        let mut r = self.link_values_on_rec(st).and_then(|()| f(self));
        // A landing inside `f` withheld the values itself and is not `reading`; a part that read a row holds no landing.
        let still_reading = st.borrow().empty_list_landing.is_some_and(|l| l.reading);
        // On a host with the page triggers of probe 1378 the part runs its OnAfterGetCurrRecord once more after the action, with
        // the link values still on Rec (EmptyPartRecListHostTriggers.al:608 `... | act=76860/A/0/ | pcur=76860/A/0`, :2038).
        if landing.triggers && still_reading && st.borrow().cursor == Cursor::None && r.is_ok() {
            r = self.curr_record_trigger(st).and(r);
        }
        if still_reading && st.borrow().cursor == Cursor::Row {
            st.borrow_mut().empty_list_landing = None;
        } else if still_reading {
            if let Some(l) = st.borrow_mut().empty_list_landing.as_mut() {
                l.reading = false;
            }
            unknown_filtered_fields(&self.page_rec(st), OUTSIDE_READ);
        }
        r
    }

    /// Whether the test's call `call` is a read of Rec the List-host cells measured after `landing` of part `st`
    /// (EmptyPartRecLinkList.al at commit 831ae544). Every fact is required as the cells hold it:
    /// - the call is an Invoke of an action of the part, and every step on the host and its parts since the landing is such an
    ///   Invoke, up to the reads the cell measured (:1800-2031 OpenEdit or OpenView, at most one GoToRecord, then
    ///   `P.Box.ReadRec.Invoke()`; :1370 the same read-only action twice; a read of the part's controls or of its filter is no
    ///   step, `Session::part_steps`);
    /// - the store is as the landing found it (`landing_store_state`), and no call on the host or its parts since the host
    ///   opened has raised (no cell writes, rolls back or fails between the landing and its read; the probe's action only
    ///   appends to a codeunit's text, :630).
    fn measured_read(&self, st: &St, landing: &EmptyListLanding, call: Option<TestCall>) -> bool {
        let read = TestCall::Other(PageMethod::Invoke);
        let (at, last) = (landing.steps, landing.steps + landing.reads);
        let measured_steps = call == Some(read)
            && Self::part_steps(st).is_some_and(|s| {
                s.len() > at && s.len() <= last && s[at..].iter().all(|step| *step == PartStep::Own(read))
            });
        let none_raised = || Self::tree_root(st).0.borrow().tree_calls.iter().all(|c| !c.failed);
        measured_steps && landing.store == self.landing_store_state() && none_raised()
    }

    /// The fields the filters of part `st` name hold what a part that shows no row holds on Rec in the measured shape: the
    /// table's blank value, then the single values of the link (`stamp_from_filters`; see the module).
    fn link_values_on_rec(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let table_no = rec.borrow().table as usize;
        let fresh = self.initial_fields(table_no);
        {
            let mut r = rec.borrow_mut();
            let filtered: Vec<usize> = r.filters.iter().map(|f| f.field).collect();
            for f in filtered {
                r.fields[f] = fresh[f].clone();
            }
        }
        self.stamp_from_filters(st, false)
    }

    /// The part's OnAfterGetCurrRecord and its subscribers run with the link values on Rec (`link_values_on_rec`); after, the
    /// fields its filters name are unknown again, as outside every measured read.
    fn trigger_cell_curr_record(&mut self, st: &St) -> Result<(), Signal> {
        let r = self.link_values_on_rec(st).and_then(|()| self.curr_record_trigger(st));
        unknown_filtered_fields(&self.page_rec(st), OUTSIDE_READ);
        r
    }

    /// The part's OnAfterGetCurrRecord and its subscribers.
    fn curr_record_trigger(&mut self, st: &St) -> Result<(), Signal> {
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None).map(|_| ())
    }

    /// Part `st` reads its view again, or its page code calls a method of the page: the landing of a List-host cell it held is
    /// over. Inside a measured read (`reading_empty_list_rec`) the values leave Rec with it.
    pub(super) fn end_empty_list_landing(&mut self, st: &St) {
        if st.borrow_mut().empty_list_landing.take().is_some_and(|l| l.reading) {
            unknown_filtered_fields(&self.page_rec(st), OUTSIDE_READ);
        }
    }

    /// The test makes call `call` on page `st` (`None`: page code calls a method of the page). A test call on the host or on
    /// any of its parts while a part of that page tree runs a measured read (`reading_empty_list_rec`) ends that part's
    /// landing first: in every List-host cell the read is the only test call running on the page tree (the probe's action
    /// only appends to a codeunit's text, EmptyPartRecLinkList.al:630), so a UI handler of the test that calls the page
    /// again inside the read gets the fields unknown.
    pub(super) fn end_read_at_test_call(&mut self, st: &St, call: Option<TestCall>) {
        if call.is_none() {
            return;
        }
        let mut top = st.clone();
        loop {
            let host = top.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
            let Some(host) = host else { break };
            top = host;
        }
        let reading: Vec<St> = top
            .borrow()
            .parts
            .iter()
            .map(|(_, p)| p.clone())
            .filter(|p| p.borrow().empty_list_landing.is_some_and(|l| l.reading))
            .collect();
        for part in reading {
            self.end_empty_list_landing(&part);
        }
    }

    /// What tells that the store is as a landing found it: the store's own change counter (every write that changes a stored
    /// table moves it, by whatever call) and the count of rollbacks (a rollback takes rows back and does not move the
    /// counter). A write call between two test calls, also one that changes no row or writes a temporary table, already makes
    /// `Session::part_steps` unknown (`note_tree_call`, by the write mark).
    fn landing_store_state(&self) -> (u64, u64) {
        (self.store.change_counter(), self.rollbacks)
    }

    /// Runs `f` (a host's parts reading again) with `host_move_running` set to `m`, and restores it after, on an error too.
    pub(super) fn during_host_move<T>(
        &mut self,
        m: HostMove,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let before = self.host_move_running.replace(m);
        let r = f(self);
        self.host_move_running = before;
        r
    }

    /// The shape of part `st` of `host` (see the module).
    fn empty_part_rec_shape(&mut self, st: &St, host: &St) -> Result<Shape, Signal> {
        let (host_row, host_view) = {
            let h = host.borrow();
            let row = (h.cursor == Cursor::Row && !h.draft) || (h.draft && !h.draft_stored && h.draft_from_open);
            (row, h.mode == PageMode::View)
        };
        if !host_row {
            return Ok(Shape::Miss("the host stands on no stored row"));
        }
        let goto_record = self.host_move_running == Some(HostMove::moved(PageMethod::GoToRecord));
        let card_shape = (self.part_open_running || (goto_record && host_view)) && self.top_card_or_document(host);
        let list_cell = self.list_host_cell(st, host)?;
        if !card_shape && let Err(miss) = list_cell {
            return Ok(Shape::Miss(miss));
        }
        if !(self.has_source(st) && self.has_repeater(st) && self.part_linked(st)) {
            return Ok(Shape::Miss(
                "the part has no source table, no repeater or no SubPageLink",
            ));
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let properties = &engine.program.objects[object].properties;
        let populate_all = properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("PopulateAllFields") && is_true(v));
        if populate_all || self.declares(st, "onnewrecord") || engine.events.is_subscribed(object, "onnewrecordevent") {
            return Ok(Shape::Miss("the part has PopulateAllFields or an OnNewRecord"));
        }
        let view = properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("SourceTableView"))
            .map(|(_, v)| v.clone());
        let Ok(cell) = list_cell else {
            return self.card_part_shape(st, view.as_deref());
        };
        if view.is_some() {
            return Ok(Shape::Miss("the part has a SourceTableView"));
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let r = rec.borrow();
        let measured = r
            .filters
            .iter()
            .all(|f| f.group == LINK_GROUP && table.keys[0].contains(&f.field));
        if !measured {
            return Ok(Shape::Miss(
                "a filter of the part that is not its SubPageLink on a key field",
            ));
        }
        // Every List-host cell that runs links a host value that is not blank (EmptyPartRecLinkList.al: heads A, B, RA..RC;
        // the cell with no host row, :1322, does not run).
        let blank_link = r.filters.iter().any(|f| {
            f.group == LINK_GROUP
                && matches!(&f.expr, FilterExpr::Range(Some(Value::Code(a) | Value::Text(a)), _) if a.is_empty())
        });
        if blank_link {
            return Ok(Shape::Miss("a field link whose host value is blank"));
        }
        Ok(Shape::ListCell(cell))
    }

    /// The shape of part `st` of a top-level Card or Document host (see the module). Probe 1335's shape (no SourceTableView,
    /// every filter the SubPageLink on a key field) is pinned; a SourceTableView or a link filter outside the key runs under
    /// assumption `empty-part-rec-view-or-non-key-link` in the forms corpus PR 1844 measures, and every other filter is a miss.
    fn card_part_shape(&mut self, st: &St, view: Option<&str>) -> Result<Shape, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let view_filters = match view {
            Some(raw) => match self.view_group_filters(&rec, &table, raw)? {
                Some(filters) => Some(filters),
                None => return Ok(Shape::Miss("a SourceTableView with an Enum const or a blank date")),
            },
            None => None,
        };
        let key = &table.keys[0];
        let r = rec.borrow();
        let mut beyond_1335 = view.is_some();
        let named_twice = |field: usize| r.filters.iter().filter(|g| g.field == field).count() > 1;
        for f in &r.filters {
            let in_key = key.contains(&f.field);
            let measured = match f.group {
                // A key field the view and the link both name: one value in each, the same (EmptyPartRecLinkView.al:2479)
                // or another (:2524); a range or another form next to it is no cell.
                _ if in_key && named_twice(f.field) && !single_value(&f.expr) => false,
                LINK_GROUP if in_key => true,
                // :1620 const, :1800 field(), :1935 every link field outside the key.
                LINK_GROUP => single_value(&f.expr),
                // :1845 const and :2025 filter() of one value (stamped), :2070 a range (not stamped); :1530 const outside the key.
                SOURCE_VIEW_GROUP if view_filters.is_some() => {
                    if in_key {
                        matches!(&f.expr, FilterExpr::Eq(_) | FilterExpr::Range(Some(_), Some(_)))
                    } else {
                        single_value(&f.expr)
                    }
                }
                _ => false,
            };
            if !measured {
                return Ok(Shape::Miss(
                    "a filter of the part that is not its SubPageLink or its SourceTableView in a form the probes measure",
                ));
            }
            beyond_1335 |= !in_key;
        }
        if let Some(filters) = &view_filters {
            let in_view: Vec<_> = r
                .filters
                .iter()
                .filter(|f| f.group == SOURCE_VIEW_GROUP)
                .cloned()
                .collect();
            if !crate::records::same_filters(filters, &in_view) {
                return Ok(Shape::Miss(
                    "filter group 2 of the part holds more than its SourceTableView",
                ));
            }
        }
        drop(r);
        if beyond_1335 {
            if !self.part_link_plain(st) {
                return Ok(Shape::Miss("the part control has a SubPageView or a Provider"));
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::EmptyPartRecViewOrNonKeyLink);
        }
        Ok(Shape::Measured)
    }

    /// The filters SourceTableView `raw` of a part over `table` puts in filter group 2 as the page applies it at its open
    /// (`page_open.rs`), built on a copy of `rec`; `None` for a view with an Enum const or a blank date, which the page holds
    /// in other forms and no probe cell has.
    fn view_group_filters(
        &mut self,
        rec: &Rec,
        table: &TableDef,
        raw: &str,
    ) -> Result<Option<Vec<FieldFilter>>, Signal> {
        let source = crate::views::page_source_view(table, &crate::views::property_view(raw.trim()))?;
        if !source.enum_consts.is_empty() || !source.blank_dates.is_empty() {
            return Ok(None);
        }
        let copy: Rec = Rc::new(RefCell::new(rec.borrow().clone()));
        copy.borrow_mut().filters.clear();
        self.set_view_in(&copy, table, &source.view, Some(SOURCE_VIEW_GROUP), false, false, false)?;
        let filters = copy.borrow().filters.clone();
        Ok(Some(filters))
    }

    /// Whether the control that shows part `st` has neither a SubPageView nor a Provider: no probe cell of the part outside
    /// probe 1335's shape has one.
    fn part_link_plain(&self, st: &St) -> bool {
        let Some((host, control)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return false;
        };
        page_of(&self.engine(), &host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| l.view.is_none() && l.provider.is_none())
    }
}

/// The filter group a page's SourceTableView lands in (corpus testpage/TestPageSourceTableView.al:
/// FiltersAreInFilterGroup2WhenOnOpenPageRuns; `page_open.rs`).
const SOURCE_VIEW_GROUP: i32 = 2;

/// Whether `expr` keeps one value: the form of every filter outside the key a probe cell has (a const or a field()).
fn single_value(expr: &FilterExpr) -> bool {
    match expr {
        FilterExpr::Eq(_) => true,
        FilterExpr::Range(Some(a), Some(b)) => ops::compare(a, b).is_ok_and(|o| o.is_eq()),
        _ => false,
    }
}

/// The landing of part at a List-host cell (`Session::empty_part_rec`), with what `Session::measured_read` compares.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EmptyListLanding {
    /// The number of steps on the host and its parts (`Session::part_steps`) up to the landing.
    steps: usize,
    /// The number of reads by an action of the part the landing's cell measured.
    reads: usize,
    /// The host has the page triggers of probe 1378 (`ListCell::triggers`).
    triggers: bool,
    /// The store's state at the landing (`Session::landing_store_state`).
    store: (u64, u64),
    /// A measured read runs: Rec holds the link values (`Session::reading_empty_list_rec`).
    reading: bool,
}

impl EmptyListLanding {
    /// The host has the page triggers of probe 1378.
    pub(super) fn triggers(&self) -> bool {
        self.triggers
    }
}

/// What `empty_part_rec` puts on Rec of a part that shows no row.
enum Shape {
    /// The pinned Card or Document shape: the link's single values.
    Measured,
    /// A List-host cell (`empty_part_rec_list.rs`): the link's single values, only inside the reads the
    /// cell measured (`Session::reading_empty_list_rec`).
    ListCell(ListCell),
    /// Outside both, with the first fact that left them.
    Miss(&'static str),
}

/// The refusal of a read of a List-host cell's link fields outside the reads the cells measured (`Session::measured_read`).
const OUTSIDE_READ: &str = "a read of Rec of a part that shows no row, on a field its filters name, on a List host outside the \
     reads the List-host cells measured (an action of the part the test invokes right after the landing, with no other call, \
     write to the store, rollback or error since): whether BC keeps the filter's value on Rec there is not pinned";

/// The fields the filters of `rec` name hold a `Value::Unknown` whose read is refused with `why`.
fn unknown_filtered_fields(rec: &Rec, why: &str) {
    let why: std::sync::Arc<str> = why.into();
    let mut r = rec.borrow_mut();
    let filtered: Vec<usize> = r.filters.iter().map(|f| f.field).collect();
    for f in filtered {
        r.fields[f] = Value::Unknown(why.clone());
    }
}

//! The landing of a linked part that shows no row while its top-level Card or Document host stands on a stored row: which of
//! the part's triggers run, how often, and what Rec holds after.
//!
//! BC reads a blank line for such a part whatever its page type and whatever mode the host was opened in, with the single
//! values of the part's filters on its key fields: OnNewRecord, then OnAfterGetCurrRecord (corpus:"PG NRP List Temp Tests"
//! `view open`, `edit open`, `goto H2`, `view host action`, `edit host action`; corpus:"PG NRP Card Part Tests" the same for a
//! CardPart). Rec keeps those values and what OnNewRecord wrote, for an action of the part or of the host that reads it
//! (corpus:"PG EPV Tests", corpus:"PG EPR Tests"), and the part's controls stay blank.
//!
//! That corpus file logs each entry once, however often it ran. How often it runs and whether the link value is validated is
//! Assumption::EmptyPartLandingRuns:
//! - once, the value not validated: a host opened for view, a part page that says `Editable = false`, a part in
//!   `area(FactBoxes)`;
//! - else once, the second of the two runs below: a link value the table relation of its field does not find;
//! - else twice, the value validated before the first run, as the first two of the three runs of a part that has a new line
//!   (`land_on_part_open_line`). `Editable = false` on the part control does not count, nor does `CurrPage.Editable(false)`.
//!
//! A ListPart of a host opened for view is not assumed: corpus:"LT DL Tests" pins its one run. Only its xRec is.
//!
//! xRec, under the same entry: the validation and the first OnNewRecord of two runs read the row the part stood on last, over
//! any number of host rows without part rows, else a blank record; the OnNewRecord of one run and of the second run reads a
//! blank record, OnAfterGetCurrRecord the line itself. A landing on a row after it reads the row the part stood on last in
//! OnAfterGetCurrRecord, as before (`PageState::no_row_held`).
//!
//! Over a temporary source the runs are the same and xRec is another one (`blank_runs`).
//!
//! A move of the host from a stored row to a stored row reads a part again only when it changes a link value: under the same
//! entry for a part that landed on no row (`empty_part_keeps_link`), under Assumption::ConstLinkedPartKeepsRowsAtHostMove for
//! every part linked by `const(..)` and `filter(..)` terms only, whose link values never change (`keeps_rows_at_host_move`).
//! Another part on a row reads as before. From BC 29 on, a write to the part's table since its last read makes the move read
//! the part again (`reads_again_after_write`); that read is as before too.
//!
//! Not here, each as before: a part without a SubPageLink, a part in a Provider chain or with a `field(filter(..))` link, another host page type, a host on a new
//! row (`card_part_new_host.rs`) or on no row, and a ListPart that has a new line (`offers_new_line`).
//! Entry points: `Session::leave_empty_landing` and `Session::land_empty_part` (by `page_first_row_from`),
//! `Session::keeps_rows_at_host_move`, `Session::empty_part_keeps_link` and `Session::on_stored_row_of_top_host` (by
//! `parts.rs`).

use super::part_held_row::HeldXRec;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::BufferAssumption;

/// The runs of the blank line of the part.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Runs {
    /// The one run of a part that takes no new line: the link value is not validated, an error of the triggers fails the open.
    Once,
    /// Two runs, the link value validated before the first.
    Twice,
    /// The second of two runs: the link value fails its table relation, which ends the first without an error to the caller.
    Second,
}

impl Session {
    /// Page `st` looks for a first row again: after an empty landing of this module, xRec is the row the part stood on last. A
    /// part that never stood on one reads the link values there, as at its first landing on a row; answers whether it is one.
    pub(super) fn leave_empty_landing(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(mut held) = st.borrow_mut().no_row_held.take() else {
            return Ok(false);
        };
        self.landing_mark_aside(st);
        let never_on_row = self.blank_held_xrec(st, &held.row).is_some();
        // A temporary source reads a blank record there.
        if never_on_row && !self.page_rec(st).borrow().temporary {
            for (pos, value) in self.filter_stamps(st)?.1 {
                held.row[pos] = value;
            }
        }
        self.held_into_xrec(st, &held);
        Ok(never_on_row)
    }

    /// Lands part `st`, which found no row, when it is a part this module owns; answers whether it did. `never_on_row`: what
    /// `leave_empty_landing` answered.
    pub(super) fn land_empty_part(&mut self, st: &St, never_on_row: bool) -> Result<bool, Signal> {
        let Some(runs) = self.empty_part_runs(st)? else {
            if never_on_row {
                // A landing on no row this module does not own, its host on no row for example: the part still never stood on one.
                let table = self.page_rec(st).borrow().table as usize;
                let blank = self.initial_fields(table).into_vec();
                st.borrow_mut().no_row_held = Some(HeldXRec::read(blank));
            }
            return Ok(false);
        };
        let pinned = runs == Runs::Once && st.borrow().mode == PageMode::View && self.has_repeater(st);
        if !pinned && self.observes_empty_landing(st, runs)? {
            assume(Assumption::EmptyPartLandingRuns);
        }
        let pinned_rec = self.link_values_pinned(st)?;
        if never_on_row {
            self.blank_xrec(st);
        }
        let held = self.held_row_on_blank_landing(st)?;
        let ran = self.blank_runs(st, runs, &held, pinned);
        if runs == Runs::Once {
            ran.map_err(|e| if pinned { e } else { self.with_open_error_code(st, e) })?;
        } else {
            match ran {
                // BC drops the error and the open succeeds (probe pull request 2915, `Card_OpenEdit_ErrorInOnNewRecord_OpenSucceeds`).
                Err(Signal::Error(_)) => {
                    return unsupported(
                        "an error raised by OnValidate of the link field, OnNewRecord or OnAfterGetCurrRecord of an editable part that shows no row (what BC runs after it is not modelled)",
                    );
                }
                other => other?,
            }
        }
        st.borrow_mut().no_row_held = Some(held);
        if !pinned_rec {
            self.assume_rec_of_landing(st);
        }
        Ok(true)
    }

    /// The error `e` of the one run of part `st`. Its code is measured for an `Error(text)` in the OnNewRecord of a CardPart in the
    /// content area of a host the test opens with OpenView (probe pull request 2915, `Card_OpenView_ErrorInOnNewRecord_ErrorCode`);
    /// a read of any other one is refused.
    fn with_open_error_code(&self, st: &St, e: Signal) -> Signal {
        let Signal::Error(mut e) = e else {
            return e;
        };
        let host = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)));
        let measured = self.part_open_running
            && e.code == "Dialog"
            && self.own_new_record_failed(st)
            && self.unextended_unsubscribed(st)
            && !self.has_repeater(st)
            && host
                .is_some_and(|(h, c)| h.borrow().test_open_view() && !page_of(&self.engine(), &h).controls[c].factbox);
        e.code = if measured {
            "Dialog:TargetInvocation".into()
        } else {
            al_builtins::native::UNPINNED_ERROR.into()
        };
        Signal::Error(e)
    }

    /// Part `st` has landed: a read of a field on which Rec holds something else than a blank record marks
    /// Assumption::EmptyPartLandingRuns until the part looks for a row again (`leave_empty_landing`).
    fn assume_rec_of_landing(&mut self, st: &St) {
        let rec = self.page_rec(st);
        let blank = self.initial_fields(rec.borrow().table as usize);
        let mut r = rec.borrow_mut();
        let changed = Self::differing_fields(&blank, &r.fields);
        BufferAssumption::mark(&mut r.buffer_assumption, Assumption::EmptyPartLandingRuns, changed);
    }

    /// Takes the mark of `assume_rec_of_landing` off Rec of page `st`: the page is about to look for a row, and a find finds the
    /// same one from the link values as from a blank record.
    pub(in crate::pages) fn landing_mark_aside(&self, st: &St) -> Option<BufferAssumption> {
        let marked = |m: &mut BufferAssumption| m.under == Assumption::EmptyPartLandingRuns;
        self.page_rec(st).borrow_mut().buffer_assumption.take_if(marked)
    }

    fn blank_xrec(&mut self, st: &St) {
        let table = self.page_rec(st).borrow().table as usize;
        let blank = self.initial_fields(table);
        self.set_xrec_fields(st, blank.into_vec());
    }

    /// Whether `host` is a top-level Card or Document that stands on a stored row.
    pub(super) fn on_stored_row_of_top_host(&self, host: &St) -> bool {
        let on_row = {
            let h = host.borrow();
            h.cursor == Cursor::Row && !h.draft
        };
        on_row && self.top_card_or_document(host) && self.has_source(host)
    }

    /// The host of part `child` moves from a stored row to a stored row. What was typed into a part is saved before it reads:
    /// not measured for a part that keeps its rows, so such a part reads.
    fn follows_between_stored_rows(&self, host: &St, child: &St) -> bool {
        let c = child.borrow();
        c.open
            && !c.dirty
            && c.read_on_host_row
            && self.on_stored_row_of_top_host(host)
            && self.has_source(child)
            && self.probed_part(child)
    }

    /// Part `child` landed on no row (`land_empty_part`): a move of `host` that keeps its link values reads it no more
    /// (`sync_part` compares them and calls `empty_part_kept`).
    pub(super) fn empty_part_keeps_link(&mut self, host: &St, child: &St) -> Result<bool, Signal> {
        Ok(child.borrow().no_row_held.is_some()
            && self.follows_between_stored_rows(host, child)
            && !self.reads_again_after_write(child)?)
    }

    /// Whether a host move that keeps the link values of `child` still reads it, because its table was written since its last
    /// read: from BC 29 on (`al_version::host_move_rereads_written_part`). Such a part reads as before.
    fn reads_again_after_write(&mut self, child: &St) -> Result<bool, Signal> {
        let target = self.engine.target.as_ref();
        let major = target.map_or(29, |t| t.bc.major);
        let rereads = al_builtins::assumptions::inherited_in(target, al_version::host_move_rereads_written_part(major));
        Ok(rereads && !self.unwritten_since_link_read(child)?)
    }

    /// Part `child` was left as it is because its link values are the same: assumed for a part that landed on no row.
    pub(super) fn empty_part_kept(&mut self, child: &St) -> Result<(), Signal> {
        if child.borrow().no_row_held.is_some() && self.observes_empty_landing(child, Runs::Once)? {
            assume(Assumption::EmptyPartLandingRuns);
        }
        Ok(())
    }

    /// Whether part `child` of `host`, linked through `link` by no field of the host, keeps what it shows while the host moves.
    /// A GoToKey of a host opened for view: corpus:"PG NRP List Temp Tests"/Rec_LT_L3_V0_A#'goto H2' (no row),
    /// corpus:"PG NRP List Table Tests"/Rec_LR_L7_V0_B#'goto H2' (a row). Every other move and mode is
    /// Assumption::ConstLinkedPartKeepsRowsAtHostMove. `refused_else`: no result is known for a part that does not keep them.
    pub(super) fn keeps_rows_at_host_move(
        &mut self,
        host: &St,
        child: &St,
        link: Option<&ir::PartLink>,
        refused_else: bool,
    ) -> Result<bool, Signal> {
        let reads_no_host_field = link.is_some_and(|l| {
            l.provider.is_none() && !l.entries.is_empty() && l.entries.iter().all(|e| e.host_field().is_none())
        });
        if !reads_no_host_field
            || !self.follows_between_stored_rows(host, child)
            || self.on_temporary_row(child)
            || self.reads_again_after_write(child)?
        {
            return Ok(false);
        }
        let go_to_key = (self.host_move_running).is_some_and(|m| m.method == PageMethod::GoToKey);
        let pinned = go_to_key && host.borrow().mode == PageMode::View;
        if !pinned && (refused_else || self.reading_again_shows(child)?) {
            assume(Assumption::ConstLinkedPartKeepsRowsAtHostMove);
        }
        Ok(true)
    }

    /// Whether a test can tell part `child` that keeps its rows from one that reads them again: the read runs code, finds other
    /// rows or leaves the row the part stands on.
    fn reading_again_shows(&mut self, child: &St) -> Result<bool, Signal> {
        Ok(self.part_runs_code(child)
            || self.no_source_row_runs_code(child)
            || !self.unwritten_since_link_read(child)?
            || self.part_moved_or_off_first_row(child)?)
    }

    /// Whether part `child`, which has a source table, stands on a row of a temporary one: its open already read another xRec
    /// than BC (probe pull request 2915, `ConstTempRow_*`).
    fn on_temporary_row(&self, child: &St) -> bool {
        self.page_rec(child).borrow().temporary && child.borrow().no_row_held.is_none()
    }

    /// How often the blank line of part `st` reads; `None` for a part this module does not own.
    fn empty_part_runs(&mut self, st: &St) -> Result<Option<Runs>, Signal> {
        let Some((host, control)) = (st.borrow().host.as_ref()).and_then(|(h, c)| h.upgrade().map(|h| (h, *c))) else {
            return Ok(None);
        };
        let host_on_row = {
            let h = host.borrow();
            h.cursor == Cursor::Row && !h.draft
        };
        let owned = host_on_row
            && self.top_card_or_document(&host)
            && self.has_source(st)
            && self.part_linked(st)
            && self.probed_part(st)
            && !self.part_in_provider_chain(&host, control);
        if !owned {
            return Ok(None);
        }
        let no_new_line = st.borrow().mode == PageMode::View
            || self.says_editable_false(st)
            || page_of(&self.engine(), &host).controls[control].factbox;
        Ok(Some(if no_new_line {
            Runs::Once
        } else if self.link_value_not_in_relation(st)?.is_some() {
            Runs::Second
        } else {
            Runs::Twice
        }))
    }

    /// The parts probe pull request 2915 measures: a ListPart or CardPart whose link has no `field(filter(..))` term.
    fn probed_part(&self, st: &St) -> bool {
        let (object, host) = {
            let s = st.borrow();
            (s.object as usize, s.host.clone())
        };
        let value_as_filter = host
            .and_then(|(h, c)| h.upgrade().map(|h| (h, c)))
            .is_some_and(|(h, control)| {
                let engine = self.engine();
                let link = &page_of(&engine, &h).controls[control].part_link;
                (link.iter().flat_map(|l| &l.entries)).any(|e| matches!(e, ir::LinkEntry::FieldFilter(..)))
            });
        !value_as_filter
            && matches!(
                self.engine.object_facts[object].page_type_lower(),
                "listpart" | "cardpart"
            )
    }

    /// Whether code can tell how often the blank line of part `st` read: a trigger or subscriber of the two events, or, when
    /// the link value is validated, code on a field it is put on.
    fn observes_empty_landing(&mut self, st: &St, runs: Runs) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let page_code = ["onnewrecord", "onaftergetcurrrecord"].iter().any(|t| {
            self.declares_or_ext_declares(st, t) || self.engine().events.is_subscribed(object, &format!("{t}event"))
        });
        if page_code || runs != Runs::Twice {
            return Ok(page_code);
        }
        let stamped = self.filter_stamps(st)?.1;
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for (pos, _) in stamped {
            if self.validate_code_on(&table, pos)? {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The runs of the blank line, each from a fresh record with the link values. The link values are validated before the first
    /// of two runs only; the rest of a landing whose validation failed is run there (`stamp_from_filters_seen_as`).
    ///
    /// What xRec holds (`held`: the row the part stood on last):
    /// - over a stored source, `held` in the validation and the OnNewRecord of the first of two runs, a blank record in every
    ///   other OnNewRecord, the line itself in OnAfterGetCurrRecord;
    /// - over a temporary source, `held` in the validation, the row the part's OnOpenPage left on Rec in every OnNewRecord, a
    ///   blank record in OnAfterGetCurrRecord (probe pull request 2915, `*Temp_*`, `*TempRow_*`, `*TempRows_*`).
    fn blank_runs(&mut self, st: &St, runs: Runs, held: &HeldXRec, pinned: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let (table, temporary) = {
            let r = rec.borrow();
            (r.table as usize, r.temporary)
        };
        let blank = self.initial_fields(table).into_vec();
        let left = st.borrow().temporary_open_row.clone().unwrap_or_else(|| blank.clone());
        for run in 0..if runs == Runs::Twice { 2 } else { 1 } {
            let validates = runs == Runs::Twice && run == 0;
            let fresh = self.initial_fields(table);
            rec.borrow_mut().fields = fresh;
            if validates {
                self.stamp_from_filters_seen_as(st, held.row.clone(), true)?;
                if st.borrow().link_validate_failed {
                    return Ok(());
                }
            } else {
                self.stamp_from_filters(st, false)?;
            }
            let before = match (temporary, validates) {
                (true, _) => &left,
                (false, true) => &held.row,
                (false, false) => &blank,
            };
            self.xrec_of_landing(st, before.clone(), pinned);
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            let after = if temporary {
                blank.clone()
            } else {
                rec.borrow().fields.to_vec()
            };
            self.xrec_of_landing(st, after, pinned);
            if pinned {
                // As before; for every other landing the caller evaluates the expressions once, after the runs.
                self.populate_expressions(st)?;
            }
            self.curr_record_trigger(st)?;
        }
        Ok(())
    }

    /// xRec holds `row`. `marked`: a read of a field this changes marks Assumption::EmptyPartLandingRuns (`xrec_measured` ends
    /// it).
    fn xrec_of_landing(&mut self, st: &St, row: Vec<Value>, marked: bool) {
        let changed = Self::differing_fields(&self.page_xrec_fields(st), &row);
        self.set_xrec_fields(st, row);
        if marked && let Some(x) = self.page_xrec_record(st) {
            BufferAssumption::mark(
                &mut x.borrow_mut().buffer_assumption,
                Assumption::EmptyPartLandingRuns,
                changed,
            );
        }
    }
}

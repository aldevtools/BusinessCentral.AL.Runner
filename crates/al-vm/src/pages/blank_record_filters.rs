//! The blank record of a List or ListPlus without the new-row line, opened over an empty view that has filters (al-runner issue
//! 12826, corpus PR 3217 tests/al-language/pages/blank-record-key-filter; assumption `blank-record-key-filter`).
//! `blank_record.rs` owns the count of landings and calls in here through `lands_by_filters` and `land_filtered_record`.
//!
//! The one rule: `blank_record_stamps` names the values (single-value filters on Normal key fields, with PopulateAllFields on
//! every Normal field, never from filter group -1). All of them go on Rec, then each is validated in primary key order with a
//! blank xRec, then OnNewRecord and OnAfterGetCurrRecord run (`land_on_new_line_staged` with `StampXRec::BlankRecord`).
//! The first error ends the landing and `end_filtered_landing` says what it does to the open.
use super::blank_record::{Cause, NoRow};
use super::open::{Landing, StampXRec};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::FieldClass;

impl Session {
    /// Whether the landing at the open follows the rule of this module. `measured` is `blank_row_measured`: with filters on Integer
    /// fields only, `blank-record-landing` lands the page, and only a landing whose stamps run code, or that main refused because it
    /// validated a FlowField or a FlowFilter, comes here.
    pub(super) fn lands_by_filters(&mut self, st: &St, measured: bool) -> Result<bool, Signal> {
        if !self.has_source(st) {
            return Ok(false);
        }
        if !measured {
            return Ok(self.blank_row_shape(st, |f| {
                matches!(f.ty, RtType::Code(_) | RtType::Integer | RtType::Boolean)
                    || (f.flow_filter && f.ty == RtType::Date)
            }));
        }
        let (_, on_main) = self.filter_stamps(st)?;
        let (_, on_bc) = self.blank_record_stamps(st)?;
        if on_main.len() != on_bc.len() {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for (pos, _) in &on_bc {
            if self.validation_code(&table, *pos)? != (false, false) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The values the blank record takes from the filters of page `st`, and whether the page sets PopulateAllFields. Left out next
    /// to `filter_stamps`: filter group -1, a FlowField, a FlowFilter, and a field with a SetFilter text range of two equal ends
    /// (not measured here, so main's blank value stays).
    pub(in crate::pages) fn blank_record_stamps(&mut self, st: &St) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let counted = self.page_rec(st).borrow().working_copy();
        let typed: Vec<usize> = counted
            .filters
            .iter()
            .filter(|f| f.equal_ends == Some(al_builtins::filter::EqualEnds::Text))
            .map(|f| f.field)
            .collect();
        let counted = Rc::new(RefCell::new(counted));
        counted
            .borrow_mut()
            .filters
            .retain(|f| f.group != al_builtins::filter::OR_GROUP);
        let (populate_all, mut stamps) = self.filter_stamps_on(st, &counted)?;
        let table = counted.borrow().table as usize;
        let facts = &self.engine.field_facts[table];
        stamps.retain(|(pos, _)| facts[*pos].class == FieldClass::Normal && !typed.contains(pos));
        Ok((populate_all, stamps))
    }

    /// The landing. `true`: OnNewRecord's error is held as `blank-record-landing` holds it (`measured`, `NoRow::Held`). An error this
    /// module holds leaves the quiet blank record, values included, so every later call of the test runs as without an error.
    pub(super) fn land_filtered_record(&mut self, st: &St, measured: bool) -> Result<bool, Signal> {
        self.pages.failed_trigger = None;
        let before = self.page_rec(st).borrow().fields.clone();
        let landed = self.land_on_new_line_staged(st, StampXRec::BlankRecord);
        // Flagged only where main's answer differs: code ran, or Rec holds other values than it did.
        if measured
            || !matches!(landed, Ok(Landing::Done))
            || self.landing_dispatches_a_body(st)
            || !Self::same_values(&before, &self.page_rec(st).borrow().fields)
        {
            assume(Assumption::BlankRecordKeyFilter);
        }
        match landed {
            Ok(Landing::Done) => Ok(false),
            Ok(Landing::NewRecordFailed(e)) if measured => self.hold_or_abort(st, Cause::Open, true, e),
            Ok(Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) | Landing::StampFailed(e))
            | Err(Signal::Error(e)) => self.end_filtered_landing(st, *e).map(|()| false),
            Err(other) => Err(other),
        }
    }

    /// What an error `e` raised anywhere in the landing does to the open: a key field's OnValidate, table extension or relation,
    /// OnNewRecord, OnAfterGetCurrRecord or a subscriber (corpus PR 3217, five raise points on five routes).
    /// - `Dialog` and `DB:RecordNotFound`: held. The open succeeds and the error is the last error.
    /// - Every other code ends the open and no close trigger runs. `TestField` and the platform's own `AL:` errors become a FormAbort:
    ///   RunModal keeps the text, every other route says `Page <name> has to close.`. The rest leave as they were raised.
    fn end_filtered_landing(&mut self, st: &St, mut e: al_builtins::native::AlError) -> Result<(), Signal> {
        let (object, run_modal) = {
            let s = st.borrow();
            (s.object as usize, s.modal && s.page_run.is_none())
        };
        match e.code.as_str() {
            "Dialog" => {
                e.code = "Dialog:TargetInvocation".into();
                return self.hold_error(e);
            }
            "DB:RecordNotFound" => return self.hold_error(e),
            "TestField" | "AL:DivideByZero" if run_modal => e.code = "ClientPageAbort:FormAbort".into(),
            "TestField" | "AL:DivideByZero" => {
                let class = e.code.split(':').next().unwrap_or_default().to_string();
                let mut abort = self.page_close_for_permission(object);
                if let Signal::Error(a) = &mut abort {
                    a.code = format!("FormAbort:{class}");
                }
                self.mark_closed(st);
                return Err(abort);
            }
            _ => {}
        }
        self.mark_closed(st);
        Err(Signal::Error(Box::new(e)))
    }

    /// GoToKey of the test. On a list that shows its quiet blank record, a page without a landing trigger, it answers No and reads
    /// nothing, also for a row the test stored since the open (corpus PR 3217 NoTriggerPageGoToKeyAfterLaterRow, with no filter
    /// too). Rows the view held when the test's last field or action call ended keep the normal search, as `first_on_no_row` does.
    pub(super) fn test_go_to_key(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        let blank = {
            let s = st.borrow();
            s.no_row() == NoRow::Blank && !s.blank_view_filled() && s.host.is_none()
        };
        if !blank || !self.is_list(st) || self.landing_dispatches_a_body(st) || self.view_row_count(st)? == 0 {
            return self.page_go_to_key_captions(st, key);
        }
        self.go_to_key_value_count(st, key.len())?;
        assume(Assumption::BlankRecordKeyFilter);
        Self::go_to_key_answer(false, self.pages.result_used)
    }
}

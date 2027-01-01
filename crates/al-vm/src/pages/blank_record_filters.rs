//! The blank record of a List or ListPlus without the new-row line, opened over an empty view that has filters (al-runner issue
//! 12826, corpus PR 3217 and corpus PR 3239 tests/al-language/pages/blank-record-key-filter; assumption `blank-record-key-filter`).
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
use al_builtins::native::{AlError, RelationShape, UNPINNED_ERROR};
use al_ir::FieldClass;

/// What the code of an error in the landing does to the open (corpus PR 3239 ErrorCodesUnderRunModal, ErrorCodesUnderPageRun,
/// ErrorCodesOnATrappedPage).
#[derive(Debug, PartialEq)]
enum AtOpen {
    Held,
    /// A FormAbort: RunModal keeps the text, every other route says `Page <name> has to close.`.
    PageAbort,
    /// The open raises the error, `:TargetInvocation` after the first part of its code.
    Wrapped,
    /// The open raises the error as it is.
    Raised,
    NotMeasured,
}

fn at_open(e: &AlError) -> AtOpen {
    match e.code.as_str() {
        "Dialog"
        | "DB:RecordNotFound"
        | "DB:PrimRecordNotFound"
        | "DB:NothingInsideFilter"
        | "DB:TableIsEmpty"
        | "DB:NotIntervalFilter"
        | "DB:NoFilter" => AtOpen::Held,
        "TestField" | "AL:DivideByZero" | "AL:Overflow" | "AL:MetadataNotFound" => AtOpen::PageAbort,
        "Evaluate"
        | "IndexOutOfBounds"
        | "StringLengthExceeded"
        | "KeyNotFound"
        | "ArgumentOutOfRange"
        | "InvalidJsonData"
        | "OutsidePermittedRange"
        | "Filter:CSide"
        | "MissingUIHandler"
        | "RecordNotOpened"
        | "FieldNotFound" => AtOpen::Wrapped,
        "NCLCSRTS:TableErrorStr" | "DB:RecordExists" | "DB:BadSearchMethod" => AtOpen::Raised,
        _ => AtOpen::NotMeasured,
    }
}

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
        Ok(on_main.len() != on_bc.len() || self.stamps_run(st)? != (false, false))
    }

    /// Whether validating the values of `blank_record_stamps` runs AL code (an OnValidate, a table extension's validate
    /// trigger, a subscriber), and whether it checks a table relation.
    fn stamps_run(&mut self, st: &St) -> Result<(bool, bool), Signal> {
        let (_, stamps) = self.blank_record_stamps(st)?;
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let mut runs = (false, false);
        for (pos, _) in &stamps {
            let (on_validate, relation, extra) = self.validation_code(&table, *pos)?;
            runs = (runs.0 || on_validate || extra, runs.1 || relation);
        }
        Ok(runs)
    }

    /// Whether `blank-record-landing`'s own landing puts the same values on Rec as this module's and validates at most one,
    /// so the two landings differ only when an error ends them (one value: no order to see, xRec blank in both).
    fn stamps_as_main(&mut self, st: &St) -> Result<bool, Signal> {
        let (_, on_main) = self.filter_stamps(st)?;
        let (_, on_bc) = self.blank_record_stamps(st)?;
        Ok(on_bc.len() <= 1
            && on_main.len() == on_bc.len()
            && on_main
                .iter()
                .zip(&on_bc)
                .all(|(a, b)| a.0 == b.0 && Self::same_values(std::slice::from_ref(&a.1), std::slice::from_ref(&b.1))))
    }

    /// Whether no code of the page can read its Rec: no trigger of the page, a control or an extension of it, no expression
    /// behind a control or its properties, no subscriber to an event of any of them.
    fn page_has_no_code(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.triggers.is_empty()
            && page.ext_triggers.is_empty()
            && page.controls.iter().all(|c| {
                c.triggers.is_empty()
                    && c.ext_triggers.is_empty()
                    && !matches!(c.binding, ir::Binding::Expr(_))
                    && c.props.iter().all(|(_, v)| matches!(v, ir::PropVal::Lit(_)))
            })
            && std::iter::once(&object)
                .chain(&page.extensions)
                .all(|&o| !engine.events.any_subscriber_of(o))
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
        let rec = self.page_rec(st);
        let before = rec.borrow().fields.clone();
        let blank_before = Self::same_values(&before, &self.initial_fields(rec.borrow().table as usize));
        // A pass is flagged only where this landing can differ from main's. `measured`: main lands too, so only other values,
        // more than one value or an error make a difference. Else main runs nothing: AL code of the landing, or values that
        // AL code can read.
        let as_main = measured && self.stamps_as_main(st)?;
        let (own_code, relation) = self.stamps_run(st)?;
        let code_ran = own_code || self.landing_dispatches_a_body(st);
        let landed = self.land_on_new_line_staged(st, StampXRec::BlankRecord);
        let held = match landed {
            Ok(Landing::Done) => {
                let filled = !Self::same_values(&before, &rec.borrow().fields);
                let unseen = if measured {
                    as_main
                } else {
                    !code_ran && !relation && !(filled && !self.page_has_no_code(st))
                };
                if !unseen {
                    assume(Assumption::BlankRecordKeyFilter);
                } else if !measured {
                    // Nothing of the page can read the values, so the test keeps main's Rec.
                    rec.borrow_mut().fields = before.clone();
                }
                false
            }
            Ok(Landing::NewRecordFailed(e)) if measured => {
                if !as_main {
                    assume(Assumption::BlankRecordKeyFilter);
                }
                self.hold_or_abort(st, Cause::Open, true, e)?
            }
            Ok(Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) | Landing::StampFailed(e))
            | Err(Signal::Error(e)) => {
                let ended = self.end_filtered_landing(st, *e);
                // Main's answer: the page opens on a blank record and no error is seen. It differs only where AL code ran.
                let as_on_main = matches!(ended, Ok(false));
                if !as_on_main || code_ran {
                    assume(Assumption::BlankRecordKeyFilter);
                }
                if as_on_main {
                    rec.borrow_mut().fields = before.clone();
                }
                ended?;
                false
            }
            Err(other) => return Err(other),
        };
        // `page_get_record` hands back main's blank record, not the values this landing put on it (unmeasured there).
        let now = rec.borrow().fields.clone();
        if !measured && blank_before && !Self::same_values(&before, &now) {
            st.borrow_mut().blank_filled_rec = Some(now.to_vec());
        }
        Ok(held)
    }

    /// What an error `e` raised anywhere in the landing does to the open: a key field's OnValidate, table extension or relation,
    /// OnNewRecord, OnAfterGetCurrRecord or a subscriber (corpus PR 3217, five raise points on five routes; its error codes:
    /// `at_open`). `Ok(true)`: held, the open succeeds and the error is the last error. `Err`: the open ends and no close trigger
    /// runs. `Ok(false)`: not measured.
    fn end_filtered_landing(&mut self, st: &St, mut e: AlError) -> Result<bool, Signal> {
        let (object, run_modal) = {
            let s = st.borrow();
            (s.object as usize, s.modal && s.page_run.is_none())
        };
        // The one missed relation whose code is measured here and nowhere else (corpus PR 3239 RelationMissIsHeld, the if() arm). Any other
        // missed relation without a pinned code is not measured.
        if e.code == UNPINNED_ERROR && e.raised_by.relation == Some(RelationShape::IfArmByOneKeyConst) {
            e.code = "DB:NothingInsideFilter".into();
        }
        let class = e.code.split(':').next().unwrap_or_default().to_string();
        match at_open(&e) {
            AtOpen::Held => {
                if class == "Dialog" {
                    e.code = "Dialog:TargetInvocation".into();
                }
                return self.hold_error(e).map(|()| true);
            }
            // Under RunModal BC gives this one a long text of its own, which is not pinned.
            AtOpen::PageAbort if run_modal && e.code == "AL:MetadataNotFound" => return Ok(false),
            AtOpen::PageAbort if run_modal => e.code = "ClientPageAbort:FormAbort".into(),
            AtOpen::PageAbort => {
                let Some(shown) = self.name_of_closed_page(object) else {
                    return Ok(false);
                };
                e = AlError {
                    message: format!("Page {shown} has to close."),
                    code: format!("FormAbort:{class}"),
                    ..Default::default()
                };
            }
            AtOpen::Wrapped => e.code = format!("{class}:TargetInvocation"),
            AtOpen::Raised => {}
            AtOpen::NotMeasured => return Ok(false),
        }
        self.mark_closed(st);
        Err(Signal::Error(Box::new(e)))
    }

    /// The name in `Page <name> has to close.`: the Caption, else the ENU text of CaptionML, else the page's name (corpus PR 3239
    /// CaptionMLNamesThePageThatHasToClose). `None`: a page with a caption in another language than ENU, not measured.
    fn name_of_closed_page(&self, object: usize) -> Option<String> {
        let page = &self.engine.program.objects[object];
        let prop = |name: &str| {
            let found = page.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case(name));
            found.map(|(_, v)| v.as_str())
        };
        let (caption, ml) = (prop("Caption"), prop("CaptionML"));
        if (caption.is_some() || ml.is_some()) && al_builtins::format::FormatCtx::language(self) != 1033 {
            return None;
        }
        let shown = match (caption, ml) {
            (Some(c), _) => Some(unquote(c)),
            (None, Some(ml)) => crate::platform::objects::ml_entry(ml, "ENU").ok()?,
            (None, None) => None,
        };
        Some(shown.unwrap_or_else(|| page.name.clone()))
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

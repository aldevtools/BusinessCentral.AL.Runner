//! The blank record of a List, Worksheet or ListPlus without the new-row line, opened for edit over an empty view (al-runner issue
//! 12826, corpus PR 3217 and corpus PR 3239 tests/al-language/pages/blank-record-key-filter; assumption `blank-record-key-filter`).
//! `blank_record.rs` owns the count of landings and calls in here through `lands_by_filters` and `land_filtered_record`.
//!
//! The one rule: `blank_record_stamps` names the values (single-value filters on Normal key fields, with PopulateAllFields on
//! every Normal field, never from filter group -1). All of them go on Rec, then each is validated in primary key order with a
//! blank xRec, then OnNewRecord and OnAfterGetCurrRecord run (`land_on_new_line_staged` with `StampXRec::BlankRecord`).
//! The first error ends the landing and `end_filtered_landing` says what it does to the open.
use super::blank_record::Cause;
use super::open::{Landing, StampXRec};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::{AlError, RelationShape, UNPINNED_ERROR};
use al_ir::FieldClass;

/// The values a landing gave the blank record (`PageState::blank_filled_rec`), for `Page.GetRecord` after the page closed.
#[derive(Clone, Debug)]
pub(in crate::pages) struct LandedValues {
    pub values: Vec<Value>,
    /// The Rec holds them. `false`: nothing of the page can read them, so the Rec was left as main leaves it, blank.
    pub on_rec: bool,
    /// Main landed here too, so main read a Rec that is not blank.
    pub main_lands: bool,
}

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
        | "DateInvalid"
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
        | "FieldNotFound"
        | "InvalidStringFormat"
        | "Conversion"
        | "Xml:Xml" => AtOpen::Wrapped,
        "NCLCSRTS:TableErrorStr" | "DB:RecordExists" | "DB:BadSearchMethod" | "DB:Ok" => AtOpen::Raised,
        _ => AtOpen::NotMeasured,
    }
}

/// The value a filter names twice, `7|7` or `>=7&<=7`, on an Integer or Code field: BC takes it for that one value.
fn one_value_twice(filter: &FilterExpr) -> Option<Value> {
    let (a, b) = match filter {
        FilterExpr::Or(parts) => match parts.as_slice() {
            [FilterExpr::Eq(a), FilterExpr::Eq(b)] => (a, b),
            _ => return None,
        },
        FilterExpr::And(parts) => match parts.as_slice() {
            [FilterExpr::Ge(a), FilterExpr::Le(b)] => (a, b),
            _ => return None,
        },
        _ => return None,
    };
    (matches!(a, Value::Integer(_) | Value::Code(_)) && a.identical(b)).then(|| a.clone())
}

impl Session {
    /// Whether the landing at the open follows the rule of this module. `measured` is `blank_row_measured` (no filter, or filters
    /// on Integer fields only).
    pub(super) fn lands_by_filters(&self, st: &St, measured: bool) -> bool {
        self.has_source(st)
            && (measured
                || self.blank_row_shape(st, |f| {
                    matches!(f.ty, RtType::Code(_) | RtType::Integer | RtType::Boolean)
                        || (f.flow_filter && f.ty == RtType::Date)
                }))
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
    /// behind a control or its properties, no procedure the opener can call, no subscriber to an event of any of them.
    fn page_has_no_code(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let no_routines = |o: usize| engine.program.objects[o].routines.is_empty();
        no_routines(object)
            && page.extensions.iter().all(|&o| no_routines(o))
            && page.triggers.is_empty()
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
    /// to `filter_stamps`: filter group -1, a FlowField, a FlowFilter, and a field with a SetFilter range of two equal ends, as text
    /// or by placeholders (`7..7`, `%1..%2`: BC leaves the field blank). `7|7` and `>=7&<=7` name their value.
    pub(in crate::pages) fn blank_record_stamps(&mut self, st: &St) -> Result<(bool, Vec<(usize, Value)>), Signal> {
        let mut counted = self.page_rec(st).borrow().working_copy();
        let typed: Vec<usize> = counted
            .filters
            .iter()
            .filter(|f| f.equal_ends.is_some())
            .map(|f| f.field)
            .collect();
        counted.filters.retain(|f| f.group != al_builtins::filter::OR_GROUP);
        for f in counted.filters.iter_mut() {
            if let Some(v) = one_value_twice(&f.expr) {
                f.expr = FilterExpr::Eq(v);
            }
        }
        let counted = Rc::new(RefCell::new(counted));
        let (populate_all, mut stamps) = self.filter_stamps_on(st, &counted)?;
        let table = counted.borrow().table as usize;
        let facts = &self.engine.field_facts[table];
        stamps.retain(|(pos, _)| facts[*pos].class == FieldClass::Normal && !typed.contains(pos));
        Ok((populate_all, stamps))
    }

    /// The landing. `true`: OnNewRecord's error is held as `blank-record-landing` holds it (`measured`, `NoRow::Held`). An error this
    /// module holds leaves the quiet blank record, values included, so every later call of the test runs as without an error.
    /// `main_lands`: main landed here too, so an error no cell measures keeps its refusal.
    pub(super) fn land_filtered_record(&mut self, st: &St, measured: bool, main_lands: bool) -> Result<bool, Signal> {
        self.pages.failed_trigger = None;
        let rec = self.page_rec(st);
        let before = rec.borrow().fields.clone();
        let blank_before = Self::same_values(&before, &self.initial_fields(rec.borrow().table as usize));
        // A pass is flagged only where this landing can differ from main's. `main_lands`: only other values, more than one
        // value, code of a validation (main gave it the new value as xRec, BC a blank one) or an error make a difference. Else
        // main runs nothing: AL code of the landing, or values that AL code can read.
        let (own_code, relation) = self.stamps_run(st)?;
        let as_main = main_lands && !own_code && self.stamps_as_main(st)?;
        let code_ran = own_code || self.landing_dispatches_a_body(st);
        let landed = self.land_on_new_line_staged(st, StampXRec::BlankRecord);
        let mut unread = None;
        let held = match landed {
            Ok(Landing::Done) => {
                let filled = !Self::same_values(&before, &rec.borrow().fields);
                let unseen = if main_lands {
                    as_main
                } else {
                    !code_ran && !relation && !(filled && !self.page_has_no_code(st))
                };
                if !unseen {
                    assume(Assumption::BlankRecordKeyFilter);
                } else if !main_lands {
                    // Nothing of the page can read the values, so the test keeps main's Rec; only GetRecord gives them.
                    unread = Some(std::mem::replace(&mut rec.borrow_mut().fields, before.clone()));
                }
                false
            }
            Ok(Landing::NewRecordFailed(e)) if measured => {
                // `new-record-error-held` and `new-record-abort` answer first; what they refuse follows the codes of this module. An
                // own Dialog they refuse is no error code's doing (`hold_error`), so that refusal stays.
                let own_dialog = e.code == "Dialog" && self.own_new_record_failed(st);
                match self.hold_or_abort(st, Cause::Open, true, e.clone()) {
                    Err(Signal::Unsupported(_)) if !own_dialog => {
                        self.end_with_landing_error(st, *e, main_lands, code_ran)?;
                        false
                    }
                    answer => {
                        if !as_main {
                            assume(Assumption::BlankRecordKeyFilter);
                        }
                        answer?
                    }
                }
            }
            Ok(Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) | Landing::StampFailed(e))
            | Err(Signal::Error(e)) => {
                if !self.end_with_landing_error(st, *e, main_lands, code_ran)? {
                    rec.borrow_mut().fields = before.clone();
                }
                false
            }
            Err(other) => return Err(other),
        };
        let on_rec = unread.is_none();
        let values = unread.unwrap_or_else(|| rec.borrow().fields.clone());
        if blank_before && !Self::same_values(&before, &values) {
            st.borrow_mut().blank_filled_rec = Some(LandedValues {
                values: values.to_vec(),
                on_rec,
                main_lands,
            });
        }
        Ok(held)
    }

    /// `end_filtered_landing`, and main's answer for an error it does not measure: where main landed too (`main_lands`) the
    /// refusal of an error at that landing; else `Ok(false)`, the page opens on main's blank record and no error is seen.
    fn end_with_landing_error(
        &mut self,
        st: &St,
        e: AlError,
        main_lands: bool,
        code_ran: bool,
    ) -> Result<bool, Signal> {
        let ended = self.end_filtered_landing(st, e.clone());
        if matches!(ended, Ok(false)) && main_lands {
            return Self::refuse_empty_view_landing_error(Err(Signal::Error(Box::new(e)))).map(|()| false);
        }
        if !matches!(ended, Ok(false)) || code_ran {
            assume(Assumption::BlankRecordKeyFilter);
        }
        ended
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
        // The one missed relation whose code is measured here and nowhere else (corpus PR 3239 RelationMissIsHeld). Any other
        // missed relation without a pinned code is not measured.
        if e.code == UNPINNED_ERROR && e.raised_by.relation == Some(RelationShape::KeyPartlyNamedByConst) {
            e.code = "DB:NothingInsideFilter".into();
        }
        let class = e.code.split(':').next().unwrap_or_default().to_string();
        match at_open(&e) {
            AtOpen::Held => {
                if matches!(class.as_str(), "Dialog" | "DateInvalid") {
                    e.code = format!("{class}:TargetInvocation");
                }
                return self.hold_error(e).map(|()| true);
            }
            // Under RunModal BC gives this one a long text of its own, which is not pinned.
            AtOpen::PageAbort if run_modal && e.code == "AL:MetadataNotFound" => return Ok(false),
            AtOpen::PageAbort if run_modal => e.code = "ClientPageAbort:FormAbort".into(),
            // BC answers by the form of the call; the other forms keep main's answer.
            AtOpen::PageAbort => match self.open_below_asserterror() {
                None => return Ok(false),
                // The open is the asserterror statement itself: the error's own text (corpus PR 3239 OpenEditDirectPageEnds).
                Some(false) => e.code = format!("{class}:TargetInvocation"),
                Some(true) => {
                    let Some(shown) = self.name_of_closed_page(object) else {
                        return Ok(false);
                    };
                    e = AlError {
                        message: format!("Page {shown} has to close."),
                        code: format!("FormAbort:{class}"),
                        ..Default::default()
                    };
                }
            },
            AtOpen::Wrapped => e.code = format!("{class}:TargetInvocation"),
            AtOpen::Raised => {}
            AtOpen::NotMeasured => return Ok(false),
        }
        self.mark_closed(st);
        // This is the error the test sees: `open_row_error` must not word it again for the trigger that raised it.
        self.pages.failed_trigger = None;
        Err(Signal::Error(Box::new(e)))
    }

    /// Where the open sits under the innermost `asserterror`: `Some(true)` in a procedure its body called, where `Page <name> has
    /// to close.` is measured (corpus PR 3239 ErrorCodesUnderPageRun, ErrorCodesOnATrappedPage); `Some(false)` the open is the
    /// statement itself. `None`, not measured: no `asserterror`, or a TryFunction or a guarded `Codeunit.Run` is running.
    fn open_below_asserterror(&self) -> Option<bool> {
        let guarded = self.tx.try_depth != 0 || !self.tx.guarded_runs.is_empty();
        let asserted = self.tx.assert_frames.last().filter(|_| !guarded)?;
        Some(*asserted < self.call_stack.len())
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

    /// GoToKey of the test. On a list-like page that shows the blank record of its measured landing (`blank_go_to_key_no`), it
    /// answers No and reads nothing, also for a row the test stored since (corpus PR 3217 NoTriggerPageGoToKeyAfterLaterRow,
    /// with no filter and after a test filter too). A key no row of the view has takes main's path, which answers No as well.
    pub(super) fn test_go_to_key(&mut self, st: &St, key: &mut [Value]) -> Result<Value, Signal> {
        if !st.borrow().blank_go_to_key_no() || !self.view_has_key(st, key)? {
            return self.page_go_to_key_captions(st, key);
        }
        self.go_to_key_value_count(st, key.len())?;
        assume(Assumption::BlankRecordKeyFilter);
        Self::go_to_key_answer(false, self.pages.result_used)
    }

    /// Whether the view of page `st` holds a row with the primary key `key`; a value that is none of its field's type names no row.
    fn view_has_key(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let pk = &table.keys[0];
        if key.len() != pk.len() {
            return Ok(false);
        }
        let want: Result<Vec<Value>, Signal> = pk
            .iter()
            .zip(key)
            .map(|(&f, v)| ops::convert(v.clone(), &table.fields[f].ty))
            .collect();
        let Ok(want) = want else {
            return Ok(false);
        };
        let rows = self.view_rows(&rec, usize::MAX)?;
        Ok(rows.iter().any(|row| Self::same_key(&table.primary_key(row), &want)))
    }
}

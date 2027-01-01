//! The page's xRec while a TestPage SetValue validates a control bound to a field of Rec, and after it (al-runner issue 7403).
//!
//! One validation step is the table's validation, the page's OnBeforeValidate triggers, the control's OnValidate and the page
//! extensions' OnAfterValidate. Real BC, on the pinned pages:
//! - Every page trigger of the step sees one xRec, taken when the step starts: Rec as it was before the new value when the value
//!   changes the field, else the xRec the page held. A `CurrPage.Update()`, `Update(true)` or `SaveRecord()` inside the step
//!   stores the row but leaves that xRec as it is, so a page extension's OnAfterValidate sees the same xRec as the base OnValidate
//!   (corpus:"LT K12 Upd XRec Tests", list and card, F0-F5; corpus:"PAG XRec Part Tests"/Part_StoredLine_F1, corpus:"PAG XRec Part Tests"/Part_StoredLine_F2, corpus:"PAG XRec Part Tests"/Part_StoredLine_F3, corpus:"PAG XRec Part Tests"/Part_StoredLine_F4 a stored
//!   line of a ListPart, corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F0, corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F1, corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F2, corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F3, corpus:"PAG XRec Part Tests"/Part_NewLine_FieldFirst_F4, corpus:"PAG XRec Part Tests"/Part_NewLine_AfterF1Update_F0, corpus:"PAG XRec Part Tests"/Part_NewLine_AfterF1Update_F2, corpus:"PAG XRec Part Tests"/Part_NewLine_AfterF1Update_F3 new lines; corpus:"PAG XRec New Row Tests" new rows of a list and a card).
//! - After the step the page holds the row the step stored as xRec, or the xRec it held when nothing was stored. A second value
//!   then sees Rec before it as xRec (corpus:"LT K12 Upd XRec Tests"/Y7403_List_F0_SetTwice_And_SameValue, corpus:"LT K12 Upd XRec Tests"/Y7403_List_F1_SetTwice_And_SameValue F0 `second set 5 -> 6` `xrec=5`), and the same value
//!   again the held xRec (corpus:"LT K12 Upd XRec Tests"/Y7403_List_F1_SetTwice_And_SameValue `set to the held value 6` `xrec=1`).
//! - `CurrPage.Update(false)` stores nothing and the edit of the step does not stay: once the step ends Rec is the stored row
//!   again, or the row before the step on a new row nothing stored (corpus:"LT K12 Upd XRec Tests"/Y7403_List_F3_SetTwice_And_SameValue F3 `xrec=1` and
//!   `equal=Yes`; XRecAfterUpdateInPart.al:624-636 `Part_EmptyDocument_F3_Then_F2`: the 7 of F3 is not in `10000: 0 0 5 0 0`;
//!   corpus:"PAG XRec New Row Tests"/List_NewRow_KeyTyped_F3, corpus:"PAG XRec New Row Tests"/Card_OpenNew_KeyTyped_F3).
//!
//! Which pages (`validate_xrec_pin`), matched by the shape the probes have. Pinned by the corpus: a List or a Card opened on
//! its own with no page trigger (its own or an extension's), no part, no DelayedInsert and a stored source table, and a ListPart
//! with AutoSplitKey and DelayedInsert, no page trigger and a stored source table, opened on its own or inside a Document page
//! opened on its own that has neither (UpdatePropagation not Both); inside such a Document also a ListPart whose page triggers
//! are exactly OnAfterGetRecord, OnNewRecord and OnAfterGetCurrRecord (XRecPartWithTriggersSaveRecord.al:363-506). Served by
//! the assumption `xrec-triggered-part-ext-after`, only for a control whose page extension's OnAfterValidate reads xRec: a
//! ListPart and its Document whose two trigger sets are one measured pair (`MEASURED_PAIRS`). On these pages a row stored after
//! `CurrPage.Update(false)` in the same step is refused, and `CurrPage.Update(false)` on a row that held an unsaved edit before
//! the step keeps the edit as before: no probe shows what stays then (a probe is queued). A save inside the step runs with the
//! xRec the page had before this rule (the row it read, or the row a save stored). What the table's triggers see then is
//! asserted on the order page shape by the `Table_*` cells (corpus PR 2931, XRecPartOrderPageShape.al). After an error in the
//! step the page holds its former xRec again, so an earlier unsaved edit is still saved.
//! On every other page the step keeps the former behavior: the page triggers see the xRec the page holds, a save inside the step
//! makes the stored row xRec at once, and `CurrPage.Update(false)` keeps the edit. The passing corpus cases of those pages run
//! through it (corpus:"LT QJ Part Propagation Tests" QJ_*, QL_*, QN_*, QT_*: a part's Update(false) whose edit stays;
//! corpus:"LT Y45 Save Before Action" NextField_*, corpus:"LT Y80 Modify Denied Tests" and pages/extensions/
//! corpus:"LT Y65 Code Change Next Field": a second value on a row of a Worksheet or a Document). Only a row stored inside the step
//! whose xRec a page extension's OnAfterValidate reads is refused there, the shape of al-runner issue 7403.
//!
//! The page's xRec while a TestPage SetValue validates a control bound to a field of Rec and after it
//! (al-runner issue 7403): one xRec for every page trigger of the step, a save inside the step
//! becomes xRec when the step ends, `CurrPage.Update(false)` drops the step's edit; pinned on a List,
//! a Card and a ListPart (AutoSplitKey, DelayedInsert) of a Document or alone. Entry points:
//! `validate_step_begin`, `validate_step_keeps_xrec` (by `save_from_update`),
//! `validate_step_update_false`, `validate_step_end`, `validate_step_discard` (by
//! `control_set_value_now`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

// The page triggers the probes declare, as the bits of one set.
const INIT: u16 = 1;
const OPEN: u16 = 1 << 1;
const FIND: u16 = 1 << 2;
const GET: u16 = 1 << 3;
const CURR: u16 = 1 << 4;
const NEW: u16 = 1 << 5;
const INSERT: u16 = 1 << 6;
const MODIFY: u16 = 1 << 7;
const DELETE: u16 = 1 << 8;
const CLOSE: u16 = 1 << 9;

const TRIGGER_BITS: [(&str, u16); 10] = [
    ("oninit", INIT),
    ("onopenpage", OPEN),
    ("onfindrecord", FIND),
    ("onaftergetrecord", GET),
    ("onaftergetcurrrecord", CURR),
    ("onnewrecord", NEW),
    ("oninsertrecord", INSERT),
    ("onmodifyrecord", MODIFY),
    ("ondeleterecord", DELETE),
    ("onqueryclosepage", CLOSE),
];

/// The part of the first probe (XRecPartWithTriggersSaveRecord.al:363-506).
const FIRST_THREE: u16 = GET | NEW | CURR;
/// The part with eight triggers, and the Document with all of the order page cells (corpus PR 2931).
const PART8: u16 = INIT | OPEN | FIND | GET | CURR | NEW | MODIFY | DELETE;
const ORDER_DOC: u16 = INIT | OPEN | GET | CURR | NEW | INSERT | DELETE | CLOSE;
/// The second Document of the first cells, the "TriggerHost".
const TRIGGER_DOC: u16 = OPEN | GET | CURR | NEW | INSERT | MODIFY | CLOSE;

/// The measured pairs of (part triggers, Document triggers) of the assumption `xrec-triggered-part-ext-after`, the one
/// list of them. A pair is served only as a whole: no subset, and no part of one pair with the Document of another.
const MEASURED_PAIRS: [(u16, u16); 35] = [
    // corpus PR 2931, XRecPartWithTriggersSaveRecord.al.
    (PART8, 0),
    (PART8, TRIGGER_DOC),
    (INIT | OPEN | FIND, 0),
    (NEW | MODIFY | DELETE, 0),
    // corpus PR 2931, XRecPartOrderPageShape.al.
    (PART8, INIT),
    (PART8, DELETE),
    (PART8, CURR),
    (PART8, ORDER_DOC),
    // The trigger-set cells S00 to S26, in this order (28 series, corpus PR 2999).
    (FIRST_THREE, 0),
    (OPEN | GET | NEW, OPEN | CURR),
    (OPEN | GET | NEW | DELETE, GET),
    (OPEN | GET | CURR | NEW, OPEN),
    (INIT | OPEN | GET | NEW | DELETE, OPEN | GET | DELETE),
    (OPEN | GET, OPEN | GET),
    (
        INIT | OPEN | CURR | NEW | DELETE,
        INIT | OPEN | GET | CURR | NEW | INSERT | DELETE,
    ),
    (OPEN, INIT | OPEN | GET | CURR | NEW),
    (INIT | GET | CURR | NEW | DELETE, OPEN | GET | CURR | DELETE),
    (INIT | CURR, INIT | GET | CURR),
    (GET, INIT | OPEN | GET),
    (NEW, OPEN | GET | CURR | NEW | DELETE),
    (GET | CURR, INIT | OPEN | GET | CURR | NEW | DELETE | CLOSE),
    (GET | NEW, OPEN | GET | CURR | NEW | INSERT | DELETE),
    (GET | NEW | DELETE, OPEN | GET | CURR | NEW | DELETE | CLOSE),
    (
        INIT | OPEN | GET | CURR | NEW | DELETE,
        OPEN | CURR | NEW | INSERT | DELETE,
    ),
    (GET | DELETE, OPEN | CURR | NEW | DELETE),
    (NEW | CURR, 0),
    (GET | MODIFY, 0),
    (0, OPEN | CURR),
    (INIT, 0),
    (CURR, 0),
    (MODIFY, 0),
    (DELETE, 0),
    (GET, 0),
    (GET | CURR, 0),
    (NEW | CURR, OPEN | CURR),
];

/// Whether the cells have this pair, with the part's triggers declared as they are: `own` by the part itself, `ext` by
/// its page extensions. The pairs' cells declare every part trigger on the part. A page extension declares some only in the
/// `EightExt_*` cells (XRecPartWithTriggersSaveRecord.al): OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord again, on
/// the eight-trigger part, under that codeunit's two Documents. A Document with RefreshOnActivate, or
/// UpdatePropagation = Both on the part (`order_props`), was measured with the eight-trigger part without them only, under
/// a Document without triggers or with all of them.
fn pair_measured(own: u16, ext: u16, doc: u16, order_props: bool) -> bool {
    let declared = ext == 0 || (ext == OPEN | GET | CURR && own == PART8 && (doc == 0 || doc == TRIGGER_DOC));
    let props = !order_props || (own == PART8 && ext == 0 && (doc == 0 || doc == ORDER_DOC));
    declared && props && MEASURED_PAIRS.contains(&(own, doc))
}

/// The page triggers `names` as one set; `None` with a trigger no probe declares.
fn trigger_set<'a>(mut names: impl Iterator<Item = &'a String>) -> Option<u16> {
    names.try_fold(0, |set, n| TRIGGER_BITS.iter().find(|t| t.0 == n).map(|t| set | t.1))
}

/// The triggers `p` declares itself.
fn own_triggers(p: &ir::Page) -> Option<u16> {
    trigger_set(p.triggers.iter().map(|t| &t.0))
}

/// The triggers the extensions of `p` declare.
fn ext_triggers(p: &ir::Page) -> Option<u16> {
    trigger_set(p.ext_triggers.iter().map(|t| &t.0))
}

/// The page triggers of a ListPart, extensions included, are among those the eight-trigger part declares.
pub(super) fn part_triggers_measured(p: &ir::Page) -> bool {
    own_triggers(p)
        .zip(ext_triggers(p))
        .is_some_and(|(own, ext)| (own | ext) & !PART8 == 0)
}

/// How the page's xRec in a validation step is known.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum XrecPin {
    /// No measurement: the page keeps the former behavior.
    Former,
    /// Pinned by the corpus.
    Corpus,
    /// The assumption `xrec-triggered-part-ext-after`: measured with SaveRecord, Update(true) or neither in the step.
    Measured,
}

/// What the control validation step that runs now asked of the page's xRec.
#[derive(Debug, Clone)]
pub(crate) struct ValidateStep {
    /// The step's page triggers see `before` as xRec (`validate_xrec_pin`).
    pinned: bool,
    /// The step is pinned by the assumption only.
    assumed: bool,
    /// The page extensions' OnAfterValidate of the control, as (extension object, routine).
    ext_after: Vec<(usize, usize)>,
    /// The row held an unsaved edit when the step started.
    was_dirty: bool,
    /// The xRec the page held when the step started.
    held: Vec<Value>,
    /// Rec when the step started, before the table's validation.
    before: Vec<Value>,
    /// The xRec a save inside the step runs with: the held xRec, then the row the last save stored (as before this rule).
    save_xrec: Vec<Value>,
    /// A save inside the step stored the row.
    row_saved: bool,
    /// `CurrPage.Update(false)` ran in the step.
    update_false: bool,
    /// The step is the pinned edit of a temporary Worksheet whose rows a procedure set before the open
    /// (`temp_ws_edit_begin`): `CurrPage.Update(false)` in it drops the edit (corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run
    /// TempWs_SecondaryKeyView_FilledBeforeRun_Run `row edited` `B|name B`, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal#'row edited' run modally, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run#'row edited'). The xRec rules of a
    /// pinned page do not apply to it.
    temp_ws_preloaded: bool,
}

impl Session {
    /// How the validation step's xRec on `st` is known (see the module comment). The first pinned pages declare
    /// no page trigger and no SourceTableTemporary, and the List and Card pages no part and no DelayedInsert (Y7403XRecAfterCurrPageUpdate.al:51-316, XRecAfterUpdateNewRow.al:57-323,
    /// XRecAfterUpdateInPart.al:105-279); a page with one keeps the former behavior. `ext_after` are the page
    /// extensions' OnAfterValidate of the control.
    fn validate_xrec_pin(&self, st: &St, ext_after: &[(usize, usize)]) -> Result<XrecPin, Signal> {
        if !self.has_source(st) || self.is_request_page(st) {
            return Ok(XrecPin::Former);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page_type = |o: usize| engine.object_facts[o].page_type.clone();
        let on = |o: usize, name: &str| -> Result<bool, Signal> {
            Ok(effective_prop(&engine, o, name)?.is_some_and(|v| v.trim().eq_ignore_ascii_case("true")))
        };
        // No page trigger of its own or of an extension, and a stored source table.
        let quiet = |p: &ir::Page, o: usize| -> Result<bool, Signal> {
            Ok(p.triggers.is_empty() && p.ext_triggers.is_empty() && !on(o, "SourceTableTemporary")?)
        };
        let page = page_of(&engine, st);
        let host = st.borrow().host.as_ref().map(|(h, c)| h.upgrade().map(|h| (h, *c)));
        let corpus_if = |yes: bool| if yes { XrecPin::Corpus } else { XrecPin::Former };
        match (page_type(object), host) {
            (Some(al_ir::PageType::List | al_ir::PageType::Card), None) => Ok(corpus_if(
                quiet(page, object)?
                    && !on(object, "DelayedInsert")?
                    && !page.controls.iter().any(|c| c.kind == ir::ControlKind::Part),
            )),
            (Some(al_ir::PageType::Other(o)), host) if o == "listpart" => {
                if !(on(object, "AutoSplitKey")? && on(object, "DelayedInsert")?) {
                    return Ok(XrecPin::Former);
                }
                let (h, c) = match host {
                    None => return Ok(corpus_if(quiet(page, object)?)),
                    Some(Some(host)) => host,
                    Some(None) => return Ok(XrecPin::Former),
                };
                let host_page = page_of(&engine, &h);
                let host_object = h.borrow().object as usize;
                if h.borrow().host.is_some() || page_type(host_object) != Some(al_ir::PageType::Document) {
                    return Ok(XrecPin::Former);
                }
                // A part with exactly the three triggers of the first probe (corpus:"PXT Part Triggers Save Tests").
                let first_three = page.ext_triggers.is_empty()
                    && !on(object, "SourceTableTemporary")?
                    && own_triggers(page) == Some(FIRST_THREE);
                // With UpdatePropagation = Both the typed new row stays after Update(false) (corpus:"LT QJ Part Propagation Tests"
                // QL_Both_NewPartRow_PartModifiesHost `part-qty-after-part` 5.00): the corpus pins have the default.
                if (quiet(page, object)? || first_three)
                    && quiet(host_page, host_object)?
                    && !self.part_propagates_both(&h, c)
                {
                    return Ok(XrecPin::Corpus);
                }
                // The later cells (assumption `xrec-triggered-part-ext-after`): a page extension reads xRec.
                let measured = ext_after
                    .iter()
                    .any(|&(e, r)| reads_xrec(&engine.program, object, e, r))
                    && !on(object, "SourceTableTemporary")?
                    && !on(object, "RefreshOnActivate")?
                    && !on(host_object, "SourceTableTemporary")?
                    && host_page.ext_triggers.is_empty();
                let order_props = on(host_object, "RefreshOnActivate")? || self.part_propagates_both(&h, c);
                let measured = measured
                    && own_triggers(page)
                        .zip(ext_triggers(page))
                        .zip(own_triggers(host_page))
                        .is_some_and(|((own, ext), doc)| pair_measured(own, ext, doc, order_props));
                Ok(if measured { XrecPin::Measured } else { XrecPin::Former })
            }
            _ => Ok(XrecPin::Former),
        }
    }

    /// Rec as the running step of a field control found it; `None` while no such step runs.
    pub(super) fn validate_step_before(st: &St) -> Option<Vec<Value>> {
        st.borrow().validate_step.as_ref().map(|step| step.before.clone())
    }

    /// The step starts its page triggers: the table's validation of field `pos` ran on Rec, which was `before`. On a pinned page
    /// the page's xRec becomes `before` when the value changed the field; elsewhere the page keeps the xRec it holds.
    pub(super) fn validate_step_begin(
        &mut self,
        st: &St,
        pos: usize,
        before: &[Value],
        was_dirty: bool,
        ext_after: &[(usize, usize)],
    ) -> Result<(), Signal> {
        self.note_create_validate_typed(st, pos);
        let held = self.page_xrec_fields(st);
        let changed = {
            let rec = self.page_rec(st);
            let now = rec.borrow().fields[pos..=pos].to_vec();
            !Self::same_values(&now, &before[pos..=pos])
        };
        let pin = self.validate_xrec_pin(st, ext_after)?;
        let pinned = pin != XrecPin::Former;
        let assumed = pin == XrecPin::Measured;
        if pinned && changed {
            // Where the two xRec are the same the step runs as on every page, so only a difference relies on the assumption.
            if assumed && !Self::same_values(&held, before) {
                assume(Assumption::XrecTriggeredPartExtAfter);
            }
            self.set_xrec_fields(st, before.to_vec());
        }
        let temp_ws_preloaded = self.temp_ws_edit_begin(st, pos, was_dirty)?;
        st.borrow_mut().validate_step = Some(ValidateStep {
            pinned,
            assumed,
            ext_after: ext_after.to_vec(),
            was_dirty,
            save_xrec: held.clone(),
            row_saved: false,
            held,
            before: before.to_vec(),
            update_false: false,
            temp_ws_preloaded,
        });
        Ok(())
    }

    /// A save of `CurrPage.Update()`, `Update(true)` or `SaveRecord()` inside the step: the xRec the save runs with when the
    /// page keeps its xRec until the step ends (the stored row becomes xRec then, `after_validate_rows`), else `None`. Refuses
    /// the shapes no probe shows.
    pub(super) fn validate_step_save_xrec(&self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let s = st.borrow();
        let Some(step) = s.validate_step.as_ref() else {
            return Ok(None);
        };
        if step.update_false {
            return unsupported(
                "a row stored after CurrPage.Update(false) in the same control validation (what stays of the edit is not pinned)",
            );
        }
        if step.pinned {
            if step.assumed {
                assume(Assumption::XrecTriggeredPartExtAfter);
            }
            return Ok(Some(step.save_xrec.clone()));
        }
        let engine = self.engine();
        let base = s.object as usize;
        if step
            .ext_after
            .iter()
            .any(|&(e, r)| reads_xrec(&engine.program, base, e, r))
        {
            return unsupported(
                "a row stored inside a control validation whose xRec a page extension's OnAfterValidate reads, outside a List, a \
                 Card and a ListPart of a Document with measured page triggers (which xRec it sees is not pinned)",
            );
        }
        Ok(None)
    }

    /// A save inside the step stored `stored`: the next save of the step runs with it as xRec (`validate_step_save_xrec`).
    pub(super) fn validate_step_saved(&self, st: &St, stored: &[Value]) {
        if let Some(step) = st.borrow_mut().validate_step.as_mut() {
            step.save_xrec = stored.to_vec();
            step.row_saved = true;
        }
    }

    /// `CurrPage.Update(false)` inside the step: the edit does not stay once the step ends (`validate_step_end`).
    pub(super) fn validate_step_update_false(&mut self, st: &St) -> Result<(), Signal> {
        // The assumption's cells have no Update(false): from here the step keeps the former behavior. That behavior refused
        // a row the step had stored already, whose xRec the extension of an assumed step reads.
        if st
            .borrow()
            .validate_step
            .as_ref()
            .is_some_and(|s| s.assumed && s.row_saved)
        {
            return unsupported(
                "CurrPage.Update(false) after a row was stored in the same control validation, on a part whose page \
                 extension's OnAfterValidate reads xRec (which xRec it sees is not pinned)",
            );
        }
        let former = st
            .borrow_mut()
            .validate_step
            .as_mut()
            .filter(|s| s.assumed)
            .map(|step| {
                step.pinned = false;
                step.assumed = false;
                step.save_xrec.clone()
            });
        if let Some(xrec) = former {
            self.set_xrec_fields(st, xrec);
        }
        let mut s = st.borrow_mut();
        if let Some(step) = s.validate_step.as_mut() {
            // On a row that held an unsaved edit before the step the edit stays, as before this rule: what real BC keeps of the
            // earlier edit is not pinned (a probe is queued), and the passing case that reaches it observes neither
            // (corpus:"ALT Page Update Gone Test"/UnsavedKeyedRow_OnValidateUpdateFalse_Trace).
            step.update_false = (step.pinned || step.temp_ws_preloaded) && !step.was_dirty;
        }
        Ok(())
    }

    /// The step ended with `result`: on success see `validate_step_end`; after an error nothing of the step stays, and the page
    /// holds its xRec again (so a later save or Close still writes an earlier unsaved edit, as before this rule; a row a save
    /// of the step stored becomes xRec in `after_validate_rows`). An error after the page left its new line for the row the table
    /// field inserted is refused (`refuse_error_after_landing`).
    pub(super) fn validate_step_close(
        &mut self,
        st: &St,
        result: Result<(), Signal>,
    ) -> Result<Option<Vec<Value>>, Signal> {
        match result {
            Ok(()) => {
                let end = self.validate_step_end(st);
                self.code_inserted_step_end(st)?;
                end
            }
            Err(e) => {
                let step = st.borrow_mut().validate_step.take();
                if let Some(step) = step.filter(|s| s.pinned) {
                    self.set_xrec_fields(st, step.held);
                }
                Err(self.refuse_error_after_landing(st, e))
            }
        }
    }

    /// After a SetValue validated without an error: the row as typed is the current row the next OnAfterGetCurrRecord sees as
    /// xRec (corpus bump 41 corpus:"LT QJ Part Propagation Tests" QJ_Both_PartModifiesHost_ThenHostSave `L.Qty.V(5 x=1) ...
    /// L.AGCR(10000 q=1 x.q=5)`); then Rec goes back to `discard` after `CurrPage.Update(false)` (`validate_step_discard`).
    pub(super) fn validated_row_typed(
        &mut self,
        st: &St,
        rec_bound: bool,
        discard: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        if rec_bound && !st.borrow().draft && st.borrow().cursor == Cursor::Row {
            let typed = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().agcr_xrec = Some(typed.into_vec());
        }
        match discard {
            Some(row) => self.validate_step_discard(st, row),
            None => Ok(()),
        }
    }

    /// The step ended without an error: the page holds its xRec again. Returns the row Rec goes back to after
    /// `CurrPage.Update(false)` (`validate_step_discard`): the stored row, or the row before the step when nothing is stored.
    fn validate_step_end(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let Some(step) = st.borrow_mut().validate_step.take() else {
            return Ok(None);
        };
        if step.pinned {
            self.set_xrec_fields(st, step.held);
        }
        if !step.update_false {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        Ok(Some(self.stored_row(&rec)?.unwrap_or(step.before)))
    }

    /// After `CurrPage.Update(false)` in the step, once the typed row was taken as the next OnAfterGetCurrRecord's xRec
    /// (corpus:"LT QJ Part Propagation Tests" QJ_Default_PartModifiesHost_ThenHostSave `L.AGCR(10000 q=1 x.q=5)`): Rec is `row` again.
    /// A stored row holds no edit any more; a new row nothing stored keeps the page on it, as typed before
    /// (corpus:"PAG XRec New Row Tests"/List_NewRow_FieldFirst_F3 `List_NewRow_FieldFirst_F3`, corpus:"PAG XRec Part Tests"/Part_EmptyDocument_F2_Then_F1, corpus:"PAG XRec Part Tests"/Part_EmptyDocument_F0_Then_F2
    /// `Part_EmptyDocument_F3_Then_F2`).
    fn validate_step_discard(&mut self, st: &St, row: Vec<Value>) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_some() {
            st.borrow_mut().dirty = false;
        } else if !self.refresh_shows_row_triggers(st) {
            // The refresh of a new row runs no trigger here, of the page or its host, so the client stays on the new row and
            // nothing reads again (XRecAfterUpdateInPart.al:624-636 and :536-586 `Part_NewLine_FieldFirst_F3`: the next
            // SetValue lands on that row, which holds no edit).
            let mut s = st.borrow_mut();
            s.dirty = false;
            s.refresh.cancel_update();
        }
        rec.borrow_mut().fields = row.into();
        Ok(())
    }

    /// Whether the page or its host declares a row trigger a refresh runs.
    fn refresh_shows_row_triggers(&self, st: &St) -> bool {
        let triggers = |p: &St| {
            ["onaftergetrecord", "onaftergetcurrrecord"]
                .iter()
                .any(|t| self.declares(p, t))
        };
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        triggers(st) || host.is_some_and(|h| triggers(&h))
    }
}

/// Whether routine `r` of page extension `e` reads the page's xRec: it names xRec, passes it to a `var` parameter or calls a
/// procedure of its own object or of the base page `base` that does.
fn reads_xrec(program: &ir::Program, base: usize, e: usize, r: usize) -> bool {
    let slot = |o: usize| program.objects[o].xrec_slot;
    page_code_any(program, base, vec![(e, r)], &|o, x| {
        expr_names_slot(x, slot(o), slot(base))
    })
}

/// Whether `found` holds for an expression of the routines `todo` (object, routine) of page `base` and its extensions, or of
/// a procedure of the same object or of `base` they call. `found` gets the object the expression stands in.
pub(super) fn page_code_any(
    program: &ir::Program,
    base: usize,
    mut todo: Vec<(usize, usize)>,
    found: &dyn Fn(usize, &ir::Expr) -> bool,
) -> bool {
    let mut seen = std::collections::BTreeSet::new();
    while let Some((o, r)) = todo.pop() {
        if !seen.insert((o, r)) {
            continue;
        }
        let Some(routine) = program.objects.get(o).and_then(|x| x.routines.get(r)) else {
            continue;
        };
        let mut hit = false;
        ir::types::for_each_expr_post(routine.body.stmts(), &mut |x| {
            hit |= found(o, x);
            if let ir::Expr::Call {
                object,
                routine,
                instance,
                ..
            } = x
            {
                let same_page = matches!(
                    instance.as_deref(),
                    None | Some(ir::Expr::ThisInstance | ir::Expr::BaseInstance)
                );
                if same_page && (*object == o || *object == base) {
                    todo.push((*object, *routine));
                }
            }
        });
        if hit {
            return true;
        }
    }
    false
}

/// Whether expression `x` names the global `own` of the running object or `base` of the base object (its xRec, or its Rec), or
/// passes it to a `var` parameter of a call or a builtin (its receiver among the arguments). The one scan of a routine's
/// expressions for them: page extensions (`reads_xrec`), table extensions (`records/ext_trigger_xrec.rs`) and the code that
/// runs on a new-row line (`filter_new_line.rs`) use it.
pub(crate) fn expr_names_slot(x: &ir::Expr, own: Option<usize>, base: Option<usize>) -> bool {
    let refs = |args: &[ir::Arg]| {
        args.iter()
            .any(|a| matches!(a, ir::Arg::Ref(p) if place_names_slot(p, own, base)))
    };
    match x {
        ir::Expr::Load(p) => place_names_slot(p, own, base),
        ir::Expr::Call { args, .. } | ir::Expr::InterfaceCall { args, .. } | ir::Expr::DotNet { args, .. } => {
            refs(args)
        }
        ir::Expr::Builtin { receiver, args, .. } => {
            refs(args) || receiver.as_deref().is_some_and(|a| refs(std::slice::from_ref(a)))
        }
        _ => false,
    }
}

/// Whether place `p` is the global `own` of the running object or `base` of the base object, or a part of it.
fn place_names_slot(p: &ir::Place, own: Option<usize>, base: Option<usize>) -> bool {
    match p {
        ir::Place::Global(g) => Some(*g) == own,
        ir::Place::BaseGlobal(g) => Some(*g) == base,
        ir::Place::Field(inner, _) | ir::Place::Index(inner, _) | ir::Place::RecGlobal(inner, _, _) => {
            place_names_slot(inner, own, base)
        }
        ir::Place::Local(_) | ir::Place::ExtGlobal(..) => false,
    }
}

//! xRec in the insert triggers of the table extensions of Location when a card inserts the row (assumption
//! `xrec-ext-triggers-page-caller`, corpus probe `XRecPageCallerTests.al`, corpus PR 2189, not pinned): the insert a top-level card
//! makes after `TestPage.OpenNew` and a typed key, by one of the causes `pages/card_insert_xrec.rs` lists, gives the extensions'
//! `OnBeforeInsert`, `OnInsert` and `OnAfterInsert` the page's xRec (`Card_OpenNew_*`, `CardDel_OpenNew_*`: the blank new record;
//! `CardDef_OpenNew_OnNewRecord`, `CardOnNewKey_OpenNew_Name`: the record after the page's OnNewRecord;
//! `CardTrig_OpenNew_OnInsertRecord_Modifies`: the page's own OnInsertRecord changing Rec does not reach it). Without this the
//! trigger's xRec is the blank one of `ext_trigger_xrec.rs`, marked [`ExtXrecMiss::NotAlStatement`], and every read of it refuses.
//!
//! The shape is one allowlist predicate ([`Session::card_insert_caller`], the page's own facts and the cause of the insert in `pages/card_insert_xrec.rs`):
//! the table is Location (id 14) of Microsoft's Base Application with its table extensions in measured apps
//! (`insert_delete_xrec.rs` `Session::extension_apps_measured`), in a layout of `Session::placement_pinned` or with an insert
//! trigger (`INSERT_TRIGGERS`, the ones the cells have) in an extension outside the Base Application. No cell has a card
//! without such a trigger, so outside those layouts it keeps main's run (no save before the action, no mark). The call stands in a [Test] method or a procedure it called
//! (`Session::call_site_miss`) outside a TryFunction. Every other page caller (a list, a part, another cause of the insert), table or layout keeps
//! the refusing xRec. The rule of `innermost_operation.rs` answers no page's insert (`running_ops.rs` `OpFacts::xrec_at_call`).
//!
//! The served xRec carries [`XREC_OF_PAGE_INSERT`]: its fields and `Format` read and flag the test, the table's metadata runs,
//! a field write, a copy from it and every other method refuse (no cell reads more).
//!
//! A Validate in the trigger hands its OnValidate and its validate events that same xRec, the object itself
//! (`write_call_xrec/ext_trigger_chain.rs` `Session::card_insert_validate_xrec`). While that Validate runs the xRec is lent
//! ([`Session::lend_card_xrec`], [`Session::card_xrec_back`]): the mark is off, every use runs as on a record, and a read of
//! its buffer flags the test under `xrec-ext-trigger-chain-page-caller` and this module's assumption ([`note_lent_read`]).

use super::Rec;
use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::{CallKind, TryFrames};
use super::nested_validate::{ProcXrec, ValidateSite};
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{BufferAssumption, Value};
use al_ir::ObjKind;
use std::rc::Rc;

/// Location, table 14 of Microsoft's Base Application: the one table the probe measures.
const LOCATION: u32 = 14;

/// The insert triggers of the table extensions in the card cells (corpus PR 2189, "LT XPC Tests").
const INSERT_TRIGGERS: [&str; 3] = ["OnBeforeInsert", "OnInsert", "OnAfterInsert"];

/// The `RecordState::unpinned_buffer` reason of the xRec of a table extension's insert trigger of a row a card inserts.
pub(crate) const XREC_OF_PAGE_INSERT: &str =
    "xRec in a table extension's insert trigger of a row a card inserts: only its fields and Format are measured";

/// The reason of that xRec when a list part inserts the row (assumption `xrec-ext-triggers-part-caller`).
pub(crate) const XREC_OF_PART_INSERT: &str =
    "xRec in a table extension's insert trigger of a row a list part inserts: only its fields and Format are measured";

/// The insert a card makes now: the record it inserts (by address) and the xRec the page holds.
pub(crate) struct CardInsert {
    rec: usize,
    xrec: Vec<Value>,
    /// The mark of the triggers' xRec: [`XREC_OF_PAGE_INSERT`] or [`XREC_OF_PART_INSERT`].
    mark: &'static str,
    /// The trigger's xRec a Validate holds now, with its fields when the Validate got it and the flag an earlier lending
    /// left on it.
    lent: Option<(Rec, Vec<Value>, Option<BufferAssumption>)>,
}

/// A read of the buffer of a record handed out under assumption `a`: the lent xRec and the copies of it are also the page's
/// xRec of this module, so the test carries its assumption too (a chain carries the ids of all its steps).
pub(crate) fn note_lent_read(a: Assumption) {
    if a == Assumption::XRecExtTriggerChainPageCaller {
        assume(Assumption::XRecExtTriggersPageCaller);
    }
}

/// Whether `why` is the mark of a page's insert, by a card or by a list part: a field read or `Format` of that xRec runs and flags the test.
pub(crate) fn served_page_xrec_read(why: &str) -> bool {
    match why {
        XREC_OF_PAGE_INSERT => assume(Assumption::XRecExtTriggersPageCaller),
        XREC_OF_PART_INSERT => assume(Assumption::XRecExtTriggersPartCaller),
        _ => return false,
    }
    true
}

impl Session {
    /// The insert of `rec` that the card page makes, with the page's `xrec` fields, when the call is the measured shape; `None`
    /// keeps the refusing xRec. `rec` is the page's Rec.
    pub(crate) fn card_insert_caller(&self, rec: &Rec, xrec: Vec<Value>) -> Option<CardInsert> {
        let t = self.table(rec).ok()?;
        let table = t.object as usize;
        let objects = &self.engine.program.objects;
        let outside = |&(e, _): &(usize, usize)| objects[e].app != objects[table].app;
        let insert_declared = || (INSERT_TRIGGERS.iter()).any(|n| self.ext_triggers(&t, n).iter().any(outside));
        let measured = self.base_application_table_id(table) == Some(LOCATION)
            && self.tx.try_depth == 0
            && self.call_site_miss(CallKind::Insert, table, TryFrames::Refused).is_ok()
            && (self.placement_pinned(&t) || self.extension_apps_measured(&t) && insert_declared());
        measured.then(|| CardInsert {
            rec: std::rc::Rc::as_ptr(rec) as usize,
            xrec,
            mark: XREC_OF_PAGE_INSERT,
            lent: None,
        })
    }

    /// The insert of `rec` that a list part of the measured shape makes (`pages/part_insert_xrec.rs`), with the page's `xrec`.
    /// Inside a TryFunction, one that returns true or one that fails after the insert, the triggers get the same xRec (corpus
    /// PR 2803 `Try_True`, `Try_Fails`), so `try_depth` is no fact here.
    pub(crate) fn part_insert_caller(rec: &Rec, xrec: Vec<Value>) -> CardInsert {
        CardInsert {
            rec: std::rc::Rc::as_ptr(rec) as usize,
            xrec,
            mark: XREC_OF_PART_INSERT,
            lent: None,
        }
    }

    /// Whether the measured insert of `rec` by a card runs now ([`Self::card_insert_caller`]).
    pub(super) fn card_insert_runs(&self, rec: &Rec) -> bool {
        self.page_insert_of(rec).is_some_and(|c| c.mark == XREC_OF_PAGE_INSERT)
    }

    /// The measured insert of `rec` by a card or by a list part that runs now.
    fn page_insert_of(&self, rec: &Rec) -> Option<&CardInsert> {
        (self.pages.card_insert.as_ref()).filter(|c| c.rec == std::rc::Rc::as_ptr(rec) as usize)
    }

    /// Whether `x` is the xRec of an extension's insert trigger that a Validate under the running card insert holds.
    pub(super) fn card_xrec_lent(&self, x: &Rec) -> bool {
        let lent = self.pages.card_insert.as_ref().and_then(|c| c.lent.as_ref());
        lent.is_some_and(|(l, ..)| std::rc::Rc::ptr_eq(l, x))
    }

    /// Whether `x` is the page's xRec of an extension's insert trigger under the running card insert: marked, or lent.
    pub(super) fn card_trigger_xrec(&self, x: &Rec) -> bool {
        x.borrow().unpinned_buffer == Some(XREC_OF_PAGE_INSERT) || self.card_xrec_lent(x)
    }

    /// Lends the trigger's xRec `x` to a Validate: the mark is off while the Validate runs, and a read of the buffer flags
    /// the test (`RecordState::buffer_assumption`, [`note_lent_read`]).
    pub(super) fn lend_card_xrec(&mut self, x: &Rec) {
        if let Some(c) = self.pages.card_insert.as_mut() {
            let mut s = x.borrow_mut();
            s.unpinned_buffer = None;
            let kept = s
                .buffer_assumption
                .replace(Assumption::XRecExtTriggerChainPageCaller.into());
            c.lent = Some((x.clone(), s.fields.to_vec(), kept));
        }
    }

    /// The Validate that held the lent xRec `x` ended: the mark is on again. Fields the Validate's code changed stay, and
    /// then a later read in the trigger still flags the test under the lending's assumption.
    pub(crate) fn card_xrec_back(&mut self, x: &Rec) {
        if !self.card_xrec_lent(x) {
            return;
        }
        let Some((_, before, kept)) = self.pages.card_insert.as_mut().and_then(|c| c.lent.take()) else {
            return;
        };
        let mut s = x.borrow_mut();
        s.unpinned_buffer = Some(XREC_OF_PAGE_INSERT);
        // A flag an earlier lending left stays: xRec still holds what that Validate wrote.
        let changed = !Self::same_values(&s.fields, &before);
        s.buffer_assumption = changed
            .then_some(Assumption::XRecExtTriggerChainPageCaller.into())
            .or(kept);
    }

    /// The xRec of the extensions' insert trigger `name` on `rec` while a measured insert of it by a card or a list part runs.
    pub(super) fn page_insert_ext_xrec(&self, name: &str, rec: &Rec, miss: ExtXrecMiss) -> Option<Rec> {
        let served = miss == ExtXrecMiss::NotAlStatement && INSERT_TRIGGERS.contains(&name);
        let insert = self.page_insert_of(rec).filter(|_| served)?;
        let x = Self::xrec_handle(rec, insert.xrec.clone());
        x.borrow_mut().unpinned_buffer = Some(insert.mark);
        Some(x)
    }

    /// The xRec of a procedure of table extension `object` that the newest frame calls on `rc` while a trigger of that
    /// extension runs in a measured page insert of `rc` or in a page's save of its changed row, from the code running in
    /// frame `f`. In an insert it is the trigger's own xRec under the insert's mark, so its fields and `Format` read and
    /// every other use refuses. In a save it is a copy of the trigger's xRec: no cell writes to it there, so a write stays in
    /// the procedure. The calls with a cell:
    /// - under a list part and in a page's save (`OpFacts::of_page_save`), `Rec.Proc()` from the trigger or from a
    ///   procedure that holds the trigger's xRec, in all three triggers (assumption `xrec-ext-triggers-part-caller`, corpus
    ///   PR 2803);
    /// - under a card, from a codeunit that OnAfterInsert handed Rec ([`Self::card_xrec_through_codeunits`]).
    ///
    /// `None` keeps what main does for a chain without a cell, `Rec.Proc()` in a card's insert trigger among them.
    pub(super) fn page_write_proc_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<ProcXrec> {
        // While a list part inserts its row, a Validate on it is one that code nested in the insert: no cell, main's plain call.
        let handle = std::rc::Rc::as_ptr(rc) as usize;
        let validate_above = |depth| (self.validate_sites.iter()).any(|r| r.handle == handle && r.depth > depth);
        if self.page_insert_of(rc).is_some_and(|i| i.mark == XREC_OF_PART_INSERT)
            && self.objects_extension_of(object, rc.borrow().table as usize)
            && validate_above(0)
        {
            return Some(ProcXrec::Plain);
        }
        let (trigger, x, saves) = self.innermost_trigger_xrec(rc)?;
        let insert = self.page_insert_of(rc);
        if insert.is_none() && !saves {
            return None;
        }
        let caller = self.call_stack.last()?;
        let table = rc.borrow().table as usize;
        let mut running = self.running_xrecs(table, rc).into_iter();
        let holds_it = running.any(|(o, held)| o == object && Rc::ptr_eq(&held, &x));
        if self.frames.get(trigger) != Some(&object) || !holds_it {
            return None;
        }
        let same_instance = || std::ptr::eq(caller.instance, self.call_stack[trigger].instance);
        // A call from a Validate nested in the trigger of a page save has no cell and keeps main's plain call.
        if insert.is_none() && self.objects_extension_of(object, table) && same_instance() && validate_above(trigger) {
            return Some(ProcXrec::Plain);
        }
        let Some(insert) = insert else {
            // The table's own OnModify is the one rule's (`xrec-innermost-operation`).
            if !self.objects_extension_of(object, table) || !same_instance() {
                return None;
            }
            // The caller runs on the trigger's instance, so its globals have the slot. A procedure called with `Rec.` holds a
            // copy there, so what it calls in turn is not this call.
            let slot = self.engine.program.objects[object].xrec_slot?;
            let holds_the_triggers =
                matches!(&f.instance.borrow().globals[slot], Value::Record(h) if Rc::ptr_eq(&h.clone(), &x));
            let x = x.borrow();
            return (holds_the_triggers && x.unpinned_buffer.is_none())
                .then(|| ProcXrec::PlainMarked(x.fields.clone(), Assumption::XRecExtTriggersPartCaller));
        };
        let measured = match insert.mark {
            XREC_OF_PART_INSERT => x.borrow().unpinned_buffer == Some(XREC_OF_PART_INSERT) && same_instance(),
            _ => self.card_trigger_xrec(&x) && self.card_xrec_through_codeunits(trigger, rc, &x),
        };
        measured.then_some(ProcXrec::SharedPinned(x))
    }

    /// Whether the newest frames are codeunit procedures, any number of them, that passed on the Rec of the card insert's
    /// OnAfterInsert in frame `trigger` (assumption `xrec-ext-trigger-chain-page-caller`, corpus PR 2485, the `XPR_` hop cells:
    /// one, two and three procedures, a local one, an interface call). The first was called by the trigger, by a procedure the
    /// trigger called unqualified, or by the OnValidate that holds the trigger's xRec `x` ([`Self::lend_card_xrec`]).
    fn card_xrec_through_codeunits(&self, trigger: usize, rc: &Rec, x: &Rec) -> bool {
        let top = self.frames.len();
        let codeunits = (trigger + 1..top)
            .rev()
            .take_while(|d| self.plain_codeunit_frame(*d))
            .count();
        let caller = top - codeunits - 1;
        let lent = self.card_xrec_lent(x);
        // While a Validate holds xRec, the codeunits' caller is that Validate's OnValidate: a subscriber of one of the
        // field's validate events stands in the same place and has no cell.
        if lent && !self.card_field_validate_frame(caller, trigger, rc, x) {
            return false;
        }
        let base = caller - usize::from(lent);
        codeunits > 0
            && self.caller_on_instance(base, trigger) == trigger
            && (self.routine_at(trigger).1.name).eq_ignore_ascii_case("OnAfterInsert")
    }

    /// Whether frame `v` is the OnValidate of a field of the extension whose trigger runs in frame `trigger`, run by the one
    /// Validate on `rc`: a `Validate` statement of AL code with a value, on the instance of the frame below, holding `x`.
    fn card_field_validate_frame(&self, v: usize, trigger: usize, rc: &Rec, x: &Rec) -> bool {
        let handle = std::rc::Rc::as_ptr(rc) as usize;
        let mut runs = self.validate_sites.iter().filter(|r| r.handle == handle);
        let (Some(run), None) = (runs.next(), runs.next()) else {
            return false;
        };
        let (_, routine) = self.routine_at(v);
        v > trigger
            && routine.is_trigger
            && routine.field.is_some()
            && routine.name.eq_ignore_ascii_case("OnValidate")
            && self.frames[v] == self.frames[trigger]
            && std::ptr::eq(self.call_stack[v].instance, self.call_stack[v - 1].instance)
            && run.depth == v
            && run.site == Some(ValidateSite::AlRecordValidate)
            && run.with_value
            && std::rc::Rc::ptr_eq(&run.xrec, x)
    }

    /// Whether frame `d` runs a procedure of a codeunit: no trigger, no attribute, no subscription, not raised as an event.
    fn plain_codeunit_frame(&self, d: usize) -> bool {
        let (object, routine) = self.routine_at(d);
        let frame = self.call_stack[d];
        object.kind == ObjKind::Codeunit
            && !frame.event
            && !routine.is_trigger
            && routine.attributes.is_empty()
            && (self.engine.events)
                .subscriptions_of(self.frames[d], frame.routine)
                .is_empty()
    }
}

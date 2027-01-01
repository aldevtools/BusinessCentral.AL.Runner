//! xRec in the insert and delete triggers of a table extension (`OnBeforeInsert`, `OnInsert`, `OnAfterInsert`,
//! `OnBeforeDelete`, `OnDelete`, `OnAfterDelete`) outside the call shapes `insert_delete_xrec.rs` serves: every read of it
//! refuses.
//!
//! What is pinned nearby: xRec in the table's own `OnInsert`, `OnModify`, `OnDelete` and `OnRename` (corpus:"Test xRec Contracts",
//! corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_XRecSystemFieldsAreDefaultInOnInsert, corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_XRecAutoIncrementKeyIsZeroInOnInsert) and in a table extension's `OnAfterModify` (table-objects/extensions/
//! corpus:"TXT Table Trigger Tests"/TableExt_Procedure_RecIsTheExtendedRow_PassedOnAndXRec). The table extension fixture that logs its insert and delete triggers
//! (_fixtures/tables/ALTTriggeredOrder.TableExt.al:52-89, :139-176) does not read xRec there. Before this rule `OnAfterInsert` got the
//! blank xRec of a plain call, and an outside report (al-runner issue 8986) shows BC code that needs xRec to equal Rec there.
//!
//! The trigger gets a blank xRec marked with an [`ExtXrecMiss`] (`RecordState::unpinned_buffer`; the text names the first fact
//! of the measured call shape that does not hold, the refusal is the same for each). Neither its
//! buffer nor its view (filters, key, temporary table) is measured, so a field read, `Format`, a copy, a field write and every
//! record method on it refuse, `Get` and the methods that read only the view among them (`records.rs` `buffer_read_refused`,
//! `copy_refused_mark`, `held_part_field_write`, `Session::unpinned_buffer_op`). A procedure of the table or of a table
//! extension called on Rec while the trigger runs gets a blank xRec with the same mark (`running_call_xrec.rs`).
//!
//! The methods that read neither its buffer nor its view (`TableName`, `TableCaption`, `FieldNo`, `FieldCaption`) run
//! (`Session::unpinned_buffer_op`).
//!
//! The table's own `OnInsert` and `OnDelete` xRec when a table extension declares `OnBeforeInsert` or `OnBeforeDelete`
//! (assumption `xrec-insert-delete-call`, part (2), corpus PR 1611, merged and not yet pinned, record/events/XebXRecAfterExtBeforeTrigger.al:292-874): its
//! fields are Rec at the `Insert(true)` or `Delete(true)` call, before the `OnBefore...Event` subscribers and the extension's
//! trigger; its filters and key are Rec's after the extension's trigger. Only the call shape the probe measures runs
//! ([`AtCall`]); every other call shape keeps main's xRec (the buffer after the subscribers, before the extension's
//! trigger). In a measured call where the subscribers or the extension's trigger ran a record method on Rec other than
//! `SetRange` and `SetCurrentKey` (a `Get` or `Find` of the same row among them), wrote a whole record into it (`Rec := Other`),
//! changed a view fact the entry requires at the call, left another filter group or set a filter in another group, that xRec
//! is marked [`XREC_AFTER_EXT_BEFORE_UNMEASURED`], read like the mark above. A call runs through the assumption only when
//! code of the table or of its extensions names xRec (`table_code_names_xrec`), so a test that cannot read it stays clean.
//!
//! Entry points: `Session::run_ext_trigger_unmeasured_xrec`, `Session::ext_trigger_xrec_running`,
//! `Session::rec_at_ext_before_call`, `Session::xrec_after_ext_before`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// The `touched` flags of the measured calls still in their subscribers or extension trigger, per record handle, with the
/// call that watches (`Session::ext_before_watch`). An [`AtCall`] or a `CallXRec` removes its own entry when it is dropped,
/// so the list is empty outside such a call.
pub(crate) type ExtBeforeWatch = Rc<RefCell<Vec<(usize, Rc<Cell<bool>>, WatchedBy)>>>;

/// Which measured call a watch entry belongs to: the reads each probe runs on Rec before its xRec read differ.
#[derive(Clone, PartialEq, Eq)]
pub(crate) enum WatchedBy {
    /// An [`AtCall`] (part (2), corpus PR 1611): `SetRange` and `SetCurrentKey` only (XebXRecAfterExtBeforeTrigger.al:590, :627).
    ExtBeforeCall,
    /// A call of `insert_delete_xrec.rs` (corpus PR 1794): also `GetFilters`, `MarkedOnly`, `CurrentKey` and `Count`
    /// (XRecInsDelTests.al:240, :262, after which the table's `OnInsert` reads xRec), and the methods of
    /// `insert_delete_cells.rs` `CellReads::measured` (corpus PR 1829).
    ///
    /// The second fact is set by a method that reads or writes only Rec's view (`xrec_view_to_rec.rs` `one_view_method`):
    /// the call stays measured and the xRec of a later extension trigger takes Rec's view (`LiveCall::view_touched`).
    InsertDeleteCall(
        super::insert_delete_cells::CellReads,
        Rc<super::xrec_view_to_rec::ViewTouch>,
    ),
}

/// The `RecordState::unpinned_buffer` reason of xRec in a table extension's insert or delete trigger, naming fact `$fact`.
macro_rules! ext_trigger_mark {
    ($fact:literal) => {
        concat!(
            "xRec in a table extension's insert or delete trigger (OnBeforeInsert, OnInsert, OnAfterInsert, OnBeforeDelete, ",
            "OnDelete, OnAfterDelete): the corpus does not measure what it holds (",
            $fact,
            ")"
        )
    };
}

/// Why a table extension's insert or delete trigger gets the refusing xRec: the first fact of the measured call shape
/// (`insert_delete_xrec.rs` `Session::insert_delete_call`, `Session::call_miss_now`) that does not hold. Each gives the same
/// refusal; its text names the fact, so a not-run test tells which fact to measure (diagnostics, ADR-009).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum ExtXrecMiss {
    NotAlStatement,
    InTryFunction,
    NoTestMethod,
    /// A statement runs inside a call of its table that is not a single `Insert` or `Delete` statement in its measured shape
    /// (`write_call_xrec.rs` `Session::nested_statement_miss`).
    NestedCall,
    /// A statement runs inside a call of its table from a place the nested cells do not measure (same).
    NestedFrame,
    TriggerFrame,
    EventFrame,
    AttributeFrame,
    RecordMarked,
    FieldsFromOther,
    CopiedIn,
    LoadFields,
    OtherCompany,
    Marks,
    KeyOrder,
    Filters,
    RecTouched,
    XrecChanged,
    ViewChanged,
    /// A procedure called on Rec while the trigger of a measured call runs, outside the calls `write_call_xrec.rs` `write_call_proc_xrec` serves.
    ProcOfTrigger,
    /// No extension declares an insert or delete trigger and the table sits outside the placements main measured
    /// (`insert_delete_xrec.rs` `Session::insert_delete_call`); no extension trigger carries the mark.
    NoExtensionTrigger,
}

impl ExtXrecMiss {
    const ALL: [Self; 21] = [
        Self::NotAlStatement,
        Self::InTryFunction,
        Self::NoTestMethod,
        Self::NestedCall,
        Self::NestedFrame,
        Self::TriggerFrame,
        Self::EventFrame,
        Self::AttributeFrame,
        Self::RecordMarked,
        Self::FieldsFromOther,
        Self::CopiedIn,
        Self::LoadFields,
        Self::OtherCompany,
        Self::Marks,
        Self::KeyOrder,
        Self::Filters,
        Self::RecTouched,
        Self::XrecChanged,
        Self::ViewChanged,
        Self::ProcOfTrigger,
        Self::NoExtensionTrigger,
    ];

    /// The `RecordState::unpinned_buffer` reason of the trigger's xRec.
    pub(crate) const fn mark(self) -> &'static str {
        match self {
            Self::NotAlStatement => {
                ext_trigger_mark!(
                    "not a statement of AL code on a Record variable: RecordRef, a page, a report or an XmlPort"
                )
            }
            Self::InTryFunction => ext_trigger_mark!("the call runs in a TryFunction"),
            Self::NoTestMethod => ext_trigger_mark!("no [Test] method runs below the call"),
            Self::NestedCall => ext_trigger_mark!(
                "the call that runs on a record of the table is not a single insert or delete statement in its measured shape"
            ),
            Self::NestedFrame => ext_trigger_mark!(
                "the statement does not stand in a procedure that the trigger of the call running on a record of the table called"
            ),
            Self::TriggerFrame => ext_trigger_mark!("a trigger runs between the [Test] method and the call"),
            Self::EventFrame => {
                ext_trigger_mark!("an event subscriber or publisher runs between the [Test] method and the call")
            }
            Self::AttributeFrame => {
                ext_trigger_mark!("a procedure that declares an attribute runs between the [Test] method and the call")
            }
            Self::RecordMarked => ext_trigger_mark!("the record holds a buffer the corpus does not measure"),
            Self::FieldsFromOther => ext_trigger_mark!(
                "a :=, TransferFields, RecordRef.SetTable, Page.GetRecord or Page.SetSelectionFilter wrote the record"
            ),
            Self::CopiedIn => ext_trigger_mark!("a Copy into the record"),
            Self::LoadFields => ext_trigger_mark!("SetLoadFields on the record"),
            Self::OtherCompany => ext_trigger_mark!("the record is of another company"),
            Self::Marks => ext_trigger_mark!("marks without MarkedOnly, or MarkedOnly without marks"),
            Self::KeyOrder => ext_trigger_mark!("an adhoc key or descending order on the record"),
            Self::Filters => {
                ext_trigger_mark!("a filter form or filter group on the record the corpus does not measure")
            }
            Self::RecTouched => ext_trigger_mark!("a record method ran on Rec since the call"),
            Self::XrecChanged => ext_trigger_mark!("an earlier trigger changed the xRec it got"),
            Self::ViewChanged => ext_trigger_mark!("Rec's view changed since the call"),
            Self::ProcOfTrigger => {
                ext_trigger_mark!(
                    "a procedure called on Rec while the trigger runs, in a chain the corpus does not measure"
                )
            }
            Self::NoExtensionTrigger => {
                ext_trigger_mark!("no extension declares an insert or delete trigger, outside the measured placements")
            }
        }
    }

    /// Whether `why` names a fact that is none of the xRec a procedure called on Rec in an insert or delete trigger, or a Validate
    /// its code nests, reads: Rec at the call. The statement runs in a TryFunction or on a RecordRef, on a record with marks, with a
    /// filter in a filter group or on a key that is not declared or descending, or a record method ran on Rec since the call (BC
    /// 28.5, every insert and delete trigger; assumption `xrec-innermost-operation`). [`Self::NotAlStatement`] is a RecordRef or an XmlPort
    /// import here: the rule does not answer for the others (`OpFacts::xrec_at_call`).
    pub(super) fn operation_measured(why: &str) -> bool {
        why == XREC_AFTER_EXT_BEFORE_UNMEASURED
            || [
                Self::NotAlStatement,
                Self::InTryFunction,
                Self::Marks,
                Self::KeyOrder,
                Self::Filters,
                Self::RecTouched,
            ]
            .iter()
            .any(|m| m.mark() == why)
    }

    /// Whether `why` is the mark of one of the facts.
    pub(crate) fn is_mark(why: &str) -> bool {
        Self::ALL.iter().any(|m| m.mark() == why)
    }
}

/// The `RecordState::unpinned_buffer` reason of xRec in a table's own `OnInsert` or `OnDelete` after a table extension's
/// `OnBeforeInsert` or `OnBeforeDelete`, in a shape corpus PR 1611 does not measure.
pub(crate) const XREC_AFTER_EXT_BEFORE_UNMEASURED: &str = "xRec in a table's OnInsert or OnDelete after a table extension's OnBeforeInsert or OnBeforeDelete, in a shape the corpus does not measure";

/// Whether `why` is a mark of this module.
pub(crate) fn unmeasured_trigger_xrec(why: &str) -> bool {
    ExtXrecMiss::is_mark(why)
        || why == XREC_AFTER_EXT_BEFORE_UNMEASURED
        || why == super::page_insert_xrec::XREC_OF_PAGE_INSERT
        || why == super::page_insert_xrec::XREC_OF_PART_INSERT
        || why == crate::crm::XREC_OF_CRM_TRIGGER
}

/// Rec at an `Insert(true)` or `Delete(true)` call of the shape XebXRecAfterExtBeforeTrigger.al measures (`Start`,
/// `RunInsert`, `RunDelete`, :229-290) on a table whose extension declares the `OnBefore...` trigger.
pub(crate) struct AtCall {
    fields: Vec<Value>,
    position: Option<Rc<[Value]>>,
    /// Some code of the table or of one of its extensions names xRec ([`table_code_names_xrec`]): only then can the trigger
    /// read the served xRec, so only then does the call run through the assumption.
    xrec_named: bool,
    /// Set when a record method other than `SetRange` and `SetCurrentKey`, or a write of a whole record, ran on Rec between
    /// the call and the end of the extension's trigger ([`Session::note_ext_before_touch`]): the probe measures only field
    /// assignments, `SetRange` and `SetCurrentKey` there.
    touched: Rc<Cell<bool>>,
    /// The call reads the record first (`Delete`, [`Session::rec_at_ext_before_call`]).
    read_first: bool,
    /// The session's watch list, which holds `touched` while this call lives (`Session::ext_before_watch`).
    watch: ExtBeforeWatch,
}

/// The measured call ended, by its own trigger or by an error before it: its watch entry goes.
impl Drop for AtCall {
    fn drop(&mut self) {
        self.watch
            .borrow_mut()
            .retain(|(_, t, _)| !Rc::ptr_eq(t, &self.touched));
    }
}

/// Whether a routine of table object `table` or of one of its table extensions names that object's xRec, or passes it to a
/// `var` parameter. xRec exists only in that code, so when none names it no read of it can happen.
fn table_code_names_xrec(program: &al_ir::Program, table: usize) -> bool {
    let objects = &program.objects;
    let base_slot = objects[table].xrec_slot;
    let exts = crate::table_facts::extensions_of(program, table);
    std::iter::once(table).chain(exts.iter().copied()).any(|o| {
        let own_slot = objects[o].xrec_slot;
        objects[o].routines.iter().any(|routine| {
            let mut found = false;
            al_ir::types::for_each_expr_post(routine.body.stmts(), &mut |x| {
                found |= crate::pages::validate_xrec::expr_names_slot(x, own_slot, base_slot);
            });
            found
        })
    })
}

/// The view facts XebXRecAfterExtBeforeTrigger.al:22-103, :229-290 hold at the call and that its extension and subscribers do
/// not change: a normal record of the session company, no marks, not MarkedOnly, no adhoc key, ascending order.
fn view_as_measured(r: &RecordState) -> bool {
    !r.temporary
        && r.company.is_none()
        && r.marks.is_empty()
        && !r.marked_only
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
}

impl Session {
    /// [`table_code_names_xrec`] of table object `table`, computed once per table.
    pub(crate) fn table_code_names_xrec(&self, table: usize) -> bool {
        let program = &self.engine.program;
        *self.engine.table_facts[table]
            .xrec_named
            .get_or_init(|| table_code_names_xrec(program, table))
    }

    pub(crate) fn table_extended(&self, t: &TableDef) -> bool {
        self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .is_some_and(|s| !s.extensions.is_empty())
    }

    /// Rec at the call, taken before the `OnBefore...Event` subscribers run, when the call is of the measured shape: `None`
    /// keeps main's xRec (a call that runs no trigger (`run` false), no extension declares `before`, the table declares no
    /// `own` trigger, or another call shape). `read_first`: the probe measures the call only on a record that was read
    /// before it (`Delete`: RunDelete at XebXRecAfterExtBeforeTrigger.al:268-290 Gets the row first).
    pub(crate) fn rec_at_ext_before_call(
        &mut self,
        t: &TableDef,
        run: bool,
        before: &str,
        own: &str,
        read_first: bool,
        rec: &Rec,
    ) -> Option<AtCall> {
        let declared = self.ext_triggers(t, before).len();
        if !run || declared == 0 || self.table_trigger(t, own).is_none() {
            return None;
        }
        // XebXRecAfterExtBeforeTrigger.al:22-103, :229-290: one table extension declaring the trigger, no filters, the primary
        // key, filter group 0 and the view facts of `view_as_measured`.
        let extensions = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .map_or(0, |s| s.extensions.len());
        let r = rec.borrow();
        let measured = extensions == 1
            && declared == 1
            && view_as_measured(&r)
            && r.filters.is_empty()
            && r.key == 0
            && r.filter_group == 0
            && (r.position.is_some() || !read_first);
        if !measured {
            return None;
        }
        let xrec_named = self.table_code_names_xrec(t.object as usize);
        let touched = Rc::new(Cell::new(false));
        self.ext_before_watch
            .borrow_mut()
            .push((Rc::as_ptr(rec) as usize, touched.clone(), WatchedBy::ExtBeforeCall));
        Some(AtCall {
            fields: r.fields.to_vec(),
            position: r.position.clone(),
            xrec_named,
            touched,
            read_first,
            watch: self.ext_before_watch.clone(),
        })
    }

    /// Notes that a record method `method` ran on `rec`, or a whole record or a filter was written into it (`method` `None`),
    /// as `Session::note_record_touch` (running_call_xrec.rs) reports it: on a call of the measured shape still in its subscribers or the
    /// extension's trigger, every method but the ones its probe runs ([`WatchedBy`]) sets the call's `touched` flag.
    pub(crate) fn note_ext_before_touch(&mut self, method: Option<al_builtins::record_op::RecordOp>, rec: &Rec) {
        use al_builtins::record_op::RecordOp;
        let view_only = matches!(method, Some(RecordOp::SetRange | RecordOp::SetCurrentKey));
        let read = matches!(
            method,
            Some(RecordOp::GetFilters | RecordOp::MarkedOnly | RecordOp::CurrentKey | RecordOp::Count)
        );
        let handle = Rc::as_ptr(rec) as usize;
        for (h, touched, by) in self.ext_before_watch.borrow().iter() {
            if *h != handle {
                continue;
            }
            match by {
                WatchedBy::InsertDeleteCall(cell, view) => {
                    let kept = view_only || read || cell.measured(method);
                    let at_rest = self.shared_views.at_rest();
                    let one_view = method.is_some_and(|m| view.method_on_rec(m, kept, at_rest));
                    if !kept && !one_view {
                        touched.set(true);
                    }
                }
                WatchedBy::ExtBeforeCall if view_only => {}
                WatchedBy::ExtBeforeCall => touched.set(true),
            }
        }
    }

    /// xRec of the table's own trigger after the extension's `OnBefore...` trigger ran: the fields of `at`, the view of Rec now
    /// (XebXRecAfterExtBeforeTrigger.al:590 SetRange, :627 SetCurrentKey, :839). Measured when no record method but `SetRange` and
    /// `SetCurrentKey` and no whole-record write ran on Rec ([`AtCall::touched`]), the view facts of `view_as_measured` still
    /// hold, the trigger left filter group 0, every filter of Rec is in group 0 and Rec is on the row of the call; else the mark
    /// [`XREC_AFTER_EXT_BEFORE_UNMEASURED`].
    pub(crate) fn xrec_after_ext_before(mut at: AtCall, rec: &Rec) -> Rec {
        let measured = {
            let r = rec.borrow();
            !at.touched.get()
                && view_as_measured(&r)
                && r.filter_group == 0
                && r.filters.iter().all(|f| f.group == 0)
                && match (&r.position, &at.position) {
                    (None, None) => true,
                    // Delete only: Rec was on a row at the call and the runner's `SetRange` forgot it (op_inner.rs
                    // `RecordOp::SetRange`): Get, then the extension's SetRange, then Delete(true) is
                    // XebXRecAfterExtBeforeTrigger.al:268-290, :839. No cell measures Insert on a row with that SetRange. Every
                    // other record method and whole-record write on Rec sets `touched`.
                    (None, Some(_)) => at.read_first,
                    (Some(now), Some(then)) => Rc::ptr_eq(now, then) || Self::same_values(now, then),
                    _ => false,
                }
        };
        let x = Self::xrec_handle(rec, std::mem::take(&mut at.fields));
        if measured {
            if at.xrec_named {
                assume(Assumption::XRecInsertDeleteCall);
            }
        } else {
            x.borrow_mut().unpinned_buffer = Some(XREC_AFTER_EXT_BEFORE_UNMEASURED);
        }
        x
    }

    /// Runs the table extension trigger `name` (an insert or delete trigger) of every extension of `t` with an xRec whose reads
    /// refuse (see the module comment), marked with `miss`.
    pub(crate) fn run_ext_trigger_unmeasured_xrec(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
        miss: ExtXrecMiss,
    ) -> Result<(), Signal> {
        if !self.table_extended(t) {
            return Ok(());
        }
        let x = self.page_insert_ext_xrec(name, rec, miss).unwrap_or_else(|| {
            let x = Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec());
            x.borrow_mut().unpinned_buffer = Some(miss.mark());
            x
        });
        self.ext_xrec_triggers += 1;
        let r = self.run_ext_trigger(t, name, rec, Some(&x));
        self.ext_xrec_triggers -= 1;
        r
    }

    /// The mark of the xRec of a procedure called on `rc` (a record of table `table`) while a table extension's insert or delete
    /// trigger runs on it (`running_call_xrec.rs`), or `None` when none runs: the trigger's [`ExtXrecMiss`] mark, or
    /// [`ExtXrecMiss::ProcOfTrigger`] in a measured call (the trigger's xRec marked `XREC_OF_INSERT_DELETE_CALL`). A counter
    /// (`Session::ext_xrec_triggers`) keeps the scan off the calls made while no such trigger runs.
    pub(super) fn ext_trigger_xrec_running(&self, table: usize, rc: &Rec) -> Option<&'static str> {
        if self.ext_xrec_triggers == 0 {
            return None;
        }
        let served = super::insert_delete_xrec::XREC_OF_INSERT_DELETE_CALL;
        self.running_xrecs(table, rc)
            .iter()
            .find_map(|(_, x)| match x.borrow().unpinned_buffer {
                Some(w) if ExtXrecMiss::is_mark(w) => Some(w),
                Some(crate::crm::XREC_OF_CRM_TRIGGER) => Some(crate::crm::XREC_OF_CRM_TRIGGER),
                Some(w)
                    if w == served
                        || w == super::page_insert_xrec::XREC_OF_PAGE_INSERT
                        || w == super::page_insert_xrec::XREC_OF_PART_INSERT =>
                {
                    Some(ExtXrecMiss::ProcOfTrigger.mark())
                }
                // A Validate holds the xRec of a card's insert trigger (`lend_card_xrec` took its mark off): the trigger
                // still runs, so a procedure called on Rec outside the measured chain keeps main's answer.
                None if self.card_xrec_lent(x) => Some(ExtXrecMiss::ProcOfTrigger.mark()),
                _ => None,
            })
    }
}

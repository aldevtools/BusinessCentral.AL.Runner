//! The static `Page.Run` and `Page.RunModal` of a List without a source table: which call is one corpus PR 2024 measured
//! (tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829 "LT SLR Tests").
//!
//! One struct, [`SourcelessListFacts`], holds every fact the answer depends on: the page ([`NoSourceListEditable`]), the call
//! as its call site declares it ([`StaticRunArgs`], read from the IR when the routine is compiled) and as it ran
//! ([`StaticRunCall`], kept on the page state from the call to the hand-back), and who closed the page ([`CloseOrigin`]).
//! One predicate, [`SourcelessListFacts::measured`], compares each fact with the probe's cells by equality. The two readers
//! ask only it: the record check before the open ([`Session::sourceless_list_record_check`]) and the hand-back after the
//! handler ([`Session::sourceless_hand_back`]). A call that is no measured cell keeps what main did: its own answer before
//! the open, and a refusal at the hand-back where main panicked reading the page's Rec.
//! Entry points: `StaticRunArgs::of_site`, `Session::sourceless_list_record_check`, `Session::sourceless_hand_back`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::BuiltinId;

/// The `Editable` values of a List over no table that corpus PR 2024 measured for a static run.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum NoSourceListEditable {
    /// No Editable property (the pins of corpus:"LT PNS Events"/NoSourceList_RunModal_OK_EventLog are this page).
    Unset,
    /// `Editable = false`.
    False,
}

/// The page argument as the call site declares it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum PageArg {
    /// An Integer: a constant (`Page::"X"`, a number), a variable declared Integer or the result of a procedure of the
    /// routine's object declared to return Integer.
    Integer,
    /// A page name, a Variant, an expression or a variable the routine does not declare.
    Other,
}

/// The record argument as the call site declares it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum RecordArg {
    /// The call names no record.
    Absent,
    /// A variable declared `Record`, a local or a global of the routine's object.
    RecordVariable,
    /// A Variant (whatever it holds), a RecordRef, an expression, or a variable of another object.
    Other,
}

/// The arguments of one static `Page.Run` or `Page.RunModal` as its call site declares them (`BuiltinSite::static_run`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct StaticRunArgs {
    pub page: PageArg,
    pub record: RecordArg,
    /// The call has a third argument, the field.
    pub field: bool,
}

impl StaticRunArgs {
    /// The declared arguments of a call of builtin `id` with `args` as written; `declared` is the declared type of a
    /// variable of the routine and `returns(object, routine)` the declared return type of a procedure. `None` for every
    /// builtin but the static `Page.Run` and `Page.RunModal`.
    pub(crate) fn of_site<'t>(
        id: BuiltinId,
        args: &[ir::Arg],
        declared: impl Fn(&ir::Place) -> Option<&'t RtType>,
        returns: impl Fn(usize, usize) -> Option<&'t RtType>,
    ) -> Option<StaticRunArgs> {
        if !al_builtins::pagebuiltins::is_static_run(id.name()) {
            return None;
        }
        let variable = |a: &ir::Arg| match a {
            ir::Arg::Value(ir::Expr::Load(p)) | ir::Arg::Ref(p) => declared(p),
            ir::Arg::Value(_) => None,
        };
        let page = match args.first() {
            Some(ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(_)))) => PageArg::Integer,
            Some(a) if matches!(variable(a), Some(RtType::Integer)) => PageArg::Integer,
            Some(ir::Arg::Value(ir::Expr::Call {
                object,
                routine,
                instance: None,
                try_call: false,
                ..
            })) if matches!(returns(*object, *routine), Some(RtType::Integer)) => PageArg::Integer,
            _ => PageArg::Other,
        };
        let record = match args.get(1) {
            None => RecordArg::Absent,
            Some(a) if matches!(variable(a), Some(RtType::Record(..))) => RecordArg::RecordVariable,
            Some(_) => RecordArg::Other,
        };
        Some(StaticRunArgs {
            page,
            record,
            field: args.len() > 2,
        })
    }
}

/// `Page.Run` or `Page.RunModal`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum RunMethod {
    Run,
    RunModal,
}

/// The record the call handed, as it was when the call ran.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum HandedRecord {
    None,
    /// A record of the database with no filter, no mark and no other company.
    PlainDatabase,
    /// A temporary, filtered or marked record, one of another company, or the record of a RecordRef.
    Other,
}

impl HandedRecord {
    pub(in crate::pages) fn of(record: Option<&Rec>) -> HandedRecord {
        let Some(r) = record else {
            return HandedRecord::None;
        };
        let r = r.borrow();
        let plain = !r.temporary && r.filters.is_empty() && r.marks.is_empty() && !r.marked_only && r.company.is_none();
        if plain {
            HandedRecord::PlainDatabase
        } else {
            HandedRecord::Other
        }
    }
}

/// One static run, from its call site to the hand-back (`PageState::static_call`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) struct StaticRunCall {
    pub args: StaticRunArgs,
    pub method: RunMethod,
    /// The caller uses the return value.
    pub result_used: bool,
    /// The page id the call gave is 0 (the page comes from the record's table).
    pub id_zero: bool,
    pub record: HandedRecord,
    /// Install code with no client scope ran it (`Session::install_run_without_client`).
    pub install: bool,
}

/// Who closed the page of a static run, and with what.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum CloseOrigin {
    /// The page never opened.
    NotOpened,
    /// An OK action invoked on the TestPage closed it in lookup mode.
    InvokedOk,
    /// A Cancel action invoked on the TestPage closed it in lookup mode.
    InvokedCancel,
    /// Anything else: the platform after a handler that invoked nothing, page code, `TestPage.Close()`, another action, a
    /// page still open.
    Other,
}

impl CloseOrigin {
    fn of(s: &PageState) -> CloseOrigin {
        match (s.open, s.closed_by, s.result.as_deref()) {
            (false, None, None) => CloseOrigin::NotOpened,
            (false, Some(ClosedBy::Action), Some("LookupOK")) => CloseOrigin::InvokedOk,
            (false, Some(ClosedBy::Action), Some("LookupCancel")) => CloseOrigin::InvokedCancel,
            _ => CloseOrigin::Other,
        }
    }
}

/// A cell of corpus PR 2024.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum MeasuredCell {
    /// A Record variable of the database handed to the page: `The table IDs do not match.` before anything opens
    /// (Unset_RunModalIdRec_ResultUsed_NoRow_TableIdMismatch, _ResultUsed_WithRow_, _Statement_, _InIf_,
    /// Unset_RunIdRec_TableIdMismatch, and the same five for False; `assumption sourceless-list-record-table-mismatch`).
    RecordTableMismatch,
    /// `Page.RunModal(Id)` of the List with `Editable = false`, its result used, closed by the OK or the Cancel the handler
    /// invoked (False_RunModalId_OK_ActionAndEventLog, False_RunModalId_Cancel_ActionAndEventLog;
    /// `assumption sourceless-list-readonly-runmodal`).
    ReadonlyRunModal,
}

/// Every fact the answer of a static run of a List over no table depends on.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) struct SourcelessListFacts {
    /// `None`: not the probe's page (`Session::no_source_static_list`).
    pub editable: Option<NoSourceListEditable>,
    pub call: StaticRunCall,
    pub close: CloseOrigin,
}

impl SourcelessListFacts {
    /// The cell of corpus PR 2024 these facts are, each fact by equality with what the probe ran; `None` for every other
    /// combination.
    pub(in crate::pages) fn measured(&self) -> Option<MeasuredCell> {
        use NoSourceListEditable::{False, Unset};
        let StaticRunCall {
            args: StaticRunArgs { page, record, field },
            method,
            result_used,
            id_zero,
            record: handed,
            install,
        } = self.call;
        // The facts every cell shares: `Page::"..."` as the page (an Integer, not 0), no field argument, not install code.
        if (page, id_zero, field, install) != (PageArg::Integer, false, false, false) {
            return None;
        }
        match (self.editable, method, result_used, record, handed, self.close) {
            // The probe ran RunModal with its result used, as a statement and in an `if`, and Run as a statement.
            (
                Some(Unset | False),
                RunMethod::Run | RunMethod::RunModal,
                true | false,
                RecordArg::RecordVariable,
                HandedRecord::PlainDatabase,
                CloseOrigin::NotOpened,
            ) => Some(MeasuredCell::RecordTableMismatch),
            (
                Some(False),
                RunMethod::RunModal,
                true,
                RecordArg::Absent,
                HandedRecord::None,
                CloseOrigin::InvokedOk | CloseOrigin::InvokedCancel,
            ) => Some(MeasuredCell::ReadonlyRunModal),
            _ => None,
        }
    }
}

impl Session {
    /// The `Editable` of a List over no table that a static `Page.Run` or `Page.RunModal` runs, when it is one of the two values
    /// the probe of corpus PR 2024 measured (`Unset`, `False`); a List with Editable = true, a property, a control other than a field or a page extension the probe pages lacked, another page type, a page with a
    /// source table and a request page give `None` and keep what they had.
    fn no_source_static_list(&self, st: &St) -> Option<NoSourceListEditable> {
        if !self.no_source_of(st, &["list"]) {
            return None;
        }
        let object = st.borrow().object as usize;
        let only_measured_properties = self.engine.program.objects[object].properties.iter().all(|(k, _)| {
            ["PageType", "ApplicationArea", "UsageCategory", "Editable"]
                .iter()
                .any(|p| k.eq_ignore_ascii_case(p))
        });
        // The probe pages had field controls only and no page extension; a part, an action, a group or an extension may add an
        // open or close trigger or an action the probe did not run.
        let only_measured_layout = self.engine.program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| p.extensions.is_empty() && p.controls.iter().all(|c| c.kind == al_ir::ControlKind::Field));
        if !only_measured_properties || !only_measured_layout {
            return None;
        }
        match self.object_property(object, "Editable") {
            None => Some(NoSourceListEditable::Unset),
            Some(v) if v.eq_ignore_ascii_case("false") => Some(NoSourceListEditable::False),
            Some(_) => None,
        }
    }

    /// The facts of the static run of `st` as they are now; `None` when no static run of a compiled call site opened it.
    fn sourceless_list_facts(&self, st: &St) -> Option<SourcelessListFacts> {
        let (call, close) = {
            let s = st.borrow();
            (s.static_call?, CloseOrigin::of(&s))
        };
        Some(SourcelessListFacts {
            editable: self.no_source_static_list(st),
            call,
            close,
        })
    }

    fn sourceless_list_cell(&self, st: &St) -> Option<MeasuredCell> {
        self.sourceless_list_facts(st).and_then(|f| f.measured())
    }

    /// A static `Page.Run` or `Page.RunModal`, checked before anything opens: the `RecordTableMismatch` cell raises BC's
    /// error, before a trigger, an event or the handler runs. Every other call goes on as on main.
    pub(in crate::pages) fn sourceless_list_record_check(&self, st: &St) -> Result<(), Signal> {
        if self.sourceless_list_cell(st) != Some(MeasuredCell::RecordTableMismatch) {
            return Ok(());
        }
        assume(Assumption::SourcelessListRecordTableMismatch);
        Err(table_id_mismatch())
    }

    /// After the TestPage handler of a static `Page.RunModal` whose result is used ran, over a page with no table: main read the
    /// page's Rec for the hand-back (`empty_open_hand_back`) and panicked for `Page.RunModal(0, Rec)` and for a List with
    /// `Editable = false`. The `ReadonlyRunModal` cell answers as the pinned List with Editable unset does: OK reads LookupOK,
    /// Cancel LookupCancel with one more OnAfterGetCurrRecord pair after the handler. The rest of what main panicked on stays
    /// not run: a page name, a record or a field argument, a Variant, a page the platform or page code closed.
    pub(in crate::pages) fn sourceless_hand_back(&self, st: &St) -> Result<(), Signal> {
        let (static_lookup, zero) = {
            let s = st.borrow();
            (
                s.lookup && s.lookup_kind == LookupKind::StaticRunModal && !s.statement_run,
                s.lookup_page_from_table,
            )
        };
        let object = st.borrow().object as usize;
        let list = self.engine.object_facts[object].page_type == Some(al_ir::PageType::List);
        let readonly = self
            .object_property(object, "Editable")
            .is_some_and(|v| v.eq_ignore_ascii_case("false"));
        let main_read_rec = static_lookup
            && !self.has_source(st)
            && (zero || list && readonly && self.object_property(object, "SourceTableTemporary").is_none());
        if !main_read_rec {
            return Ok(());
        }
        if self.sourceless_list_cell(st) == Some(MeasuredCell::ReadonlyRunModal) {
            assume(Assumption::SourcelessListReadonlyRunmodal);
            return Ok(());
        }
        unsupported(
            "the hand-back of Page.RunModal over a page without a source table, other than the measured read-only List (not pinned)",
        )
    }
}

#[cfg(test)]
#[path = "sourceless_list_call_tests.rs"]
mod tests;

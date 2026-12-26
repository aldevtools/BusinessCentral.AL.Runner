//! The by-value calls no other rule of `records/by_value_view.rs` names (`Session::measured_callee`) whose copy still has the
//! view of a fresh record: an interface call, and a procedure of a page, a report, a table or a table extension called from
//! code or with a source the other rules leave out. Business Central gives every by-value Record parameter a record variable
//! of its own; which object calls and which is called changes nothing in any cell. Entry point: `Session::fresh_call`.

use super::{ByValueCall, Dispatch, Rec, fetched_row, group0_declared_view, normal_field};
use crate::Session;
use al_builtins::value::RecordState;
use al_ir::{ObjKind, TableType};

impl Session {
    /// Whether table object `object` is an application table: an id below 2000000000 (the platform's system and virtual
    /// tables start there) with no TableType or `TableType = Normal`.
    pub(crate) fn application_table(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .id
            .is_some_and(|id| id < 2_000_000_000)
            && matches!(
                self.engine.object_facts[object].table_type,
                None | Some(TableType::Normal)
            )
    }

    /// Whether `call` hands `source` (its state: `s`) in a shape the cells of assumptions `by-value-callee-view` and, with a
    /// SetLoadFields and a read, `by-value-load-fields-after-read` measure, each fact by equality:
    /// - The record is of an application table ([`Session::application_table`]): no cell hands a system, virtual or
    ///   external table, so those keep main's answer.
    /// - The callee is a procedure of a codeunit, called by name or through an interface (`Interface_*`).
    /// - Or it is a procedure of a page, a report, a table or a table extension (`PageCallee_*`, `ReportCallee_*`,
    ///   `TableCallee_*`, `TableExtCallee_*`, `OwnTableLocal_ToOwn_*`, `OwnTableRec_ToOwn_UpdLock`), called from a procedure
    ///   (no trigger), neither routine with an attribute ([`Session::hand_on_routines_plain`]), with any record but xRec. A
    ///   page extension, report extension, XmlPort or query as the callee has no cell (al-runner issue 11309).
    /// - The caller's view has one or more filters, each on a Normal field, and is one [`group0_declared_view`] names. A
    ///   record without a filter keeps main's answer.
    /// - The caller stands on the primary key, or has a SetLoadFields and the row as a read left it ([`fetched_row`]): the
    ///   cells with a declared key are the loaded ones (`*_Loaded`). No SetAutoCalcFields. The caller's ReadIsolation is no
    ///   fact: the copy is at Default (`default_read_isolation`).
    pub(super) fn fresh_call(&self, call: &ByValueCall, source: &Rec, s: &RecordState) -> bool {
        let callee = &self.engine.program.objects[call.callee];
        let table = self.engine.program.objects[s.table as usize].table.as_ref();
        let callee_measured = match callee.kind {
            ObjKind::Codeunit => true,
            ObjKind::Page | ObjKind::Report | ObjKind::Table | ObjKind::TableExtension => {
                self.frame_back(0).is_some_and(|(_, r, _)| !r.is_trigger)
                    && self.hand_on_routines_plain(call)
                    && !call.rec_is(callee.xrec_slot, source)
            }
            _ => false,
        };
        let loads = s.load.list.request_noted().is_some();
        matches!(call.dispatch, Dispatch::Direct | Dispatch::Interface)
            && callee_measured
            && self.application_table(s.table as usize)
            && (s.key == 0 || loads)
            && s.unpinned_buffer.is_none()
            && !s.filters.is_empty()
            && s.filters.iter().all(|f| normal_field(table, f.field))
            && group0_declared_view(s)
            && (!loads || fetched_row(s))
            && s.auto_calc.is_empty()
    }
}

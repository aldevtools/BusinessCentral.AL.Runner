//! The by-value calls no other rule of `records/by_value_view.rs` names (`Session::measured_callee`) whose copy still has the
//! view of a fresh record: an interface call, and a procedure of a page, a report, a table or a table extension called from
//! code or with a source the other rules leave out. Business Central gives every by-value Record parameter a record variable
//! of its own; which object calls and which is called changes nothing in any cell. Entry points: `Session::fresh_call`, and
//! `Session::flow_filtered_page_call` for a record with a FlowFilter handed to a ListPart page's procedure.

use super::{ArgOrigin, ByValueCall, Dispatch, Rec, fetched_row, group0_declared_view, normal_field, page_trigger};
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
        let loads = s.load.list.request().is_some();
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

    /// Whether `call` hands `source` (its state: `s`), a record with a filter on a FlowFilter field, in a shape the cells
    /// of assumption `by-value-page-flowfilter` measure (corpus PR 3333, merged, not pinned yet, and corpus PR 3348, open, record/filters/ByValuePagePartProcedureView.al;
    /// al-runner issue 13037), each fact by equality. The copy has the view of a fresh record in every cell.
    /// - The callee is a procedure with one parameter and no attribute (or `[Obsolete]` alone, from a test method), called by name, of a ListPart page with
    ///   `SourceTableTemporary`.
    /// - The caller is a procedure of a Card page, or its field's OnValidate trigger handing the page's `Rec`, with no
    ///   attribute, reaching the part by `CurrPage`; or a method of a test codeunit with `[Test]` alone, handing a plain
    ///   local to a page variable.
    /// - The record is of an application table (a plain local of the calling routine, or a page's own `Rec`); its filters are on one or two FlowFilters and at most one
    ///   other, on the field that is the whole primary key (or, from a field's OnValidate, that other filter alone), in the view [`group0_declared_view`] names on the primary key, with no SetLoadFields or
    ///   SetAutoCalcFields and no ReadIsolation.
    pub(super) fn flow_filtered_page_call(&self, call: &ByValueCall, s: &RecordState, index: usize) -> bool {
        let objects = &self.engine.program.objects;
        let callee = &objects[call.callee];
        let facts = &self.engine.object_facts;
        let table = objects[s.table as usize].table.as_ref();
        let field = |i: usize| table.and_then(|t| t.fields.get(i));
        let page_rec = call.origin(index) == ArgOrigin::CallerPageRec;
        let local = call.plain_local(index);
        // A callee's [Obsolete] is measured from a test method alone.
        let obsolete_at_most = match callee.routines[call.routine].attributes.as_slice() {
            [] => true,
            [a] => a.name.eq_ignore_ascii_case("Obsolete"),
            _ => false,
        };
        // A card reaches its own part by `CurrPage`; a test method a page variable.
        let caller_measured = self.frame_back(0).is_some_and(|(o, r, _)| match objects[o].kind {
            ObjKind::Page => {
                call.own_part
                    && facts[o].page_type_lower() == "card"
                    && r.attributes.is_empty()
                    && callee.routines[call.routine].attributes.is_empty()
                    && if r.is_trigger {
                        page_rec && page_trigger(r, "OnValidate", Some("field"))
                    } else {
                        page_rec || local
                    }
            }
            ObjKind::Codeunit => {
                !call.own_part
                    && local
                    && obsolete_at_most
                    && matches!(r.attributes.as_slice(), [a] if a.name.eq_ignore_ascii_case("Test"))
            }
            _ => false,
        });
        let (flow, other): (Vec<_>, Vec<_>) = s
            .filters
            .iter()
            .partition(|f| field(f.field).is_some_and(|d| d.flow_filter));
        let flow = flow.len();
        let from_trigger = self.frame_back(0).is_some_and(|(_, r, _)| r.is_trigger);
        matches!(call.dispatch, Dispatch::Direct)
            && callee.kind == ObjKind::Page
            && facts[call.callee].page_type_lower() == "listpart"
            && self
                .object_property(call.callee, "SourceTableTemporary")
                .is_some_and(|v| v.eq_ignore_ascii_case("true"))
            && callee.routines[call.routine].params == 1
            && caller_measured
            && self.application_table(s.table as usize)
            && s.unpinned_buffer.is_none()
            && s.key == 0
            && s.read_isolation.assigned() == 0
            && s.load.list.request().is_none()
            && s.auto_calc.is_empty()
            // No FlowFilter: a filter on the primary key alone, from the field's OnValidate.
            && (matches!(flow, 1 | 2) || (flow == 0 && other.len() == 1 && page_rec && from_trigger))
            && other
                .iter()
                .all(|f| table.and_then(|t| t.keys.first()).is_some_and(|key| *key == [f.field]))
            && group0_declared_view(s)
    }
}

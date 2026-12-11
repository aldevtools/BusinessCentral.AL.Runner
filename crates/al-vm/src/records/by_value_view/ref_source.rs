//! The one owner of `RecordState::by_value_ref_source` (assumption `by-value-ref-keyindex-blob-calcfield`, al-runner
//! issue 10452): which by-value copy answers RecordRef.KeyIndex and the Blob FieldRef.CalcField through a RecordRef,
//! though its view is not pinned. Entry: [`Session::ref_source_step`], asked at each measured step; the reader is
//! [`served_member`] (by `by_value_ref_gate`).
//!
//! The rule is the same at every copy of a record state: the copy does NOT have the grant. `Clone` of the field gives
//! `false` (al-builtins `ByValueRefSource`), so a parameter binding, `:=` to a Record or a Variant, an array element and
//! every copy path added later lose it without any code here. A copy of a RecordRef (`:=`, through a Variant, a by-value
//! RecordRef parameter) is no copy of the record: it shares the record state (`recordref_variant::own_copy`) and so the
//! grant; cells `EventStep_RefAssign`, `EventStep_RefThroughVariant` and `EventStep_RefTableParameter` measure it. A step gets it only by a row of
//! [`RefStep`], and each row names the cell of corpus PR 2040 that measures that source or step. The mark of the copy
//! stays main's (`BY_VALUE_VIEW`, `BY_VALUE_EVENT_READS`): every other reader of the mark answers as on main.

use super::*;
use al_builtins::value::ByValueRefSource;

/// The object kinds whose procedure, called by name from a codeunit, is a measured source: the callee kinds of cells
/// `ProcedureRef_Group1View`, `TableProc_RowProcRow_Group1`, `TableExtensionProc_Group1`, `PageProc_Group1`,
/// `ReportProc_Group1` and `XmlPortProc_Group1` of corpus PR 2040 (a query has no procedure to call).
const SERVED_CALLEES: &[ObjKind] = &[
    ObjKind::Codeunit,
    ObjKind::Table,
    ObjKind::TableExtension,
    ObjKind::Page,
    ObjKind::Report,
    ObjKind::XmlPort,
];

/// A step that copies a record state and that a cell of corpus PR 2040 measures. A copy by any other step has no row
/// here and so no grant.
pub(crate) enum RefStep<'a> {
    /// The copy is bound to the by-value parameter `index` (of type `param`) of `call`
    /// (`Session::record_param_copy`): a source ([`Session::source_measured`]) when the caller's record has no mark, a
    /// hand-off of a granted copy ([`Session::hand_off_measured`]) when it has a by-value mark.
    Param {
        param: &'a RtType,
        call: &'a ByValueCall<'a>,
        index: usize,
    },
    /// The copy of a temporary record bound to a stored Record parameter `index` of `call`
    /// (`Session::temporary_into_stored_param`). Measured for an event subscriber's parameter (`EventRef_TemporaryRecord`,
    /// `EventRef_TemporaryRecord_RowStored`, `_RowNotStored`) and an interface procedure's
    /// (`InterfaceRef_TemporaryRecord_RowStored`, `_RowNotStored`).
    TemporaryParam { call: &'a ByValueCall<'a>, index: usize },
    /// The target of record method `0` with the granted copy as its argument (`Session::by_value_view_marks`). Measured
    /// for `Copy` (`EventRef_CopyOfParameter`); CopyFilters has no cell.
    RecordMethod(RecordOp),
    /// The record a RecordRef takes by GetTable, from a Variant that holds the copy (every cell: `"BVK Reader".Describe`)
    /// or from the Record parameter (`EventRef_DirectGetTable`), `refs.rs` `gettable_record_copy`.
    GetTable,
    /// The copy `V := Rec` puts into a Variant variable (`Interp::write_as`, an assignment), `Rec` a granted copy: cells
    /// `EventStep_VariantAssign` and `ProcedureStep_VariantAssign`. The write-back of a `var` Variant parameter has no cell.
    VariantAssign,
}

/// Whether member `method` of `kind` (a FieldRef's field is a Blob: `blob_field`) is one of the two the assumption adds
/// for the record `rec` of a RecordRef, whose mark is `why`: the copy has the grant and main's mark of a by-value copy.
pub(super) fn served_member(rec: &RecordState, why: &str, kind: &str, method: &str, blob_field: bool) -> bool {
    rec.by_value_ref_source.0
        && (why == BY_VALUE_VIEW || why == BY_VALUE_EVENT_READS)
        && match kind {
            "RecordRef" => method == "KeyIndex",
            "FieldRef" => method == "CalcField" && blob_field,
            _ => false,
        }
}

impl Session {
    /// Decides the grant of `copy`, the copy `step` made of `source`. `copy` gets it only when it holds a by-value mark
    /// (an unmarked copy answers every member as on main) and `step` is measured for `source`; else it is taken away.
    /// Every site that writes a by-value mark or copies a marked record for a row of [`RefStep`] calls this, and no other
    /// code writes the field.
    pub(crate) fn ref_source_step(&self, source: &RecordState, copy: &mut RecordState, step: RefStep<'_>) {
        let marked = |s: &RecordState| s.unpinned_buffer.is_some_and(by_value_mark);
        let granted = marked(copy)
            && match step {
                RefStep::Param { param, call, index } => match source.unpinned_buffer {
                    None => self.source_measured(call, index),
                    Some(_) => {
                        marked(source) && source.by_value_ref_source.0 && self.hand_off_measured(param, call, index)
                    }
                },
                RefStep::TemporaryParam { call, index } => {
                    source.unpinned_buffer.is_none()
                        && matches!(call.dispatch, Dispatch::Subscriber | Dispatch::Interface)
                        && self.source_measured(call, index)
                }
                RefStep::RecordMethod(method) => method == RecordOp::Copy && source.by_value_ref_source.0,
                RefStep::GetTable | RefStep::VariantAssign => source.by_value_ref_source.0,
            };
        copy.by_value_ref_source = ByValueRefSource(granted);
    }

    /// The assignment `V := Rec` of a record to a Variant variable: `copy` is the by-value copy it stored ([`RefStep::VariantAssign`]).
    pub(crate) fn variant_assign_step(&self, source: &RecordState, copy: &Value) {
        if let Value::Record(c) = copy {
            self.ref_source_step(source, &mut c.borrow_mut(), RefStep::VariantAssign);
        }
    }

    /// Whether the by-value copy of argument `index` of `call`, made of a record without a mark, is a source corpus PR
    /// 2040 measures. Each fact by equality: the Record parameter of an event subscriber of a codeunit's event
    /// ([`EventArg::Measured`] and [`EventArg::PublisherByValue`]), of an interface procedure, or of a procedure of a
    /// callee of [`SERVED_CALLEES`] called by name; the interface call and the call by name from a codeunit (the cells'
    /// test codeunit) with an argument that is neither a page's `Rec` or local or global record nor a table's own local
    /// ([`ArgOrigin::Other`]).
    fn source_measured(&self, call: &ByValueCall, index: usize) -> bool {
        let objects = &self.engine.program.objects;
        let from_codeunit = self.caller_kind() == Some(ObjKind::Codeunit);
        match call.dispatch {
            Dispatch::Subscriber => matches!(call.event_arg(index), EventArg::Measured | EventArg::PublisherByValue),
            Dispatch::Interface => from_codeunit && call.origin(index) == ArgOrigin::Other,
            Dispatch::Direct => {
                from_codeunit
                    && call.origin(index) == ArgOrigin::Other
                    && SERVED_CALLEES.contains(&objects[call.callee].kind)
            }
        }
    }

    /// The kind of the object whose code makes the call a parameter is bound for (the top frame at the binding).
    fn caller_kind(&self) -> Option<ObjKind> {
        self.frames.last().map(|&o| self.engine.program.objects[o].kind)
    }

    /// Whether a granted copy keeps the grant through the hand-off to parameter `index` (of type `param`) of `call`.
    /// The two hand-offs the cells of corpus PR 2040 make, each fact by equality: to a Variant parameter of a codeunit's
    /// procedure called by name from the code of a [`SERVED_CALLEES`] object (every cell's callee, and the subscriber,
    /// hands its parameter to `"BVK Reader".Describe(V: Variant)`); and to a Record parameter of a measured source
    /// ([`Session::source_measured`]: `EventRef_DirectGetTable` hands the subscriber's parameter to
    /// `DescribeDirect(Line: Record)`).
    fn hand_off_measured(&self, param: &RtType, call: &ByValueCall, index: usize) -> bool {
        let objects = &self.engine.program.objects;
        match param {
            RtType::Variant => {
                call.dispatch == Dispatch::Direct
                    && objects[call.callee].kind == ObjKind::Codeunit
                    && self.caller_kind().is_some_and(|k| SERVED_CALLEES.contains(&k))
            }
            _ => self.source_measured(call, index),
        }
    }
}

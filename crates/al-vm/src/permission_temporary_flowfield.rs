//! FlowFields of a temporary record under assigned permission sets: BC reads the CalcFormula table without asking for read
//! permission, on the routes the probe measured (assumption `temporary-record-flowfield-read-unchecked`, al-runner issue
//! 11796). The caller of a FlowField marks such a route as [`Asked::TemporaryHolder`] or [`Asked::TemporaryCall`]; the
//! permission gate asks
//! `Session::temporary_holder_reads`. Entry points: that one, `Session::temporary_call_asked`,
//! `Session::temporary_filter_asked`, `temporary_field_ref_asked`.
//!
//! Measured (BC 27.5, 28.5, 29.0): `Record.CalcFields` from a codeunit (corpus-pr2785:"LT TFF Tests"/TempMethods), a table
//! procedure and `FieldRef.CalcField` and a filter on the FlowField read by `Count` or `FindFirst`
//! (corpus-pr2785:"LT TFF Tests"/TempRoutes), a page trigger (corpus-pr2785:"LT TFF Tests"/PagesAndChain), the sets and row
//! states (corpus-pr2785:"LT TFF Tests"/TempSetsAndRows), a TableType = Temporary record and User as the source
//! (corpus-pr2785:"LT TFF Tests"/MoreNeighbors), a table trigger, an event subscriber, `OnOpenPage`, a page action and a
//! Decimal average (corpus-pr2785:"LT TFF Tests"/OtherCallers), the
//! `FieldRef` and filter routes in table and page code and the system-table holders (corpus-pr2856:"LT TFF Route Tests"). A page control keeps its own rule (BC leaves it off).

use al_builtins::record_op::RecordOp;
use al_ir as ir;

use crate::Session;
use crate::flowfields::{Asked, CalcFrame};
use crate::permission_system_flowfield::SYSTEM_TABLES;
use crate::records::Rec;

/// Whether the record is temporary and of the session's own company (another company is not measured).
fn temporary_here(rec: &Rec) -> bool {
    let r = rec.borrow();
    r.temporary && r.company.is_none()
}

/// `asked` for `FieldRef.CalcField` on `rec`.
pub(crate) fn temporary_field_ref_asked(rec: &Rec) -> Asked {
    if temporary_here(rec) {
        Asked::TemporaryHolder
    } else {
        Asked::Other
    }
}

/// "User", the one system table the probe reads this way.
const USER: u32 = 2_000_000_120;
/// "Access Control" and "Page Data Personalization".
const HOLDERS_OVER_USER: [u32; 2] = [2_000_000_053, 2_000_000_080];

impl Session {
    /// Whether the read of source table `source` (object id; `table` its index) for the FlowFields on `stack` is made for a temporary holder:
    /// the outermost is asked for on a measured route, every further one is the condition of a source row of the one before,
    /// the code making the read is codeunit, table or page code, and the source is an app table of TableType Normal, or User.
    pub(crate) fn temporary_holder_reads(&self, source: u32, table: usize, stack: &[CalcFrame]) -> bool {
        let measured = stack.split_first().is_some_and(|(outer, inner)| {
            matches!(outer.asked, Asked::TemporaryHolder | Asked::TemporaryCall)
                && inner.iter().all(|f| f.asked == Asked::SourceRow)
        });
        let heads = self.engine.program.objects.heads();
        let kinds = [ir::ObjKind::Codeunit, ir::ObjKind::Table, ir::ObjKind::Page];
        measured
            && self.temporary_holder_measured(source, stack)
            && (source < SYSTEM_TABLES || source == USER)
            && matches!(
                self.engine.object_facts[table].table_type,
                None | Some(ir::TableType::Normal)
            )
            // Only the object making the read decides: who called it never makes another shape.
            && self
                .frames
                .last()
                .is_some_and(|&o| kinds.into_iter().any(|k| heads[o].is_kind(k)))
    }

    /// Whether the record that holds the outermost FlowField is of a measured kind: a table of an app on any marked route, or one
    /// of the two system tables over User read by `Record.CalcFields` in a codeunit
    /// (corpus-pr2856:"LT TFF Route Tests"/SystemTableHolder).
    fn temporary_holder_measured(&self, source: u32, stack: &[CalcFrame]) -> bool {
        stack.first().is_some_and(|outer| {
            let head = self.engine.program.objects.heads()[outer.table].id;
            let codeunit_call = outer.asked == Asked::TemporaryCall
                && self
                    .frames
                    .last()
                    .is_some_and(|&o| self.engine.program.objects.heads()[o].is_kind(ir::ObjKind::Codeunit));
            crate::object_ids::declared_id(head).is_ok_and(|holder| {
                holder < SYSTEM_TABLES || (codeunit_call && source == USER && HOLDERS_OVER_USER.contains(&holder))
            })
        })
    }

    /// `asked` for a `CalcFields` of `rec`: [`Asked::TemporaryCall`] for the AL call `Record.CalcFields` on a temporary
    /// record.
    pub(crate) fn temporary_call_asked(&self, rec: &Rec, asked: Asked) -> Asked {
        if temporary_here(rec) && self.is_al_record_call(RecordOp::CalcFields, rec) {
            Asked::TemporaryCall
        } else {
            asked
        }
    }

    /// Who asks for the FlowFields a filter of `rec` is checked against: [`Asked::TemporaryHolder`] for the AL call `Count`
    /// or `FindFirst` on a temporary record, else [`Asked::RecordFilter`].
    pub(crate) fn temporary_filter_asked(&self, rec: &Rec) -> Asked {
        let measured = [RecordOp::Count, RecordOp::FindFirst];
        if temporary_here(rec) && measured.into_iter().any(|m| self.is_al_record_call(m, rec)) {
            Asked::TemporaryHolder
        } else {
            Asked::RecordFilter
        }
    }
}

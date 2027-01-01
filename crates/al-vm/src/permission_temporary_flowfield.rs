//! FlowFields of a temporary record under assigned permission sets: BC reads the CalcFormula table without asking for read
//! permission, on the routes the probe measured (assumption `temporary-record-flowfield-read-unchecked`, al-runner issue
//! 11796). The caller of a FlowField marks such a route as [`Asked::TemporaryHolder`] or [`Asked::TemporaryCall`]; the
//! permission gate asks
//! `Session::temporary_holder_reads`. Entry points: that one, `Session::temporary_call_asked`,
//! `Session::temporary_filter_asked`, `temporary_field_ref_asked`.
//!
//! Also the two reads of a stored record BC makes without that permission (assumption
//! `stored-record-flowfield-read-unchecked`, al-runner issues 12173 and 12174): a filter on the FlowField read by `Count` or
//! `FindFirst` (`Session::stored_filter_reads`), and `CalcFields` of the "User Name" of `Access Control`
//! (`Session::stored_access_control_reads_user`), both measured by corpus-pr2940:"LT SFF Tests" and corpus-pr2856:"LT TFF Route Tests".
//!
//! Measured (BC 27.5, 28.5, 29.0): `Record.CalcFields` from a codeunit (corpus-pr2785:"LT TFF Tests"/TempMethods), a table
//! procedure and `FieldRef.CalcField` and a filter on the FlowField read by `Count` or `FindFirst`
//! (corpus-pr2785:"LT TFF Tests"/TempRoutes), a page trigger (corpus-pr2785:"LT TFF Tests"/PagesAndChain), the sets and row
//! states (corpus-pr2785:"LT TFF Tests"/TempSetsAndRows), a TableType = Temporary record and User as the source
//! (corpus-pr2785:"LT TFF Tests"/MoreNeighbors), a table trigger, an event subscriber, `OnOpenPage`, a page action and a
//! Decimal average (corpus-pr2785:"LT TFF Tests"/OtherCallers), the
//! `FieldRef` and filter routes in table and page code and the system-table holders (corpus-pr2856:"LT TFF Route Tests"). A page control keeps its own rule (BC leaves it off).

use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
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
const ACCESS_CONTROL: u32 = 2_000_000_053;
/// "Access Control" and "Page Data Personalization".
const HOLDERS_OVER_USER: [u32; 2] = [ACCESS_CONTROL, 2_000_000_080];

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
            && self.normal_table(table)
            // Only the object making the read decides: who called it never makes another shape.
            && self
                .frames
                .last()
                .is_some_and(|&o| kinds.into_iter().any(|k| heads[o].is_kind(k)))
    }

    /// Whether the read of source table `source` (object id; `table` its index) for the FlowFields on `stack` is made for a
    /// filter of a stored record: an app table filtering over app tables of TableType Normal, the read made by codeunit or
    /// table code (page code answers differently by version, so it is not served).
    pub(crate) fn stored_filter_reads(&self, source: u32, table: usize, stack: &[CalcFrame]) -> bool {
        let heads = self.engine.program.objects.heads();
        let kinds = [ir::ObjKind::Codeunit, ir::ObjKind::Table];
        stack.split_first().is_some_and(|(outer, inner)| {
            outer.asked == Asked::StoredFilter
                && inner.iter().all(|f| f.asked == Asked::SourceRow)
                && crate::object_ids::declared_id(heads[outer.table].id).is_ok_and(|holder| holder < SYSTEM_TABLES)
        }) && source < SYSTEM_TABLES
            && self.normal_table(table)
            && self
                .frames
                .last()
                .is_some_and(|&o| kinds.into_iter().any(|k| heads[o].is_kind(k)))
    }

    /// Whether the session's `CalcFields` on the stored `Access Control` record `rec` reads "User" for the FlowField on
    /// `stack`: `Record.CalcFields` of one field, called by codeunit code only.
    pub(crate) fn stored_access_control_reads_user(&self, rec: &Rec, source: u32, stack: &[CalcFrame]) -> bool {
        let heads = self.engine.program.objects.heads();
        source == USER
            && {
                let r = rec.borrow();
                !r.temporary && r.company.is_none()
            }
            && matches!(stack, [only] if only.asked == Asked::CalcFields
                && crate::object_ids::declared_id(heads[only.table].id).is_ok_and(|holder| holder == ACCESS_CONTROL))
    }

    /// Whether the record call `method` on `rec` is the measured `Record.CalcFields` of one FlowField over "User" on a stored
    /// `Access Control` record of the session's company by codeunit code: BC asks no read on `Access Control` for it.
    pub(crate) fn access_control_calc_unchecked(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        let table = {
            let r = rec.borrow();
            if r.company.is_some() {
                return false;
            }
            r.table as usize
        };
        let [Value::Integer(pos)] = args else { return false };
        let calc_over_user = self.engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(*pos as usize))
            .and_then(|f| f.calc.as_ref())
            .is_some_and(|c| self.declared_table_id(c.table) == Some(USER));
        method == RecordOp::CalcFields
            && self.declared_table_id(table) == Some(ACCESS_CONTROL)
            && calc_over_user
            && self.is_al_record_call(method, rec)
            && self.called_by_codeunits_only()
    }

    /// Whether the record call is `User.Get` of the session user's own row by codeunit code, which BC refuses without read on
    /// "User" (measured through the Base Application subscriber that a temporary `Access Control` insert runs,
    /// corpus-pr2940:"LT SFF Tests"/TemporaryAccessControlInsertOfTheSessionUserIsRefused).
    pub(crate) fn own_user_get(&self, method: RecordOp, source: u32, rec: &Rec, args: &[Value]) -> bool {
        let heads = self.engine.program.objects.heads();
        method == RecordOp::Get
            && source == USER
            && rec.borrow().company.is_none()
            && matches!(args, [Value::Guid(sid)] if *sid == self.host.identity.user_security_id())
            && self
                .frames
                .last()
                .is_some_and(|&o| heads[o].is_kind(ir::ObjKind::Codeunit))
    }

    fn declared_table_id(&self, table: usize) -> Option<u32> {
        crate::object_ids::declared_id(self.engine.program.objects.heads()[table].id).ok()
    }

    fn normal_table(&self, table: usize) -> bool {
        matches!(
            self.engine.object_facts[table].table_type,
            None | Some(ir::TableType::Normal)
        )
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
    /// or `FindFirst` on a temporary record, [`Asked::StoredFilter`] for the same call on a stored record of the session's
    /// company, else [`Asked::RecordFilter`].
    pub(crate) fn temporary_filter_asked(&self, rec: &Rec) -> Asked {
        let measured = [RecordOp::Count, RecordOp::FindFirst];
        let r = rec.borrow();
        if r.company.is_some() || !measured.into_iter().any(|m| self.is_al_record_call(m, rec)) {
            Asked::RecordFilter
        } else if r.temporary {
            Asked::TemporaryHolder
        } else {
            Asked::StoredFilter
        }
    }
}

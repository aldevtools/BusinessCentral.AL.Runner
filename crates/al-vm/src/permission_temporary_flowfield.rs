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
use al_builtins::value::RtType;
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

    /// Whether `rec`'s pending `Count` or `FindFirst` is a measured one: a stored record of an app table in a fresh view of
    /// the session's company, with one filter, in filter group 0, on a FlowField with the single condition
    /// `<stored source field> = field(<stored field>)`, not negated. An Integer `sum` is measured for both methods from
    /// codeunit and table code (corpus-pr2940:"LT SFF Tests", corpus-pr2856:"LT TFF Route Tests"/TableAndPageCode), an
    /// `exist` for `Count` from codeunit code.
    fn stored_filter_measured(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        let fresh = !r.temporary
            && r.company.is_none()
            && !r.change_company_called
            && !r.marked_only
            && r.marks.is_empty()
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.load.list.request().is_none()
            && r.auto_calc.is_empty()
            && r.security_filtering == 0
            && r.read_isolation.assigned() == 0
            && r.filter_group == 0;
        let [filter] = r.filters.as_slice() else {
            return false;
        };
        let table = r.table as usize;
        if !fresh || filter.group != 0 || self.declared_table_id(table).is_none_or(|id| id >= SYSTEM_TABLES) {
            return false;
        }
        let field_of = |t: usize, pos: usize| {
            let fields = &self.engine.program.objects[t].table.as_ref()?.fields;
            fields.get(pos)
        };
        let Some(field) = field_of(table, filter.field) else {
            return false;
        };
        let Some(calc) = field.calc.as_ref().filter(|c| !c.negate) else {
            return false;
        };
        let [cond] = calc.conds.as_slice() else {
            return false;
        };
        let stored = |t: usize, pos: usize| field_of(t, pos).is_some_and(|f| f.stored);
        let plain_condition =
            matches!(cond.value, ir::CalcValue::Field(own) if stored(table, own)) && stored(calc.table, cond.field);
        let heads = self.engine.program.objects.heads();
        let caller = |kind| self.frames.last().is_some_and(|&o| heads[o].is_kind(kind));
        plain_condition
            && match calc.method {
                ir::CalcMethod::Sum => {
                    field.ty == RtType::Integer && (caller(ir::ObjKind::Codeunit) || caller(ir::ObjKind::Table))
                }
                ir::CalcMethod::Exist => self.is_al_record_call(RecordOp::Count, rec) && caller(ir::ObjKind::Codeunit),
                _ => false,
            }
    }

    /// Whether the read of source table `source` (object id; `table` its index) for the FlowField alone on `stack` is made for
    /// a measured filter of a stored record (`Session::stored_filter_measured`): an app table of TableType Normal.
    pub(crate) fn stored_filter_reads(&self, source: u32, table: usize, stack: &[CalcFrame]) -> bool {
        matches!(stack, [only] if only.asked == Asked::StoredFilter)
            && source < SYSTEM_TABLES
            && self.normal_table(table)
    }

    /// Whether `rec` is a stored `Access Control` record of the session's company holding the session user's "User Security
    /// ID", in a buffer no row was read or copied into, and the session has blank Read on `Access Control` and on "User": the
    /// measured state (the probe assigned the field).
    fn own_access_control_without_read(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        let table = r.table as usize;
        let sid = self.engine.program.objects[table].table.as_ref().and_then(|t| {
            t.fields
                .iter()
                .position(|f| f.name.eq_ignore_ascii_case("User Security ID"))
        });
        let blank = |id| self.table_levels(id).is_some_and(|l| l[0] == 0);
        !r.temporary
            && r.company.is_none()
            && r.position.is_none()
            && r.row_id.is_none()
            && !r.inserted
            && !r.copied_in
            && !r.fields_from_other
            && self.declared_table_id(table) == Some(ACCESS_CONTROL)
            && matches!(sid.and_then(|p| r.fields.get(p)),
                Some(Value::Guid(g)) if *g == self.host.identity.user_security_id())
            && blank(ACCESS_CONTROL)
            && blank(USER)
    }

    /// Whether the session's `CalcFields` on the stored `Access Control` record `rec` reads "User" for the FlowField on
    /// `stack`: `Record.CalcFields` of one field, called by codeunit code only.
    pub(crate) fn stored_access_control_reads_user(&self, rec: &Rec, source: u32, stack: &[CalcFrame]) -> bool {
        source == USER
            && self.own_access_control_without_read(rec)
            && matches!(stack, [only] if only.asked == Asked::CalcFields && self.is_user_name(only.table, only.field))
    }

    /// Whether the record call `method` on `rec` is the measured `Record.CalcFields` of one FlowField over "User" on a stored
    /// `Access Control` record of the session's company by codeunit code: BC asks no read on `Access Control` for it.
    pub(crate) fn access_control_calc_unchecked(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> bool {
        let table = rec.borrow().table as usize;
        let [Value::Integer(pos)] = args else { return false };
        method == RecordOp::CalcFields
            && self.own_access_control_without_read(rec)
            && self.is_user_name(table, *pos as usize)
            && self.is_al_record_call(method, rec)
            && self.called_by_codeunits_only()
    }

    fn declared_table_id(&self, table: usize) -> Option<u32> {
        crate::object_ids::declared_id(self.engine.program.objects.heads()[table].id).ok()
    }

    /// Whether field `pos` of table object `table` is the FlowField "User Name" (the probe measured no other one of
    /// `Access Control` over "User").
    fn is_user_name(&self, table: usize, pos: usize) -> bool {
        self.engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos))
            .is_some_and(|f| f.name.eq_ignore_ascii_case("User Name") && f.calc.is_some())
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
    /// or `FindFirst` on a temporary record, [`Asked::StoredFilter`] for a measured such call on a stored record
    /// (`Session::stored_filter_measured`), else [`Asked::RecordFilter`].
    pub(crate) fn temporary_filter_asked(&self, rec: &Rec) -> Asked {
        let measured = [RecordOp::Count, RecordOp::FindFirst];
        if !measured.into_iter().any(|m| self.is_al_record_call(m, rec)) {
            Asked::RecordFilter
        } else if temporary_here(rec) {
            Asked::TemporaryHolder
        } else if self.stored_filter_measured(rec) {
            Asked::StoredFilter
        } else {
            Asked::RecordFilter
        }
    }
}

//! `RecordRef.Open` of a `TableType = CRM` table, and the record methods `Find`, `CurrentCompany`, `ChangeCompany`, `ReadIsolation`,
//! `SetLoadFields`, `AreFieldsLoaded`, `SetAutoCalcFields` and `CalcFields` on a stored record of one (assumption `crm-open-and-record-reads`): which shapes corpus
//! CrmRecordRefOpen.al (codeunit "REC CrmOpen Tests") and its neighbors measure. Entry points: `crm_open_check`,
//! `crm_record_read_check`.

use super::{MUST_REGISTER, is_stored_crm};
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_fields::ValueMark;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::{FieldDef, TableDef};

/// The search words of `Find` that are measured; without a word it searches the key in the buffer.
const FIND_WORDS: [&str; 8] = ["-", "+", "=", ">", "<", "=>", "=<", "=><"];

impl Session {
    /// `RecordRef.Open` of a CRM table that is not temporary: like the first use of a record it needs the default connection. With none
    /// registered the error is pinned (session-system/TestCrmTableNoConnectionContracts.al:111-118); one that is registered but is not
    /// the default does not help (Open_NotDefault). The rows are the connection's in every company, but what the record says about
    /// another company is not measured.
    pub(crate) fn crm_open_check(&self, other_company: bool) -> Result<(), Signal> {
        if !self.crm_connected() {
            if !self.crm_stores.registered.is_empty() {
                assume(Assumption::CrmOpenAndRecordReads);
            }
            return Err(crate::transactions::al_error_code(MUST_REGISTER, "Argument"));
        }
        if other_company {
            return unsupported("RecordRef.Open of a table with TableType = CRM in another company (not pinned)");
        }
        Ok(())
    }

    /// `RecordRef.Open` of table number `no` in a company that does not exist: BC opens a CRM table all the same (Open_MissingCompany).
    pub(crate) fn crm_open_missing_company_check(&self, no: i64, temp: bool) -> Result<(), Signal> {
        let crm = (self.table_object(no)).is_some_and(|table| self.engine.object_facts[table].crm());
        if crm && !temp && self.crm_connected() {
            return unsupported(
                "RecordRef.Open of a table with TableType = CRM in a company that does not exist (not pinned)",
            );
        }
        Ok(())
    }

    /// The record of a RecordRef just opened belongs to the connection that is the default now (the Reregistered tests, R5 and R6 of
    /// CrmRecordMoveOrder.al).
    pub(crate) fn crm_ref_opened(&self, rec: &Rec) {
        if is_stored_crm(rec) {
            assume(Assumption::CrmOpenAndRecordReads);
            self.open_under_default(rec);
        }
    }

    /// `Find`, `CurrentCompany`, `ChangeCompany`, `ReadIsolation`, `AreFieldsLoaded`, `SetAutoCalcFields` and `CalcFields` on a stored
    /// record of a CRM table: a measured shape marks the assumption and runs as on any table, any other refuses.
    pub(super) fn crm_record_read_check(&self, t: &TableDef, method: RecordOp, args: &[Value]) -> Result<(), Signal> {
        let measured = match method {
            RecordOp::Find => match args {
                [] => true,
                [Value::Text(word)] => FIND_WORDS.contains(&word.as_str()),
                _ => false,
            },
            RecordOp::CurrentCompany => true,
            // A company that does not exist is not measured.
            RecordOp::ChangeCompany => self.crm_company_exists(args)?,
            // The level it was set to is not measured, only the default.
            RecordOp::ReadIsolation => args.is_empty(),
            // A Blob and a FlowFilter are fields of a kind no cell calculates.
            RecordOp::CalcFields => {
                !(args.iter()).any(|a| crm_field(t, a).is_none_or(is_blob) || self.crm_flow_filter(t, a))
            }
            // LockTable of no argument locks nothing a test sees; CountApprox counts the rows.
            RecordOp::LockTable | RecordOp::CountApprox => args.is_empty(),
            RecordOp::SetAutoCalcFields => self.crm_auto_calc_measured(t, args),
            // `load_fields_op` marks it (`note_crm_fields_loaded`), which a RecordRef reaches too.
            RecordOp::AreFieldsLoaded => return Ok(()),
            _ => false,
        };
        if !measured {
            return unsupported(format!(
                "{} on a TableType = CRM table through a table connection: not pinned",
                method.name()
            ));
        }
        assume(Assumption::CrmOpenAndRecordReads);
        Ok(())
    }

    /// Whether the company `ChangeCompany(args)` names is there; no argument and the empty name are the session's.
    fn crm_company_exists(&self, args: &[Value]) -> Result<bool, Signal> {
        match args.first() {
            None => Ok(true),
            Some(name) => match al_builtins::native::text_of(name) {
                Some(name) => Ok(self.resolve_company(&name)?.is_some()),
                None => Ok(false),
            },
        }
    }

    /// `SetAutoCalcFields` of FlowFields. As a function it answers false for a normal field, without an error, and the call sets none of
    /// its fields (Record_SetAutoCalcFieldsMixed_Conn); the runtime raises there, so that form refuses.
    fn crm_auto_calc_measured(&self, t: &TableDef, args: &[Value]) -> bool {
        args.iter().all(|a| {
            crm_field(t, a).is_some_and(|f| !is_blob(f) && (!f.stored || !self.ret_used)) && !self.crm_flow_filter(t, a)
        })
    }

    fn crm_flow_filter(&self, t: &TableDef, position: &Value) -> bool {
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        matches!(position, Value::Integer(p) if schema.and_then(|s| s.fields.get(*p as usize)).is_some_and(|f| f.flow_filter))
    }

    /// The check above for `RecordRef.SetAutoCalcFields`, whose fields are the positions `fields`.
    pub(crate) fn crm_ref_auto_calc_check(&self, rec: &Rec, t: &TableDef, fields: &[Value]) -> Result<(), Signal> {
        if !is_stored_crm(rec) {
            return Ok(());
        }
        if !self.crm_auto_calc_measured(t, fields) {
            return unsupported(
                "RecordRef.SetAutoCalcFields of a field that is no FlowField, on a TableType = CRM table (not pinned)",
            );
        }
        assume(Assumption::CrmOpenAndRecordReads);
        Ok(())
    }

    /// Whether `rec` is of a CRM table, stored or temporary: `SetLoadFields` and `AddLoadFields` ask for nothing there and answer false,
    /// and every read loads the whole row (the SetLoadFieldsThen tests; Conn_StoredRec_SetLoadFields_KeepsEveryFieldLoaded and
    /// TempRec_SetLoadFields_KeepsEveryFieldLoaded of ByValueSubscriberCrmTests.al).
    pub(crate) fn crm_loads_whole_rows(&self, rec: &Rec) -> bool {
        let crm = rec.borrow().crm;
        if crm {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        crm
    }

    /// `AreFieldsLoaded` of `rec`, by the record or by a RecordRef, answers as on any table.
    pub(crate) fn note_crm_fields_loaded(&self, rec: &Rec) {
        if is_stored_crm(rec) {
            assume(Assumption::CrmOpenAndRecordReads);
        }
    }

    /// Whether `rec` is of a CRM table, whose rows BC gives no SystemId: a row has the one the buffer had at Insert, the null Guid when
    /// nothing set it (the SystemId tests), and several rows can have it (SystemIdInsertKeptEmptyTwice). A read of it marks the assumption
    /// (`platform/assumed_value.rs`).
    pub(crate) fn crm_rows_without_system_id(&self, rec: &Rec) -> bool {
        is_stored_crm(rec)
    }

    /// The buffer of `rec`, which an Insert writes as it is: its SystemId rests on the assumption.
    pub(crate) fn mark_crm_system_id(&self, rec: &Rec) {
        let at = self.engine.table_facts[rec.borrow().table as usize].assumed_column;
        let mark = at.and_then(|at| ValueMark::on([at], Assumption::CrmOpenAndRecordReads));
        rec.borrow_mut().fields.set_value_mark(mark);
    }

    /// `method` reads the rows of `rec`: a filter or a sorting on the SystemId reads it in each of them (SystemIdFilter).
    pub(super) fn note_crm_system_id_scan(&self, t: &TableDef, rec: &Rec) {
        let r = rec.borrow();
        let Some(at) = self.engine.table_facts[r.table as usize].assumed_column else {
            return;
        };
        let declared = t.keys.get(r.key).is_some_and(|k| k.contains(&at));
        if declared || r.filters.iter().any(|f| f.field == at) || r.adhoc.as_ref().is_some_and(|(_, k)| k.contains(&at))
        {
            assume(Assumption::CrmOpenAndRecordReads);
        }
    }

    /// The rows of a record that `ChangeCompany` moved: on BC they are the connection's in every company (the ChangeCompanyOther tests),
    /// which the store here does not give.
    pub(super) fn crm_company_check(&self, rec: &Rec) -> Result<(), Signal> {
        if is_stored_crm(rec) && rec.borrow().company.is_some() {
            return unsupported(
                "the rows of a TableType = CRM table after ChangeCompany to another company (not pinned)",
            );
        }
        Ok(())
    }
}

fn crm_field<'t>(t: &'t TableDef, position: &Value) -> Option<&'t FieldDef> {
    match position {
        Value::Integer(p) => t.fields.get(*p as usize),
        _ => None,
    }
}

fn is_blob(f: &FieldDef) -> bool {
    f.ty == RtType::Library("Blob".into())
}

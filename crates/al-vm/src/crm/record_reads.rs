//! `RecordRef.Open` of a `TableType = CRM` table, and the record methods `Find`, `CurrentCompany`, `ChangeCompany`, `ReadIsolation`,
//! `SetLoadFields`, `AreFieldsLoaded`, `SetAutoCalcFields`, `CalcFields`, `CalcSums`, `GetBySystemId` and the record links on a stored
//! record of one (assumption `crm-open-and-record-reads`): which shapes corpus CrmRecordRefOpen.al (codeunit "REC CrmOpen Tests"),
//! CrmRecordLinks.al (codeunit "REC CrmLinks Tests") and their neighbors measure. Entry points: `crm_open_check`,
//! `crm_record_read_check` (a record), `crm_ref_method_check` (a RecordRef or FieldRef that has no record method behind it).

use super::{CrmStore, MUST_REGISTER, is_stored_crm};
use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_fields::ValueMark;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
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

    /// A method that the platform runs on a RecordRef or a FieldRef without the Record method behind it: `GetBySystemId`, the record
    /// links, `CalcField` and `CalcSum`. On a stored record of a CRM table it has the checks of that Record method. On a RecordRef that
    /// took its record by GetTable these calls ran before without a check, and most answers are the same, so the call itself does not mark the
    /// assumption: an answer that differs marks it where it is given.
    pub(crate) fn crm_ref_method_check(
        &self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<(), Signal> {
        if !is_stored_crm(rec) {
            return Ok(());
        }
        self.method_connection_check(rec, method)?;
        if matches!(method, RecordOp::GetBySystemId | RecordOp::CalcSums) {
            self.crm_trigger_check(method)?;
        }
        if method == RecordOp::CalcSums {
            self.note_crm_system_id_scan(t, rec);
        }
        self.crm_read_measured(t, rec, method, args)
    }

    /// `Find`, `CurrentCompany`, `ChangeCompany`, `ReadIsolation`, `AreFieldsLoaded`, `SetAutoCalcFields`, `CalcFields`, `CalcSums`,
    /// `GetBySystemId` and the record links on a stored record of a CRM table: a measured shape marks the assumption and runs as on any
    /// table, any other refuses.
    pub(super) fn crm_record_read_check(
        &self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<(), Signal> {
        self.crm_read_measured(t, rec, method, args)?;
        // `load_fields_op` marks it (`note_crm_fields_loaded`), which a RecordRef reaches too.
        if method != RecordOp::AreFieldsLoaded {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        Ok(())
    }

    /// Whether the shape `method(args)` is measured; any other refuses.
    fn crm_read_measured(&self, t: &TableDef, rec: &Rec, method: RecordOp, args: &[Value]) -> Result<(), Signal> {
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
            // A FlowFilter is a field of a kind no cell calculates. What a FlowField reads after ChangeCompany is not measured either,
            // with a connection (`crm_rows_check`) or without.
            RecordOp::CalcFields => {
                self.crm_company_check(rec)?;
                // A Blob is read from the stored row; a FlowField reads an ordinary table.
                if args.iter().any(|a| crm_field(t, a).is_some_and(is_blob)) {
                    self.crm_trigger_check(method)?;
                    self.crm_rows_check(rec)?;
                }
                !(args.iter()).any(|a| crm_field(t, a).is_none() || self.crm_flow_filter(t, a))
            }
            // LockTable of no argument locks nothing a test sees; CountApprox counts the rows.
            RecordOp::LockTable | RecordOp::CountApprox => args.is_empty(),
            RecordOp::SetAutoCalcFields => self.crm_auto_calc_measured(t, args),
            // CrmRecordLinks.al, codeunit "REC CrmLinks Tests".
            RecordOp::AreFieldsLoaded | RecordOp::CalcSums | RecordOp::GetBySystemId => true,
            // The links of a record after ChangeCompany to another company are not measured.
            RecordOp::AddLink
            | RecordOp::DeleteLink
            | RecordOp::DeleteLinks
            | RecordOp::HasLinks
            | RecordOp::CopyLinks => {
                self.crm_company_check(rec)?;
                true
            }
            _ => false,
        };
        if !measured {
            return unsupported(format!(
                "{} on a TableType = CRM table through a table connection: not pinned",
                method.name()
            ));
        }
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

    /// `SetAutoCalcFields` of FlowFields and Blobs. As a function it answers false for a normal field, without an error, and the call sets none of
    /// its fields (Record_SetAutoCalcFieldsMixed_Conn); the runtime raises there, so that form refuses.
    fn crm_auto_calc_measured(&self, t: &TableDef, args: &[Value]) -> bool {
        args.iter().all(|a| {
            crm_field(t, a).is_some_and(|f| is_blob(f) || !f.stored || !self.ret_used) && !self.crm_flow_filter(t, a)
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

    /// Whether `rec` is of a CRM table, stored or temporary, where `SetLoadFields` of fields asks for nothing and answers false
    /// (Temporary_SetLoadFields), and every read loads the whole row (the SetLoadFieldsThen tests;
    /// Conn_StoredRec_SetLoadFields_KeepsEveryFieldLoaded of ByValueSubscriberCrmTests.al). A temporary record of any table loads whole
    /// rows, so there only the answer rests on the assumption.
    pub(crate) fn crm_loads_whole_rows(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        if r.crm && (!r.temporary || self.ret_used) {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        r.crm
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

    /// Insert writes the buffer of `rec` with the SystemId it has. An id that InsertWithSystemId (`keep`) keeps is kept in every table; any
    /// other rests on the assumption. The store remembers which, for the reads of the row.
    pub(crate) fn crm_system_id_inserted(&mut self, rec: &Rec, keep: bool) {
        let Some(at) = self.engine.table_facts[rec.borrow().table as usize].assumed_column else {
            return;
        };
        let id = rec.borrow().fields[at].clone();
        let Value::Guid(id) = id else { return };
        let null = id == [0; 16];
        let kept = keep && !null;
        // A null id that an earlier Insert or a read gave this buffer: in any other table it is that row's id, and a second row with it fails.
        if keep && null && rec.borrow().fields.value_mark().is_some_and(|m| m.covers(at)) {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        let registration = self.crm_registration_of(rec);
        if let Some((_, s)) = registration.and_then(|r| self.crm_stores.stores.get_mut(&r)) {
            *s.system_ids.entry(id).or_insert(true) &= kept;
        }
        if !kept {
            self.mark_crm_system_id(rec);
        }
    }

    /// Whether an Insert of `rec` stores the null SystemId its trigger left in the buffer, which rests on the assumption.
    pub(crate) fn crm_keeps_null_system_id(&mut self, rec: &Rec) -> bool {
        let crm = self.crm_rows_without_system_id(rec);
        if crm {
            self.crm_system_id_inserted(rec, false);
        }
        crm
    }

    /// The store whose rows `r`, a stored record of a CRM table, reads.
    fn crm_store_of(&self, r: &RecordState) -> Option<&CrmStore> {
        let id = (r.crm_opened.registration().map(|own| own.id)).or_else(|| self.crm_default_id())?;
        self.crm_stores.stores.get(&id).map(|(_, s)| s)
    }

    /// Whether each row Insert wrote with the SystemId `id` into the store of `r` has it by InsertWithSystemId: it rests on no assumption.
    pub(crate) fn crm_system_id_kept(&self, r: &RecordState, id: &Value) -> bool {
        let Value::Guid(id) = id else { return false };
        r.crm
            && self
                .crm_store_of(r)
                .is_some_and(|s| s.system_ids.get(id) == Some(&true))
    }

    /// Whether `GetBySystemId` of `id` on `rec`, a stored record of a CRM table, finds a row by an id that Insert did not get from
    /// InsertWithSystemId: only then the answer differs from that of any other table.
    pub(crate) fn crm_system_id_not_kept(&self, rec: &Rec, id: &[u8; 16]) -> bool {
        (self.crm_store_of(&rec.borrow())).is_none_or(|s| s.system_ids.get(id) == Some(&false))
    }

    /// The SystemId in the buffer of `rec` rests on the assumption.
    fn mark_crm_system_id(&self, rec: &Rec) {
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
        let ids = self.crm_store_of(&r).map(|s| &s.system_ids);
        if ids.is_none_or(|ids| ids.values().all(|kept| *kept)) {
            return;
        }
        // A filter on one id leaves out every row with another, so it only rests on the rows that have this one.
        let other_id = |e: &FilterExpr| match e {
            FilterExpr::Eq(Value::Guid(id)) => ids.and_then(|ids| ids.get(id)) != Some(&false),
            FilterExpr::Range(Some(Value::Guid(from)), Some(Value::Guid(to))) => {
                from == to && ids.and_then(|ids| ids.get(from)) != Some(&false)
            }
            _ => false,
        };
        let sorted = t.keys.get(r.key).is_some_and(|k| k.contains(&at))
            || r.adhoc.as_ref().is_some_and(|(_, k)| k.contains(&at));
        if sorted || r.filters.iter().any(|f| f.field == at && !other_id(&f.expr)) {
            assume(Assumption::CrmOpenAndRecordReads);
        }
    }

    /// Refuses `method`, which reads or writes the rows, while a trigger of a CRM table runs.
    pub(super) fn crm_trigger_check(&self, method: RecordOp) -> Result<(), Signal> {
        if self.crm_stores.trigger_runs {
            return unsupported(format!(
                "{} on a TableType = CRM table through a table connection: the rows while a trigger of such a table runs are not pinned",
                method.name()
            ));
        }
        Ok(())
    }

    /// The rows of a record that `ChangeCompany` moved: on BC they are the connection's in every company (the ChangeCompanyOther tests),
    /// which the store here does not give.
    pub(crate) fn crm_company_check(&self, rec: &Rec) -> Result<(), Signal> {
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

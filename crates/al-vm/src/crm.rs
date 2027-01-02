//! A `TableType = CRM` table through the platform's CRM test connection (`@@test@@`, the only connection string the
//! runtime registers, ADR-027 section 3 row 15). BC serves the table through the session's default CRM table connection,
//! never through SQL; each registered connection name has rows of its own (corpus
//! corpus:"LT Y16 CRM Connection Ops", BC 27.5/28.5/29.0 OnPrem):
//!
//! - FindSet runs in primary key order, SetRange, SetFilter, Reset, Ascending(false), FindFirst, FindLast and IsEmpty act as
//!   on any table (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_FindSetOrderAndFilters);
//! - Modify, Delete and Rename change the rows (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_FindSetOrderAndFilters, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename); a missing key raises `DB:RecordNotFound` and a duplicate Insert
//!   `DB:RecordExists` with the table's usual texts (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection);
//! - a registered connection that is not the default is not used: the "must be registered" error (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RegisteredButNotDefault);
//! - UnregisterTableConnection takes the rows from the name, and a second connection starts empty (:281-310); a record opened before
//!   keeps them (corpus PRs 2581 and 2598);
//! - Insert gives a null Guid primary key a fresh Guid and keeps a preset one (session-system/TestDatabaseTableConnectionCrm.al:128-170);
//! - Insert(true), Modify(true), Delete(true) and Rename run the table's own trigger (`crm/triggers.rs`, which has the shapes).
//!
//! What is not pinned is refused: a method that reads or writes the rows other than those above, a table extension
//! trigger, a table event subscriber or a database trigger on a write, a Rename of a key other fields relate to, a primary key
//! that is not one Guid field, and any read of a connection's rows after a rollback that may have had to take back a write, other than
//! that of a caught error or a failing `Codeunit.Run`, which keeps the rows (corpus PR 2598).
//!
//! A `TableType = CRM` table through the `@@test@@` table connection: one `MemStore` per registered
//! registration (`Session::crm_stores`), `store_for` routes a CRM record to the store of the one it was opened
//! under, `crm_method_check` refuses the methods and write shapes the corpus does not pin, a rollback
//! after a write leaves the rows alone or makes them refuse (`AfterWrite`; ADR-027 row 15). Entry points: `connection_check`,
//! `crm_method_check`, `crm_registration_of`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::crm_registration::{CrmDefault, CrmOpened, CrmRegistration};
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_data::memory::MemStore;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;

mod record_reads;
mod setup_order;
mod triggers;
pub(crate) use triggers::XREC_OF_CRM_TRIGGER;

/// The rows of one registered CRM table connection.
pub(crate) struct CrmStore {
    pub(crate) store: MemStore,
    /// A write since the last commit.
    uncommitted: bool,
    /// A write since the connection was registered.
    written: bool,
    /// What came after a write.
    after: AfterWrite,
    /// The SystemIds Insert wrote, and whether InsertWithSystemId kept the id each time (`crm/record_reads.rs`).
    system_ids: HashMap<[u8; 16], bool>,
}

/// The rollback that came after a write to a connection's rows.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, PartialOrd, Ord)]
enum AfterWrite {
    #[default]
    Nothing,
    /// That of a caught error or of a failing `Codeunit.Run`: the rows stay as written (the ThenError and InFailing tests of corpus PR
    /// 2598, CrmRecordRowsAfterMove.al).
    Kept,
    /// Any other one, or a checkpoint put back: whether it took the write back is not pinned.
    Unpinned,
}

impl Default for CrmStore {
    fn default() -> Self {
        CrmStore {
            store: MemStore::default().as_table_connection(),
            uncommitted: false,
            written: false,
            after: AfterWrite::Nothing,
            system_ids: HashMap::new(),
        }
    }
}

/// The CRM table connections of a session. A registration that is gone keeps its rows as long as a record opened under it lives.
#[derive(Default)]
pub(crate) struct CrmConnections {
    /// The registered ones, by lower-case name.
    registered: HashMap<String, Rc<CrmRegistration>>,
    /// The default one, shared with the records.
    default: CrmDefault,
    /// The rows, by the id of the registration, with a holder of it.
    stores: HashMap<u32, (Rc<CrmRegistration>, CrmStore)>,
    /// The id of the last registration.
    last: u32,
    /// A write trigger of a CRM table runs now (`crm/triggers.rs`).
    trigger_runs: bool,
}

impl CrmConnections {
    /// No connection was registered, or each is gone with every record opened under it.
    pub(crate) fn as_new(&self) -> bool {
        self.registered.is_empty() && self.stores.values().all(|(r, _)| Rc::strong_count(r) == 1)
    }

    /// The rows of registrations that are gone and that no record was opened under are freed.
    fn free(&mut self) {
        let registered = &self.registered;
        (self.stores).retain(|_, (r, _)| Rc::strong_count(r) > 1 || registered.values().any(|n| Rc::ptr_eq(n, r)));
    }

    /// The store of a registration.
    pub(crate) fn store_mut(&mut self, registration: u32) -> Option<&mut MemStore> {
        self.stores.get_mut(&registration).map(|(_, s)| &mut s.store)
    }

    /// The write count of each store, by registration.
    pub(crate) fn writes(&self) -> Vec<(u32, u64)> {
        let mut writes: Vec<_> = self.stores.iter().map(|(id, (_, s))| (*id, s.store.writes())).collect();
        writes.sort_unstable();
        writes
    }
}

const MUST_REGISTER: &str = "Table connection  for table type CRM must be registered using RegisterTableConnection or cmdlet New-NAVTableConnection before it can be used.";

/// Whether `rec` is a record of a CRM table that is not temporary: only such a record needs a connection.
fn is_stored_crm(rec: &Rec) -> bool {
    let r = rec.borrow();
    r.crm && !r.temporary
}

impl Session {
    /// `RegisterTableConnection(CRM, name, '@@test@@')`: the connection starts with no rows (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RegisteredButNotDefault, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RowsAfterUnregisterAndSecondConnection,
    /// `count on second connection` 0).
    pub(crate) fn crm_registered(&mut self, name: &str) {
        let crm = &mut self.crm_stores;
        crm.free();
        crm.last += 1;
        let registration = Rc::new(CrmRegistration { id: crm.last });
        crm.stores.insert(crm.last, (registration.clone(), CrmStore::default()));
        crm.registered.insert(name.to_string(), registration);
    }

    /// `SetDefaultTableConnection(CRM, name)` of a registered connection.
    pub(crate) fn crm_default_set(&mut self, name: &str) {
        *self.crm_stores.default.borrow_mut() = self.crm_stores.registered.get(name).cloned();
    }

    /// The CRM stores by value, for stopped Company Triggers (`stop_left.rs`, review of PR 9620, round 6): per connection, by name (empty
    /// for one that is gone), its store's change counter and the three flags. Reading them marks no access.
    pub(crate) fn crm_stop_form(&self) -> String {
        let crm = &self.crm_stores;
        let name_of = |r: &Rc<CrmRegistration>| {
            let named = crm.registered.iter().find(|(_, n)| Rc::ptr_eq(n, r));
            named.map_or("", |(name, _)| name.as_str())
        };
        let mut stores: Vec<_> = (crm.stores.values())
            .filter(|(r, _)| Rc::strong_count(r) > 1)
            .map(|(r, s)| {
                let CrmStore {
                    store,
                    uncommitted,
                    written,
                    after,
                    system_ids: _,
                } = s;
                (name_of(r), store.change_counter(), *uncommitted, *written, *after)
            })
            .collect();
        stores.sort_unstable();
        crate::state_render::content(&stores)
    }

    /// `UnregisterTableConnection(CRM, name)`: the name has no rows any more (corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RegisteredButNotDefault, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RowsAfterUnregisterAndSecondConnection, `count after re-register` 0);
    /// a record opened under it keeps them (G1 to G5 of corpus PR 2581).
    pub(crate) fn crm_unregistered(&mut self, name: &str) {
        let crm = &mut self.crm_stores;
        let gone = crm.registered.remove(name);
        if *crm.default.borrow() == gone {
            *crm.default.borrow_mut() = None;
        }
        drop(gone);
        crm.free();
    }

    /// A FlowField or a TableRelation check that reads the `TableType = CRM` table `src`: BC reads it through the table
    /// connection, which no corpus test pins for these readers (al-runner issue 7632). Refused.
    pub(crate) fn crm_source_refused(&self, src: &TableDef, reader: &str) -> Result<(), Signal> {
        if self.engine.object_facts[src.object as usize].crm() {
            return unsupported(format!(
                "{reader} over the TableType = CRM table {}: its read through the table connection is not pinned",
                src.name
            ));
        }
        Ok(())
    }

    /// The registration whose rows `rec`, a stored record of a CRM table, reads and writes: the one it was opened under, else the default.
    /// `None` for any other record, and without either.
    pub(crate) fn crm_registration_of(&self, rec: &Rec) -> Option<u32> {
        if !is_stored_crm(rec) {
            return None;
        }
        self.opened_registration(rec).or_else(|| self.crm_default_id())
    }

    /// The registration `rec` was opened under in this session. A record another session handed over brings one that this session does not
    /// have: it is not open here.
    fn opened_registration(&self, rec: &Rec) -> Option<u32> {
        let r = rec.borrow();
        let own = r.crm_opened.registration()?;
        let (held, _) = self.crm_stores.stores.get(&own.id)?;
        Rc::ptr_eq(held, own).then_some(own.id)
    }

    fn crm_default_id(&self) -> Option<u32> {
        self.crm_stores.default.borrow().as_ref().map(|r| r.id)
    }

    /// Whether `rec`'s rows are in the session's own store (`Session::store_of`), the one a commit and a rollback end: not a
    /// temporary table's and not a CRM connection's.
    pub(crate) fn rows_in_session_store(&self, rec: &Rec) -> bool {
        rec.borrow().temp_id.is_none() && self.crm_registration_of(rec).is_none()
    }

    /// The first use of a record of a CRM table needs a default CRM table connection, whatever the use (Init, TableCaption, a
    /// field, IsEmpty): text and code from session-system/TestCrmTableNoConnectionContracts.al:15-17,111-118. A connection that is
    /// registered but not the default is not enough (Y16CrmTableConnectionOps.al:253-279, 312-318).
    pub(crate) fn connection_check(&self, rec: &Rec) -> Result<(), Signal> {
        // A temporary record of a CRM table is an in-memory table of its own and needs no connection (not
        // pinned by a corpus line; Base Application's `CRM Synch. Helper.ClearCache` relies on it,
        // docs/probes-needed.md).
        if !is_stored_crm(rec) {
            return Ok(());
        }
        let Some(default) = self.crm_default_id() else {
            return Err(crate::transactions::al_error_code(MUST_REGISTER, "Argument"));
        };
        self.open_under_default(rec);
        if self.crm_registration_of(rec) != Some(default) {
            assume(Assumption::RecordRefGetTableCrmConnection);
        }
        self.crm_rows_check(rec)
    }

    /// Whether the rows of `rec`'s connection can be read.
    fn crm_rows_check(&self, rec: &Rec) -> Result<(), Signal> {
        self.crm_company_check(rec)?;
        let store = self
            .crm_registration_of(rec)
            .and_then(|id| self.crm_stores.stores.get(&id));
        match store.map(|(_, s)| s.after) {
            Some(AfterWrite::Unpinned) => unsupported(
                "a TableType = CRM table after a rollback that came after a write to its table connection (whether the \
                 rollback takes the write back is not pinned)",
            ),
            Some(AfterWrite::Kept) => {
                assume(Assumption::RecordRefGetTableCrmConnection);
                Ok(())
            }
            _ => Ok(()),
        }
    }

    /// The first use of `rec`: it belongs to the default connection from now on.
    fn open_under_default(&self, rec: &Rec) {
        if self.opened_registration(rec).is_none() {
            rec.borrow_mut().crm_opened = CrmOpened::under(&self.crm_stores.default);
        }
    }

    /// The first use of a stored record of a CRM table opens it, which needs the default connection; an open one is moved, and its fields
    /// are written, without a connection (corpus PR 2581, CrmRecordMoveOrder.al: B1, B4, B6, B11, B12, B26 and the Copy cells of a bound
    /// record). This is that check for a record that `:=`, `Copy` or `TransferFields` reads, or that `:=` fills: with neither it raises
    /// [`Session::connection_check`]'s error (corpus PR 2527, CrmRecordToVariant.al, and corpus PR 2562, CrmRecordMoves.al; assumption
    /// `recordref-gettable-crm-connection`). None of them reads a row, so rows after a rollback do not matter to them.
    pub(crate) fn open_crm_record(&self, rec: &Rec) -> Result<(), Signal> {
        if !is_stored_crm(rec) || self.open_without_connection(rec) {
            return Ok(());
        }
        self.new_crm_record_check()?;
        self.open_under_default(rec);
        Ok(())
    }

    /// [`Session::connection_check`] for the uses an open record has without a connection: a read (C1 and C23) and a write (B26) of a
    /// field, and the methods of [`Session::method_connection_check`].
    pub(crate) fn buffer_connection_check(&self, rec: &Rec) -> Result<(), Signal> {
        if self.open_without_connection(rec) {
            return Ok(());
        }
        self.connection_check(rec)
    }

    /// The connection check of a method of a record, called on the record or on a RecordRef or FieldRef of it. An open record runs the ones
    /// that only use its buffer, its filters, its marks or the table's definition without a connection (C2 to C6, C8 to C10, C19 to C22, C24
    /// and C25, and B12, of corpus PR 2581; the tests with Bound in the name of corpus PR 2590, CrmRecordRefMoves.al). The methods that read or write
    /// rows run too, on the rows of the connection the record was opened under (C11 to C16, C18 and G1 to G12). `Validate`, `Modify` and
    /// `Rename` need a default connection (C7, C17, G10 and G11), and use the record's own all the same (the BoundA tests of corpus PR
    /// 2598, CrmRecordRowsAfterMove.al).
    pub(crate) fn method_connection_check(&self, rec: &Rec, method: RecordOp) -> Result<(), Signal> {
        match method {
            RecordOp::Clear => self.clear_connection_check(rec),
            RecordOp::Copy
            | RecordOp::TransferFields
            | RecordOp::Init
            | RecordOp::Reset
            | RecordOp::SetRange
            | RecordOp::SetFilter
            | RecordOp::GetFilters
            | RecordOp::HasFilter
            | RecordOp::CopyFilters
            | RecordOp::SetCurrentKey
            | RecordOp::TestField
            | RecordOp::RecordId
            | RecordOp::TableCaption
            | RecordOp::FieldCaption
            | RecordOp::FieldNo
            | RecordOp::FieldName
            | RecordOp::FieldActive
            | RecordOp::TableName
            | RecordOp::IsTemporary
            | RecordOp::CopyFilter
            | RecordOp::SetRecFilter
            | RecordOp::GetFilter
            | RecordOp::GetRangeMin
            | RecordOp::GetRangeMax
            | RecordOp::FilterGroup
            | RecordOp::CurrentKey
            | RecordOp::Ascending
            | RecordOp::SetAscending
            | RecordOp::GetAscending
            | RecordOp::GetView
            | RecordOp::SetView
            | RecordOp::GetPosition
            | RecordOp::SetPosition
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::ClearMarks
            | RecordOp::SetLoadFields
            | RecordOp::CurrentCompany
            | RecordOp::ChangeCompany
            | RecordOp::ReadIsolation
            | RecordOp::LockTable
            | RecordOp::AreFieldsLoaded
            | RecordOp::SetAutoCalcFields
            | RecordOp::CalcFields
            | RecordOp::AddLink
            | RecordOp::DeleteLink
            | RecordOp::DeleteLinks
            | RecordOp::HasLinks
            | RecordOp::CopyLinks => self.buffer_connection_check(rec),
            RecordOp::IsEmpty
            | RecordOp::Count
            | RecordOp::CountApprox
            | RecordOp::Find
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::FindSet
            | RecordOp::Next
            | RecordOp::Get
            | RecordOp::GetBySystemId
            | RecordOp::CalcSums
            | RecordOp::Insert
            | RecordOp::Delete
            | RecordOp::DeleteAll => {
                self.buffer_connection_check(rec)?;
                self.crm_rows_check(rec)
            }
            _ => self.connection_check(rec),
        }
    }

    /// The connection check for the other record of a method that takes one: the source of `CopyFilters` and the target of `CopyFilter`
    /// are opened like the receiver (the Record_CopyFilters and Record_CopyFilter tests of corpus PR 2590). `Copy` and `TransferFields` open theirs
    /// where they read it.
    pub(crate) fn other_record_connection_check(&self, method: RecordOp, args: &[Value]) -> Result<(), Signal> {
        let other = match method {
            RecordOp::CopyFilters => args.first(),
            RecordOp::CopyFilter => args.get(1),
            _ => None,
        };
        match other {
            Some(Value::Record(other)) => self.open_crm_record(other),
            _ => Ok(()),
        }
    }

    /// `Clear` neither opens a record nor closes it (B16, B23 and B24 of corpus PR 2581). Without a default connection, one of a record
    /// that was never opened checks nothing (corpus PR 2958, "REC CrmClear Unused Tests"; assumption `recordref-gettable-crm-connection`).
    fn clear_connection_check(&self, rec: &Rec) -> Result<(), Signal> {
        let never_opened = rec.borrow().crm_opened.registration().is_none();
        if is_stored_crm(rec) && never_opened && !self.crm_connected() {
            assume(Assumption::RecordRefGetTableCrmConnection);
            return Ok(());
        }
        let open = self.opened_registration(rec).is_some();
        self.buffer_connection_check(rec)?;
        if !open {
            rec.borrow_mut().crm_opened = CrmOpened::default();
        }
        Ok(())
    }

    /// Whether `rec` is open and there is no default connection.
    fn open_without_connection(&self, rec: &Rec) -> bool {
        let open = self.opened_registration(rec).is_some() && !self.crm_connected();
        if open {
            assume(Assumption::RecordRefGetTableCrmConnection);
        }
        open
    }

    /// Whether the default table connection for CRM is registered.
    fn crm_connected(&self) -> bool {
        self.crm_stores.default.borrow().is_some()
    }

    /// A move that makes a new stored record of a CRM table always needs the default connection, whether its source is open or not
    /// (B5, B7, B9, B10, B13, B14 and B15 of corpus PR 2581).
    fn new_crm_record_check(&self) -> Result<(), Signal> {
        if self.crm_connected() {
            return Ok(());
        }
        assume(Assumption::RecordRefGetTableCrmConnection);
        Err(crate::transactions::al_error_code(MUST_REGISTER, "Argument"))
    }

    /// The connection check for the record `rec` that goes into a Variant or a RecordRef, which get a record of their own.
    pub(crate) fn copied_crm_record_check(&self, rec: &Rec) -> Result<(), Signal> {
        if !is_stored_crm(rec) {
            return Ok(());
        }
        self.new_crm_record_check()?;
        self.open_crm_record(rec)
    }

    /// The connection check for the record `rec` that goes into a new value of type `into`, a by-value parameter or a result. A Record
    /// that is not declared temporary is a new stored record, also for a temporary source (W26 and W35 of corpus PR 2562); one that is
    /// declared temporary only needs its source to be open (W9, W10 and W34, and B8 of corpus PR 2581).
    fn move_connection_check(&self, rec: &Rec, into: &RtType) -> Result<(), Signal> {
        match into {
            RtType::Record(_, true) => self.open_crm_record(rec),
            RtType::Record(t, false) if self.engine.object_facts[*t as usize].crm() => {
                self.new_crm_record_check()?;
                self.open_crm_record(rec)
            }
            _ => self.copied_crm_record_check(rec),
        }
    }

    /// The connection check for the argument `a` of a parameter of type `into`, when it is a by-value one: a record, or each element of an
    /// array. It is
    /// an error of the routine that takes the value: a subscriber is in the call stack of the error (E3, E4, E5, E9, E10 and E11 of
    /// corpus PR 2581), and a by-value parameter of a publisher that no by-value subscriber takes checks nothing (E1, E2, E6 to E8).
    pub(crate) fn argument_connection_check(&self, a: &Value, into: &RtType, by_var: bool) -> Result<(), Signal> {
        match (a, into) {
            _ if by_var => Ok(()),
            (Value::Record(rc), _) => self.move_connection_check(rc, into),
            (Value::Array(items), RtType::Array(_, el)) => items
                .borrow()
                .iter()
                .try_for_each(|v| self.argument_connection_check(v, el, false)),
            _ => Ok(()),
        }
    }

    /// How the body of routine `r` ended, with the connection check for the value of its `exit`, a Variant or a Record, whether anybody
    /// uses the result or not (V15, V16, V22 and V23 of corpus PR 2527, W1 of corpus PR 2562). The error is one of the routine: it is
    /// raised before the routine's frame is left, so its `var` parameters keep what they got and the call stack names it (W18, W19 and
    /// W27). A body that ends without `exit(value)` moves nothing (W21, W22 and W37).
    pub(crate) fn exit_connection_check(&self, r: &al_ir::Routine, ended: Result<(), Signal>) -> Result<(), Signal> {
        if let (Some(ret), Err(Signal::Exit(Some(Value::Record(rc))))) = (&r.ret, &ended) {
            self.move_connection_check(rc, ret)?;
            if is_stored_crm(rc) {
                // A record of its own, which belongs to the default connection (Record_Exit_Bound of corpus PR 2598).
                let result = rc
                    .borrow()
                    .copy_as_new_variable(al_builtins::marks::Transfer::ReturnValue);
                return Err(Signal::Exit(Some(Value::Record(Rc::new(RefCell::new(result))))));
            }
        }
        ended
    }

    /// A record method on a record of a CRM table through its connection: the pinned ones run, the rest is refused (module
    /// doc). Insert gives a null Guid primary key a fresh Guid (corpus:"Test Database TableConn CRM"/Record_Insert_CrmTable_TestConnection_AssignsGuidPk).
    pub(crate) fn crm_method_check(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<(), Signal> {
        if !rec.borrow().crm || rec.borrow().temporary {
            return Ok(());
        }
        let refuse = |why: &str| -> Result<(), Signal> {
            unsupported(format!(
                "{} on a TableType = CRM table through a table connection: {why}",
                method.name()
            ))
        };
        let rows = matches!(
            method,
            RecordOp::Get
                | RecordOp::GetBySystemId
                | RecordOp::CalcSums
                | RecordOp::Find
                | RecordOp::FindFirst
                | RecordOp::FindLast
                | RecordOp::FindSet
                | RecordOp::Next
                | RecordOp::Count
                | RecordOp::CountApprox
                | RecordOp::IsEmpty
                | RecordOp::Insert
                | RecordOp::Modify
                | RecordOp::Delete
                | RecordOp::DeleteAll
                | RecordOp::Rename
        );
        if rows && self.crm_stores.trigger_runs {
            return refuse("the rows while a trigger of such a table runs are not pinned");
        }
        // GetBySystemId reads neither the filters nor the sorting.
        if rows && method != RecordOp::GetBySystemId {
            self.note_crm_system_id_scan(t, rec);
        }
        match method {
            // Pinned on the connection's rows (module doc).
            RecordOp::Get
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::FindSet
            | RecordOp::Next
            | RecordOp::Count
            | RecordOp::IsEmpty
            // Pinned on the buffer and the filters (Y16CrmTableConnectionOps.al:154-182, 184-222).
            | RecordOp::Init
            | RecordOp::Clear
            | RecordOp::Reset
            | RecordOp::SetRange
            | RecordOp::SetFilter
            | RecordOp::Ascending => return Ok(()),
            RecordOp::Find
            | RecordOp::CurrentCompany
            | RecordOp::ChangeCompany
            | RecordOp::ReadIsolation
            | RecordOp::LockTable
            | RecordOp::CountApprox
            | RecordOp::AreFieldsLoaded
            | RecordOp::SetAutoCalcFields
            | RecordOp::CalcFields
            | RecordOp::CalcSums
            | RecordOp::GetBySystemId
            | RecordOp::AddLink
            | RecordOp::DeleteLink
            | RecordOp::DeleteLinks
            | RecordOp::HasLinks
            | RecordOp::CopyLinks => {
                return self.crm_record_read_check(t, rec, method, args);
            }
            // A stored or a temporary source (the Copy_*_Conn_* cells of corpus PR 2581).
            RecordOp::Copy => {
                assume(Assumption::RecordRefGetTableCrmConnection);
                return Ok(());
            }
            // Methods that touch neither the rows nor the connection: they act on the variable as for any table.
            RecordOp::TableName
            | RecordOp::TableCaption
            | RecordOp::FieldName
            | RecordOp::FieldCaption
            | RecordOp::FieldNo
            | RecordOp::FieldError
            | RecordOp::TestField
            | RecordOp::Validate
            | RecordOp::GetFilter
            | RecordOp::GetFilters
            | RecordOp::HasFilter
            | RecordOp::GetRangeMin
            | RecordOp::GetRangeMax
            | RecordOp::CopyFilter
            | RecordOp::CopyFilters
            | RecordOp::FilterGroup
            | RecordOp::SetCurrentKey
            | RecordOp::CurrentKey
            | RecordOp::GetAscending
            | RecordOp::IsTemporary
            | RecordOp::TransferFields
            | RecordOp::SetRecFilter
            | RecordOp::RecordId => return Ok(()),
            RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::DeleteAll | RecordOp::Rename => {}
            // With and without a connection (the Record tests with Bound and Connected in the name of corpus PR 2590).
            RecordOp::GetView
            | RecordOp::SetView
            | RecordOp::GetPosition
            | RecordOp::SetPosition
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::ClearMarks
            | RecordOp::FieldActive
            | RecordOp::SetAscending
            | RecordOp::SetLoadFields => {
                assume(Assumption::RecordRefGetTableCrmConnection);
                return Ok(());
            }
            _ => return refuse("not pinned"),
        }
        // The table's own triggers, its extensions' triggers, the table events and the database triggers on a write.
        let run = match (method, args.first()) {
            (RecordOp::Rename, _) => true,
            (_, Some(v)) => al_builtins::ops::truthy(v)?,
            (_, None) => false,
        };
        let (names, events, op): (&[&str], [&str; 2], _) = match method {
            RecordOp::Insert => (
                &["OnInsert", "OnBeforeInsert", "OnAfterInsert"],
                ["onbeforeinsertevent", "onafterinsertevent"],
                crate::globaltriggers::GlobalOp::Insert,
            ),
            RecordOp::Modify => (
                &["OnModify", "OnBeforeModify", "OnAfterModify"],
                ["onbeforemodifyevent", "onaftermodifyevent"],
                crate::globaltriggers::GlobalOp::Modify,
            ),
            RecordOp::Rename => (
                &["OnRename", "OnBeforeRename", "OnAfterRename"],
                ["onbeforerenameevent", "onafterrenameevent"],
                crate::globaltriggers::GlobalOp::Rename,
            ),
            _ => (
                &["OnDelete", "OnBeforeDelete", "OnAfterDelete"],
                ["onbeforedeleteevent", "onafterdeleteevent"],
                crate::globaltriggers::GlobalOp::Delete,
            ),
        };
        if run && names.iter().any(|n| !self.ext_triggers(t, n).is_empty()) {
            return refuse("whether a table extension's triggers run is not pinned");
        }
        let own_trigger = run && self.table_trigger(t, names[0]).is_some();
        if own_trigger && let Some(why) = self.crm_trigger_unpinned(t, rec, method, args)? {
            return refuse(why);
        }
        for e in events {
            if self.listened(t, e, None)? {
                return refuse("whether the table events are raised is not pinned");
            }
        }
        // The ask can run AL code: with an own trigger it comes after the trigger (`run_crm_write_trigger`), so no refusal below hides behind it.
        if !own_trigger && self.global_enabled(t, op)? {
            return refuse("whether the database trigger runs is not pinned");
        }
        if method == RecordOp::Rename && !self.rename_references(t)?.is_empty() {
            return refuse("whether fields that relate to the table follow the rename is not pinned");
        }
        let mut null_key = None;
        if method == RecordOp::Insert {
            let [pk] = t.keys[0].as_slice() else {
                return refuse("a primary key that is not one Guid field is not pinned");
            };
            match &rec.borrow().fields[*pk] {
                key @ Value::Guid(_) => null_key = triggers::is_null_guid(key).then_some(*pk),
                _ => return refuse("a primary key that is not one Guid field is not pinned"),
            }
        }
        // With an own trigger `run_crm_write_trigger` does the rest when the trigger ends.
        if !own_trigger {
            if let Some(pk) = null_key {
                let id = Value::Guid(self.fresh_system_id());
                rec.borrow_mut().fields[pk] = id;
            }
            self.crm_note_write(rec);
        }
        Ok(())
    }

    /// The write that follows is one a rollback takes back.
    fn crm_note_write(&mut self, rec: &Rec) {
        let own = self.crm_registration_of(rec);
        if let Some((_, s)) = own.and_then(|id| self.crm_stores.stores.get_mut(&id)) {
            s.uncommitted = true;
            s.written = true;
        }
    }

    /// A commit: a later rollback does not concern the connection's writes so far.
    pub(crate) fn crm_committed(&mut self) {
        for (_, s) in self.crm_stores.stores.values_mut() {
            s.uncommitted = false;
        }
    }

    /// A rollback of the transaction, before `Session::sequence_tx_rollback` forgets what it is the rollback of: that of an `asserterror`
    /// or a failing `Codeunit.Run` keeps the rows. What another one (a failing report, the end of a test) does to a write to a connection
    /// since the last commit is not pinned, so the rows refuse from now on.
    pub(crate) fn crm_rolled_back(&mut self) {
        let after = match self.rollback_by_trapped_error() {
            true => AfterWrite::Kept,
            false => AfterWrite::Unpinned,
        };
        for (_, s) in self.crm_stores.stores.values_mut() {
            if s.uncommitted {
                s.after = s.after.max(after);
            }
        }
    }

    /// The database goes back to a checkpoint (the end of a test method under test isolation): it also takes back what was
    /// committed since, which for a connection's rows is not pinned.
    pub fn crm_restored(&mut self) {
        for (_, s) in self.crm_stores.stores.values_mut() {
            if s.written {
                s.after = AfterWrite::Unpinned;
            }
        }
    }
}

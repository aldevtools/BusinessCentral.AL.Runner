//! Builtins that act on session state: number sequences and the transaction state.

use crate::Session;
use crate::isolated_storage_reads::{isolated_long_key, refuse_missing_key_form};
use crate::storage_checkpoint::runner_rollback::{Kind, writes};
use crate::storage_kind::StorageKind;
use al_builtins::builtin_id::ids;
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// A sequence a session restarted or deleted: as it was just before the first of those, and which of them it saw
/// (`Session::carry_numbers_taken`).
#[derive(Debug, Clone)]
pub(crate) struct SequenceChange {
    pub before: Sequence,
    pub restarted: bool,
    pub deleted: bool,
    /// An asserterror kept the step (`Session::later_read_step_fate`): the later codeunits still see the sequence as
    /// `before`.
    pub kept_by_rollback: bool,
}

/// One `NumberSequence`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct Sequence {
    pub increment: i64,
    /// The value `Next` hands out when nothing was allocated yet.
    pub seed: i64,
    /// The last value handed out (by `Next` or the end of a `Range`).
    pub last: Option<i64>,
}

/// An error with a pinned code.
pub(crate) fn error_code<T>(message: String, code: &str) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    })))
}

/// `name` with unreserved URL characters kept and every other byte percent-encoded.
fn url_name(name: &str) -> String {
    let mut out = String::new();
    for b in name.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') {
            out.push(char::from(b));
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
    out
}

fn big(args: &[Value], i: usize) -> Option<i64> {
    match args.get(i)? {
        Value::BigInteger(n) => Some(*n),
        Value::Integer(n) => Some(i64::from(*n)),
        _ => None,
    }
}

/// The connection string of the platform's own test connection, the one a CRM table connection
/// may use in a test (corpus the file header of corpus:"Test Database TableConn CRM").
const TEST_CONNECTION: &str = "@@test@@";

impl Session {
    /// `Database.{Register,Unregister,Has,SetDefault,GetDefault}TableConnection`. Only the CRM
    /// test connection is modelled (corpus:"Test Database TableConn CRM"); names match
    /// ignoring case (:Database_HasTableConnection_CrmTest_NameIsCaseInsensitive).
    fn table_connection_op(&mut self, method: &str, args: &[Value]) -> Result<Value, Signal> {
        let kind = match args.first() {
            Some(Value::Option(o, m)) => (*o, m.get(*o as usize).cloned().unwrap_or_default()),
            other => return unsupported(format!("{method}TableConnection with {} as the type", other.describe())),
        };
        let name = match args.get(1) {
            Some(v) => al_builtins::native::text_of(v),
            None => None,
        };
        match (method, kind.1.as_str()) {
            ("SetDefault" | "GetDefault" | "Has" | "Unregister", "ExternalSQL") => {
                return self.external_sql_default_op(method, kind.0, name.as_deref(), args.len());
            }
            // A Cloud extension may not register an external SQL, Exchange or Microsoft Graph connection: the error and its code
            // (corpus:"LT TCT Register"/Register_ExternalSql_Result,
            // Register_Exchange_Result, Register_MicrosoftGraph_Result; corpus:"Test Misc Complete"/Database_RegisterTableConnection_InvalidConnection_Throws). Query is not pinned.
            ("Register", k @ ("ExternalSQL" | "Exchange" | "MicrosoftGraph")) => {
                return error_code(
                    format!(
                        "You do not have permission to register a table connection of type {k}. Please contact your administrator."
                    ),
                    "NotAllowedForCompilationTarget",
                );
            }
            // Never registered, so none is found.
            ("Has", "Exchange" | "MicrosoftGraph") => return Ok(Value::Boolean(false)),
            // Unregistering a name that was never registered is no error, for every connection type
            // (corpus:"LT P137 Table Conn Types"/P137_Unregister_NeverRegistered_OtherTypes
            // for Exchange and MicrosoftGraph; corpus:"LT P137 Table Conn"/P137_Unregister_NeverRegistered for CRM).
            ("Unregister", "Exchange" | "MicrosoftGraph") => return Ok(Value::Null),
            (_, "CRM") => {}
            (m, k) => return unsupported(format!("{m}TableConnection of type {k} (not pinned)")),
        }
        let ord = kind.0;
        match method {
            "GetDefault" => Ok(Value::Text(
                self.default_table_connection
                    .get(&ord)
                    .cloned()
                    .unwrap_or_default()
                    .into(),
            )),
            "Has" | "Register" | "Unregister" | "SetDefault" => {
                let Some(name) = name else {
                    return unsupported(format!("{method}TableConnection with a name that is not text"));
                };
                let key = (ord, name.to_lowercase());
                match method {
                    "Has" => Ok(Value::Boolean(self.table_connections.contains(&key))),
                    "Register" => {
                        match args.get(2).and_then(al_builtins::native::text_of) {
                            Some(c) if c == TEST_CONNECTION => {}
                            _ => {
                                return unsupported(
                                    "RegisterTableConnection with a connection string other than @@test@@ (no Dataverse in the runtime)",
                                );
                            }
                        }
                        // The name is the pinned fragment of the error
                        // (:Database_RegisterTableConnection_CrmTest_Duplicate_Throws).
                        if !self.table_connections.insert(key.clone()) {
                            // The name as written in this call (record/crud/
                            // corpus:"LT P161 Table Connections"/P161_RegisterTwice_SameAndOtherCase `twiceUpper`).
                            return error_code(
                                format!("Table connection {name} for table type CRM has already been registered."),
                                "Argument",
                            );
                        }
                        self.crm_registered(&key.1);
                        Ok(Value::Null)
                    }
                    "Unregister" => {
                        // Not registered: no error and nothing changes (corpus:"LT P137 Table Conn"/P137_Unregister_NeverRegistered,
                        // _Twice `unregister_second`, _OtherNameAndOtherCase `unregister_b` and `unregister_a_again`).
                        if !self.table_connections.remove(&key) {
                            return Ok(Value::Null);
                        }
                        self.crm_unregistered(&key.1);
                        // Unregistering the default clears the default too
                        // (:Database_UnregisterTableConnection_CrmTest_ClearsDefaultAndHas).
                        if self
                            .default_table_connection
                            .get(&ord)
                            .is_some_and(|d| d.to_lowercase() == key.1)
                        {
                            self.default_table_connection.remove(&ord);
                        }
                        Ok(Value::Null)
                    }
                    _ => {
                        if args.len() > 2 {
                            return unsupported("SetDefaultTableConnection with a Scoped argument (not pinned)");
                        }
                        if !self.table_connections.contains(&key) {
                            return unsupported(
                                "SetDefaultTableConnection of a connection that is not registered (not pinned)",
                            );
                        }
                        self.default_table_connection.insert(ord, name.to_string());
                        self.crm_default_set(&key.1);
                        Ok(Value::Null)
                    }
                }
            }
            other => unsupported(format!("{other}TableConnection")),
        }
    }

    /// The calls on the ExternalSQL connections, of which a session never registers one (a Cloud extension may not:
    /// `table_connection_op`). `SetDefaultTableConnection` takes a name all the same, and `GetDefaultTableConnection` gives
    /// that name from then on (assumption `external-sql-default-not-registered`). Without a default nothing is found, the
    /// default is empty (session-system/TestDatabaseExtended.al:75-92, TestSystemExtended.al:664-672) and an Unregister
    /// changes nothing (corpus:"LT P137 Table Conn Types"/P137_Unregister_NeverRegistered_OtherTypes).
    fn external_sql_default_op(
        &mut self,
        method: &str,
        ord: i32,
        name: Option<&str>,
        args: usize,
    ) -> Result<Value, Signal> {
        use al_builtins::assumptions::{Assumption, assume};
        let default = self.default_table_connection.get(&ord);
        match (method, name) {
            ("GetDefault", _) => {
                if default.is_some() {
                    assume(Assumption::ExternalSqlDefaultNotRegistered);
                }
                Ok(Value::Text(default.cloned().unwrap_or_default().into()))
            }
            ("SetDefault", Some(name)) if args == 2 && !name.is_empty() => {
                assume(Assumption::ExternalSqlDefaultNotRegistered);
                self.default_table_connection.insert(ord, name.to_string());
                Ok(Value::Null)
            }
            ("SetDefault", _) => unsupported(
                "SetDefaultTableConnection of type ExternalSQL with a Scoped argument, an empty name or a name that is not text (not pinned)",
            ),
            // Has and Unregister of the name that is the default: no cell asked.
            (_, Some(name)) if default.is_some_and(|d| d.to_lowercase() == name.to_lowercase()) => unsupported(
                format!("{method}TableConnection of the ExternalSQL connection that is the default (not pinned)"),
            ),
            ("Has", _) => Ok(Value::Boolean(false)),
            _ => Ok(Value::Null),
        }
    }

    /// The key of sequence `args[0]`; `scope` is the position of the optional CompanySpecific
    /// argument (company specific when omitted, as the default overload is: corpus:"Test Number Sequence"/NumberSequence_Next_DefaultScopeHonorsSeedAndIncrement).
    /// Refused when an earlier test of the codeunit left that sequence unmeasured (`storage_checkpoint.rs`).
    fn sequence_key(&self, args: &[Value], scope: usize) -> Result<(String, String), Signal> {
        let Some(name) = args.first().and_then(al_builtins::native::text_of) else {
            return unsupported("a number sequence name that is not text");
        };
        let company_specific = match args.get(scope) {
            None => true,
            Some(Value::Boolean(b)) => *b,
            Some(other) => return unsupported(format!("CompanySpecific of {}", other.describe())),
        };
        let company = if company_specific {
            self.cx.company.to_string()
        } else {
            String::new()
        };
        let key = (company, name.to_string());
        self.check_unmeasured_sequence(&key)?;
        Ok(key)
    }

    pub(crate) fn session_op(&mut self, id: al_ir::BuiltinId, args: &mut [Value]) -> Result<Value, Signal> {
        if let Some(answer) = self.host_op(id, args) {
            return answer;
        }
        if let Some(answer) = self.encryption_op(id, args) {
            return answer;
        }
        if id == ids::SYSTEM_GETDOTNETTYPE_1 {
            return self.get_dotnet_type(args);
        }
        if let Some(answer) = self.task_scheduler_op(id, args) {
            return answer;
        }
        // A tainted value whose number is the runtime's model (sqlcount.rs, issue 5580).
        if id == ids::SESSIONINFORMATION_SQLSTATEMENTSEXECUTED_1 {
            let nothing_inserted = self.tx.open.tables_inserted.is_empty();
            let pre_known = self.sql_pre_known();
            return Ok(self.sql.read(
                al_builtins::value::SqlCounter::Statements,
                self.commits,
                nothing_inserted,
                pre_known,
            ));
        }
        if id == ids::SESSIONINFORMATION_SQLROWSREAD_1 {
            let nothing_inserted = self.tx.open.tables_inserted.is_empty();
            let pre_known = self.sql_pre_known();
            return Ok(self.sql.read(
                al_builtins::value::SqlCounter::RowsRead,
                self.commits,
                nothing_inserted,
                pre_known,
            ));
        }
        if id == ids::SESSIONINFORMATION_CALLSTACK_1 {
            // Frames innermost first, a backslash after each, the runner's below
            // (corpus:"Probe Session Callstack"/AppSuffix).
            return match self.live_call_stack() {
                Some(text) => Ok(Value::Text(text.into())),
                None => unsupported(
                    "SessionInformation.Callstack with a frame whose format is not pinned (an event of a table, page or the platform, or an object type not measured)",
                ),
            };
        }
        if id == ids::COMPANYPROPERTY_DISPLAYNAME_1 {
            return self.company_display_name();
        }
        if id == ids::COMPANYPROPERTY_ID_1 {
            // The `Id` of the company's row of the Company table (corpus:"LT P160 Company Record"/ID_EqualsTheCompanyRecordId).
            if let Some(t) = self.company_table() {
                let key = al_builtins::ops::convert(Value::Text(self.cx.company.to_string().into()), &t.fields[0].ty);
                if let (Ok(key), Some(at)) = (key, t.fields.iter().position(|f| f.name == "Id")) {
                    if let Ok(Some(row)) = al_data::Store::get(&self.store, &self.cx, &t, &[key]) {
                        if let Value::Guid(g) = &row[at] {
                            if g.iter().any(|b| *b != 0) {
                                return Ok(Value::Guid(*g));
                            }
                        }
                    }
                }
            }
            // A Guid that identifies the company; stable for a name (the Company table's SystemId is not modelled).
            let mut h: u64 = 0xcbf2_9ce4_8422_2325;
            for b in self.cx.company.bytes() {
                h = (h ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3);
            }
            let mut g = [0u8; 16];
            g[..8].copy_from_slice(&h.to_le_bytes());
            g[8..].copy_from_slice(&h.rotate_left(17).to_le_bytes());
            g[6] = (g[6] & 0x0f) | 0x40;
            g[8] = (g[8] & 0x3f) | 0x80;
            return Ok(Value::Guid(g));
        }
        if id == ids::COMPANYPROPERTY_URLNAME_1 {
            // The company name as it stands in a URL: unreserved characters kept, the rest percent-encoded
            // (corpus:"PA Misc Contracts"/Company_Names scrubs both the name and its `%20` form).
            return Ok(Value::Text(url_name(&self.cx.company).into()));
        }
        if id == ids::DATABASE_COPYCOMPANY_1 {
            return self.copy_company(args);
        }
        if id == ids::DATABASE_COMPANYNAME_1 {
            // The company of the session, the same name `Record.CurrentCompany` answers
            // (corpus:"Test Database"/Database_CurrentCompany_MatchesCompanyName, corpus:"Test Session Functions"/Session_CompanyName_ReturnsNonEmpty).
            return Ok(Value::Text(self.cx.company.clone().into()));
        }
        match id {
            ids::DATABASE_SETUSERPASSWORD_1 => return self.set_user_password(args), // `user_password.rs`
            // The counter has handed out `next_row_version` so far; the database never reports
            // zero (session-system/TestSystemExtended.al:635-659, TestBCDatabaseContracts.al:100-117).
            // What the database holds committed, raised by the rows the open transaction sent: a row inserted in the open
            // transaction does not count until a Get of its table or a Modify (`Session::last_used_row_version`).
            ids::DATABASE_LASTUSEDROWVERSION_1 => return self.last_used_row_version_native(),
            // `min_row_version.rs`.
            ids::DATABASE_MINIMUMACTIVEROWVERSION_1 => return self.minimum_active_row_version(),
            // Set when given a value, read otherwise; the default is the documented one
            // (docs/probes-needed.md). corpus:"Test System Extended"/DatabaseLockTimeout_GetValue_ReturnsBoolean, corpus:"Test System Extended"/DatabaseLockTimeout_SetValue_NotThrow, corpus:"Test System Extended"/DatabaseLockTimeout_SetFalseAndTrue_NotThrow only calls it.
            ids::DATABASE_LOCKTIMEOUT_1 => {
                match args.first() {
                    None | Some(Value::Null) => {}
                    Some(Value::Boolean(b)) => self.tx.lock_timeout = *b,
                    Some(other) => return unsupported(format!("LockTimeout with {}", other.describe())),
                }
                return Ok(Value::Boolean(self.tx.lock_timeout));
            }
            // Set when given a value, read otherwise. Only "positive" is pinned (corpus:"PV Label Foreach Probe"
            // on the staging branch: positive, 10 ms on the probe tier, "the exact default is a server setting").
            ids::DATABASE_LOCKTIMEOUTDURATION_1 => {
                match args.first() {
                    None | Some(Value::Null) => {}
                    Some(Value::Duration(d)) => self.tx.lock_timeout_duration = *d,
                    Some(Value::Integer(i)) => self.tx.lock_timeout_duration = i64::from(*i),
                    Some(other) => return unsupported(format!("LockTimeoutDuration with {}", other.describe())),
                }
                // The catalog types the result as an Integer (a Duration in AL); the id is pinned (pinned_ids.tsv).
                return Ok(Value::Integer(
                    i32::try_from(self.tx.lock_timeout_duration).unwrap_or(i32::MAX),
                ));
            }
            ids::DATABASE_CURRENTTRANSACTIONTYPE_1 => return self.current_transaction_type(args),
            _ => {}
        }
        if id == ids::SYSTEM_CODECOVERAGELOG_1 {
            // With a state it records or stops and answers the state it was given; without one it
            // answers whether it is recording (corpus:"Test Code Coverage Start Stop"). The
            // MultiSession flag changes nothing observable here.
            return match args.first() {
                None => Ok(Value::Boolean(self.coverage.code_coverage)),
                Some(Value::Boolean(on)) => {
                    if *on && !self.coverage.code_coverage {
                        self.coverage.recorder.reset_refreshed();
                    }
                    self.coverage.code_coverage = *on;
                    Ok(Value::Boolean(*on))
                }
                Some(other) => unsupported(format!("CodeCoverageLog with {}", other.describe())),
            };
        }
        let table_connection = match id {
            ids::DATABASE_REGISTERTABLECONNECTION_1 => Some("Register"),
            ids::DATABASE_UNREGISTERTABLECONNECTION_1 => Some("Unregister"),
            ids::DATABASE_HASTABLECONNECTION_1 => Some("Has"),
            ids::DATABASE_SETDEFAULTTABLECONNECTION_1 => Some("SetDefault"),
            ids::DATABASE_GETDEFAULTTABLECONNECTION_1 => Some("GetDefault"),
            _ => None,
        };
        if let Some(method) = table_connection {
            return self.table_connection_op(method, args);
        }
        if let Some(v) = self.error_collection_op(id, args) {
            return v;
        }
        if let Some((method, n)) = isolated_storage_method(id) {
            self.note_storage_call(StorageKind::IsolatedStorage);
            return self.isolated_storage_op(method, n, args);
        }
        let Some(method) = number_sequence_method(id) else {
            return unsupported(format!("builtin {id}"));
        };
        self.note_storage_call(StorageKind::Sequences);
        let unmeasured_before = self.background_notes.unmeasured;
        self.note_background_unmeasured();
        // The position of the optional CompanySpecific argument per overload.
        let scope = match id {
            ids::NUMBERSEQUENCE_INSERT_1 | ids::NUMBERSEQUENCE_RANGE_2 => 3,
            ids::NUMBERSEQUENCE_RANGE_1 | ids::NUMBERSEQUENCE_RESTART_1 => 2,
            _ => 1,
        };
        let key = self.sequence_key(args, scope)?;
        self.note_sequence_named(&key);
        self.note_sequence_call(method, &key);
        self.hub_log_call(method, &key);
        self.runner_log_call(Kind::Sequence, method, &key);
        let writes = !matches!(method, "Exists" | "Current");
        self.use_kept_state(al_data::memory::KeptState::NumberSequences, writes);
        let name = key.1.clone();
        // corpus:"Probe Number Sequence"/NumberSequence_MissingSequence_Texts: the name is
        // quoted and the code is `AL`.
        let missing = || error_code::<Value>(format!("The number sequence '{name}' does not exist."), "AL");
        match method {
            "Insert" => {
                // Seed 0 and Increment 1 when omitted
                // (corpus:"Probe Number Sequence"/NumberSequence_Insert_WithoutArguments_StartsAtZeroAndStepsByOne).
                let seed = big(args, 1).unwrap_or(0);
                let increment = big(args, 2).unwrap_or(1);
                // Inserting a name that exists raises, and the sequence is gone afterwards, in this
                // test and the next (:NumberSequence_Insert_OfAnExistingName_RaisesAndLeavesTheSequenceGone).
                if self.remove_sequence(&key).is_some() {
                    return error_code(format!("The number sequence '{name}' already exists."), "AL");
                }
                // An Increment of 0 raises the SQL error and creates nothing
                // (corpus:"LT PlT NumberSequence Err"/Insert_ZeroIncrement; the name exists already: not pinned).
                if increment == 0 {
                    return error_code(
                        "An unexpected error occurred after a database command was cancelled.".to_string(),
                        "Sql:Sql",
                    );
                }
                let sequence = Sequence {
                    increment,
                    seed,
                    last: None,
                };
                self.note_sequence_tx_change(&key);
                self.insert_sequence(key, sequence);
                Ok(Value::Null)
            }
            "Exists" => Ok(Value::Boolean(self.sequences.contains_key(&key))),
            // Deleting a sequence that is not there is not an error
            // (corpus:"Test NumberSeq Trappable"/NumberSequence_Delete_Missing_TryFunction_ReturnsTrue, corpus:"Test NumberSeq Trappable"/TryCurrent).
            "Delete" => {
                if let Some(before) = self.remove_sequence(&key) {
                    self.note_sequence_change(key, before, crate::sequence_start::SequenceStep::Delete);
                }
                Ok(Value::Null)
            }
            "Current" => match self.sequences.get(&key) {
                Some(s) => Ok(Value::BigInteger(s.last.unwrap_or(s.seed))),
                None => missing(),
            },
            "Next" | "Range" => {
                let count = if method == "Range" {
                    match args.get(1) {
                        Some(Value::Integer(n)) if *n >= 1 => i64::from(*n),
                        // :NumberSequence_Range_Zero_ThrowsSqlError (the sequence must exist first); a negative count
                        // of -3 too (corpus:"LT PlT NumberSequence"/Range_Variants).
                        // Other negative counts are not pinned and stay refused.
                        Some(Value::Integer(n)) if (*n == 0 || *n == -3) && self.sequences.contains_key(&key) => {
                            return error_code(
                                "An unexpected error occurred after a database command was cancelled.".to_string(),
                                "Sql:Sql",
                            );
                        }
                        other => {
                            return unsupported(format!(
                                "NumberSequence.Range with Count {} (not pinned)",
                                other.describe()
                            ));
                        }
                    }
                } else {
                    1
                };
                let Some(s) = self.sequences.get_mut(&key) else {
                    return missing();
                };
                let first = match s.last {
                    None => Some(s.seed),
                    Some(last) => last.checked_add(s.increment),
                };
                let last = first.and_then(|f| s.increment.checked_mul(count - 1).and_then(|d| f.checked_add(d)));
                let (Some(first), Some(last)) = (first, last) else {
                    // A Next past the BigInteger range raises the SQL error and the sequence is gone afterwards
                    // (corpus:"LT PlT NumberSequence Limits"/UpperLimit_NoCycle, corpus:"LT PlT NumberSequence Limits"/LowerLimit_Descending, corpus:"LT PlT NumberSequence Limits"/LargeIncrement_NoCycle
                    // LargeIncrement_NoCycle). A Range past it is not pinned.
                    if method == "Next" {
                        self.remove_sequence(&key);
                        return error_code(
                            "An unexpected error occurred after a database command was cancelled.".to_string(),
                            "Sql:Sql",
                        );
                    }
                    return unsupported("a number sequence past the BigInteger range (error not pinned)");
                };
                s.last = Some(last);
                let descending = s.increment < 0;
                if id == ids::NUMBERSEQUENCE_RANGE_2 {
                    args[2] = Value::BigInteger(s.increment);
                }
                self.note_numbers_taken(&key);
                if method == "Next" {
                    self.bg_next_taken(&key, unmeasured_before);
                }
                self.runner_log_drew(descending);
                Ok(Value::BigInteger(first))
            }
            "Restart" => {
                // Without a Seed the sequence restarts at 0 whatever it started at
                // (:NumberSequence_NextRestartRange_Values).
                let seed = big(args, 1).unwrap_or(0);
                if self.restart_sequence(key, seed) {
                    Ok(Value::Null)
                } else {
                    missing()
                }
            }
            other => unsupported(format!("NumberSequence.{other}")),
        }
    }
}

impl Session {
    /// Removes `key`, noting the change for the one-owner model when there was one.
    fn remove_sequence(&mut self, key: &(String, String)) -> Option<Sequence> {
        if self.sequences.contains_key(key) {
            self.note_sequence_tx_change(key);
        }
        self.sequences.remove(key)
    }

    /// Restarts `key` at `seed`, noting the change; `false`: there is no such sequence.
    fn restart_sequence(&mut self, key: (String, String), seed: i64) -> bool {
        if !self.sequences.contains_key(&key) {
            return false;
        }
        self.note_sequence_tx_change(&key);
        let Some(s) = self.sequences.get_mut(&key) else {
            return false;
        };
        let before = s.clone();
        s.seed = seed;
        s.last = None;
        self.note_sequence_change(key, before, crate::sequence_start::SequenceStep::Restart);
        true
    }

    /// Notes `step`, the Restart or Delete of `key` just made (`before`: its state just before): the record of `key`'s
    /// first Restart or Delete in this session, and the change of the open transaction (`sequence_start/tx_changes.rs`).
    fn note_sequence_change(
        &mut self,
        key: (String, String),
        before: Sequence,
        step: crate::sequence_start::SequenceStep,
    ) {
        use crate::sequence_start::SequenceStep;
        let new_in_tx = !self.sequences_changed.contains_key(&key);
        let change = self.sequences_changed.entry(key.clone()).or_insert(SequenceChange {
            before,
            restarted: false,
            deleted: false,
            kept_by_rollback: false,
        });
        change.kept_by_rollback = false;
        match step {
            SequenceStep::Restart => change.restarted = true,
            SequenceStep::Delete => change.deleted = true,
        }
        self.note_tx_change(key, step, new_in_tx);
    }
}

fn secret_text(s: String) -> Value {
    Value::Library(
        "SecretText".into(),
        Rc::new(RefCell::new(al_builtins::value::LibraryValue::Text(s.into()))),
    )
}

impl Session {
    /// The key a data scope names. Module is the default and is one app's store; Company adds the
    /// session company, and the app boundary holds there too (corpus:"Test Isolated Storage Per App":
    /// 100-120). The user scopes need a user identity, which the runtime does not have.
    /// The app that owns the code calling IsolatedStorage, not the app that raised the event it handles
    /// (session-system/TestIsolatedStoragePerApp.al:140-160).
    pub(crate) fn calling_app(&self) -> u32 {
        self.frames.last().map_or(0, |o| self.engine.program.objects[*o].app)
    }

    /// The slot scope of DataScope::Module, the only scope [`Session::storage_scope`] writes without a ':'.
    pub(crate) fn module_scope(scope: &str) -> bool {
        !scope.contains(':')
    }

    /// The slot scope of DataScope::Company of `company`, as [`Session::storage_scope`] writes it.
    pub(crate) fn company_scope(scope: &str, company: &str) -> bool {
        scope
            .split_once(':')
            .and_then(|(_, rest)| rest.strip_prefix("company:"))
            == Some(company)
    }

    fn storage_scope(&self, scope: Option<&Value>) -> Result<String, Signal> {
        let app = self.calling_app();
        match scope {
            None => Ok(format!("app{app}")),
            Some(Value::Option(0, _)) => Ok(format!("app{app}")),
            Some(Value::Option(1, _)) => Ok(format!("app{app}:company:{}", self.cx.company)),
            // The user scopes add the session user (corpus:"PA Misc Contracts"/IsolatedStorage_Behaviour:
            // nothing was set there, a Get answers false).
            Some(Value::Option(2, _)) => Ok(format!("app{app}:user:{}", self.host.identity.user_id())),
            Some(Value::Option(3, _)) => Ok(format!(
                "app{app}:company:{}:user:{}",
                self.cx.company,
                self.host.identity.user_id()
            )),
            Some(Value::Option(..)) => unsupported("IsolatedStorage with a data scope the corpus does not name"),
            Some(other) => unsupported(format!("IsolatedStorage with data scope {}", other.describe())),
        }
    }

    /// `IsolatedStorage.<rest>` (`Get#4`, `SetEncrypted#2`, ...): a text store per scope, part of the transaction
    /// (a rollback undoes it, see `Session::isolated_committed`). Corpus: session-system/TestIsolatedStorage.al:30-125.
    fn isolated_storage_op(&mut self, method: &str, n: u32, args: &mut [Value]) -> Result<Value, Signal> {
        // A Guid key is its text form `{XXXXXXXX-...}`, for Set, Contains, Get and Delete in every scope
        // (corpus:"LT P175 Iso Guid Key"). Other key types are not pinned (probe wanted).
        let key = match args.first() {
            Some(Value::Guid(g)) => Some(al_builtins::format::format_guid(g)),
            other => other.and_then(al_builtins::native::text_of).map(String::from),
        };
        // A Variant key that holds an Integer, Decimal, Boolean or Date raises a type-conversion error from every
        // method in every scope; nothing is stored (corpus:"LT ISK Variant Key":
        // 125-136 Integer, 160-171 Decimal, 175-186 Boolean, 190-201 Date). Other types are not pinned.
        if key.is_none()
            && matches!(
                args.first(),
                Some(Value::Integer(_) | Value::Decimal(_) | Value::Boolean(_) | Value::Date(..))
            )
        {
            return al_builtins::native::raise(
                "The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.",
                "TypeConversion",
            );
        }
        let Some(key) = key else {
            return unsupported("an IsolatedStorage key that is neither text nor a Guid");
        };
        // Where the optional DataScope sits, and where the value goes, per overload.
        let scope_at = match (method, n) {
            ("Get", 3 | 4) => None,
            ("Get", _) => Some(1),
            ("Set" | "SetEncrypted", _) => Some(2),
            _ => Some(1),
        };
        // A key of more than 200 characters (isolated_storage_reads.rs `isolated_long_key`).
        if let Some(r) = isolated_long_key(method, &key, scope_at.and_then(|i| args.get(i)).is_some()) {
            return r;
        }
        let scope = self.storage_scope(scope_at.and_then(|i| args.get(i)))?;
        // A Get or Set reads only the slot it names (`IsoScope`); every other method counts as any slot. A call that returned
        // above read no slot.
        self.note_isolated_named(matches!(method, "Get" | "Set").then(|| crate::storage_kind::iso_slot(&scope, &key)));
        self.check_unmeasured_key(&scope, &key, method)?;
        // A key that matches a stored key only without their trailing spaces (isolated_storage_reads.rs `trailing_twin`).
        let slot = self.trailing_twin(method, scope, &key)?;
        let changes = matches!(method, "Set" | "SetEncrypted" | "Delete");
        self.use_kept_state(al_data::memory::KeptState::IsolatedStorage, changes);
        // The runner log keeps the writes by name, a Set or SetEncrypted of a value that is not a Text apart; a read is
        // logged as one (runner_rollback.rs).
        let text = matches!(args.get(1), Some(Value::Text(_)));
        let logged = match method {
            "Set" if text => "Set",
            "Set" => "SetNotText",
            "SetEncrypted" if text => "SetEncrypted",
            "SetEncrypted" => "SetEncryptedNotText",
            "Delete" => "Delete",
            _ => "Get",
        };
        self.runner_log_call(Kind::Storage, logged, &slot);
        if writes(Kind::Storage, logged) {
            self.note_hub_key_written(&slot);
        }
        let found = self.ret_used;
        match method {
            "Set" | "SetEncrypted" => {
                let Some(arg) = args.get(1) else {
                    return unsupported("IsolatedStorage.Set without a value");
                };
                // A Guid value is stored as its text `{XXXXXXXX-...}`, upper case with braces, and reads back into a Text
                // or a SecretText (corpus:"LT Y71 Value Conversions"/DoStorage, corpus:"LT Y71 Value Conversions"/Storage, corpus:"LT Y71 Value Conversions"/IsolatedStorage_GuidKeyAndValue).
                let (secret, value) = match arg {
                    Value::Guid(g) => (false, al_builtins::format::format_guid(g)),
                    _ => (
                        al_builtins::native::text_of(arg).is_none(),
                        al_builtins::textfns::secret_or_text(arg)?,
                    ),
                };
                if self.pages.bg_worker.is_some() {
                    // A worker runs read-only: a Set of a new key is refused as an Insert into table 2000000107
                    // (corpus:"LT CN BgTask Iso"/BgTask_IsolatedStorageSet). A Set over an existing key and a
                    // SetEncrypted are not pinned there.
                    if method != "Set" || self.isolated_storage.contains_key(&slot) {
                        return unsupported(format!(
                            "IsolatedStorage.{method} in a page background task over an existing key or encrypted (the refusal text is not pinned)"
                        ));
                    }
                    return Err(self.bg_read_only_error(2000000107, "Isolated Storage", self.calling_app(), "Insert"));
                }
                if method == "SetEncrypted" {
                    // The limit is on the UTF-8 bytes: 214 ASCII and 107 two-byte characters are kept, 216 ASCII and 108
                    // two-byte characters fail (corpus:"LT CN SetEncrypted Len"/SetEncrypted_214Ascii, corpus:"LT CN SetEncrypted Len"/SetEncrypted_215Ascii, corpus:"LT CN SetEncrypted Len"/SetEncrypted_216Ascii, corpus:"LT CN SetEncrypted Len"/SetEncrypted_107NonAscii, corpus:"LT CN SetEncrypted Len"/SetEncrypted_108NonAscii; the header at
                    // the file header of corpus:"LT CN BgTask Iso" says 216 and more fail with BC's own length check). 215 bytes fails on the Linux container with
                    // an OpenSSL error (corpus:"LT CN SetEncrypted Len"/SetEncrypted_215Ascii, Linux suspect), characters of three or four bytes and SecretText values
                    // near the limit are not pinned.
                    let bytes = value.len();
                    if value.chars().any(|c| c.len_utf8() > 2) {
                        return unsupported(
                            "IsolatedStorage.SetEncrypted of characters of three or more UTF-8 bytes (the length limit is pinned for one- and two-byte characters only)",
                        );
                    }
                    if bytes == 215 || (secret && bytes >= 215) {
                        return unsupported(
                            "IsolatedStorage.SetEncrypted of 215 bytes or of a long SecretText (not pinned; 215 is a Linux suspect)",
                        );
                    }
                    if bytes >= 216 {
                        return al_builtins::native::raise(
                            "Unable to encrypt data. The provided string is too long.",
                            "EncryptionDataTooLong",
                        );
                    }
                }
                // Set opens the write transaction in every scope (session-system/CnIsolatedStorageLeads.al:
                // 238-263); a SetEncrypted is undone by a rollback (corpus:"LT CU Try Tests"/SecretText_GetIntoText_Direct), so it is
                // a write of the transaction too. A plain Set over an existing plain key right after a Commit opens it as
                // well, also with the same value (corpus:"LT CN Iso WriteTx"/TO_IsoOverwrite_OutsideWriteTransaction
                // TO_IsoOverwrite_OutsideWriteTransaction); SetEncrypted over an existing key, and a Set over an encrypted one,
                // are assumed alike (assumption isolated-storage-overwrite-tx). Inside a write transaction the phase cannot change.
                if self.tx.phase != crate::transactions::TxPhase::Write
                    && self
                        .isolated_storage
                        .get(&slot)
                        .is_some_and(|(_, enc, _)| *enc || method == "SetEncrypted")
                {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::IsolatedStorageOverwriteTx);
                }
                self.tx.phase = crate::transactions::TxPhase::Write;
                // Not a Record write: no cell of the failed-Insert check measures it (`version_entry.rs`).
                self.tx.write_counts.note_unmeasured();
                self.isolated_set_in_test.insert(slot.clone());
                self.isolated_written_in_codeunit.insert(slot.clone());
                self.isolated_storage
                    .insert(slot, (value, method == "SetEncrypted", secret));
                Ok(Value::Boolean(true))
            }
            "Contains" => {
                let mut hit = self.isolated_storage.get(&slot).cloned();
                if self.pages.bg_worker.is_some()
                    && matches!(
                        self.worker_sees(&slot)?,
                        crate::isolated_storage_reads::WorkerSees::Missing
                    )
                {
                    hit = None;
                }
                // The isSecret answer is false for a missing key, a plain one and one SetEncrypted stored from a Text
                // (corpus:"LT P107 IsoStorage"/P107_ContainsIsSecret). For a value stored from a SecretText it is not pinned.
                if n == 2 {
                    if hit.as_ref().is_some_and(|(_, _, secret)| *secret) {
                        return unsupported(
                            "IsolatedStorage.Contains with isSecret of a value stored from a SecretText (not pinned)",
                        );
                    }
                    args[2] = Value::Boolean(false);
                }
                Ok(Value::Boolean(hit.is_some()))
            }
            "Delete" => {
                if self.pages.bg_worker.is_some() {
                    // A worker runs read-only: a Delete of a stored key is refused as a Delete on table 2000000107
                    // (corpus:"LT CN BgTask Iso"/BgTask_IsolatedStorageDelete). A missing key is not pinned there.
                    if !self.isolated_storage.contains_key(&slot) {
                        return unsupported(
                            "IsolatedStorage.Delete of a missing key in a page background task (not pinned)",
                        );
                    }
                    return Err(self.bg_read_only_error(2000000107, "Isolated Storage", self.calling_app(), "Delete"));
                }
                match self.isolated_storage.remove(&slot) {
                    Some(_) => {
                        // A Delete opens the write transaction (corpus:"LT CN Iso WriteTx"/IsoSet_OpensWriteTransaction).
                        self.tx.phase = crate::transactions::TxPhase::Write;
                        self.tx.write_counts.note_unmeasured();
                        Ok(Value::Boolean(true))
                    }
                    // A Delete of a missing key answers false and still opens the write transaction (misc/lt-y76-assumptions/
                    // corpus:"LT Y76 Iso Storage" Y76_PlainStorage_Transactions `delete_missing`: ret=No tx=Yes).
                    None if found => {
                        self.tx.phase = crate::transactions::TxPhase::Write;
                        Ok(Value::Boolean(false))
                    }
                    None => {
                        refuse_missing_key_form("Delete", &args[0], false)?;
                        self.isolated_storage_missing("Delete", scope_at.and_then(|i| args.get(i)), &key)
                    }
                }
            }
            "Get" => {
                let target = if n <= 2 { 2 } else { 1 };
                let mut stored = self.isolated_storage.get(&slot);
                // A page background task sees the key by who wrote it (isolated_storage_reads.rs).
                if self.pages.bg_worker.is_some() {
                    match self.worker_sees(&slot)? {
                        crate::isolated_storage_reads::WorkerSees::Stored => {}
                        crate::isolated_storage_reads::WorkerSees::Missing => stored = None,
                        crate::isolated_storage_reads::WorkerSees::Locked => {
                            return Err(Session::isolated_storage_locked());
                        }
                    }
                }
                match stored {
                    // A value stored from a SecretText cannot be read into a Text, also in a TryFunction; the target keeps
                    // its value (corpus:"LT CU Try Tests"/SecretText_GetIntoText_InTryFunction, corpus:"LT CU Try Tests"/SecretText_GetIntoText_Direct).
                    Some((_, _, true)) if n == 2 || n == 4 => al_builtins::native::raise(
                        "The operation was aborted to prevent exposing a secret value.",
                        "ForbiddenSecretAccess",
                    ),
                    Some((value, _, _)) => {
                        args[target] = if n == 1 || n == 3 {
                            secret_text(value.clone())
                        } else {
                            Value::Text(value.clone().into())
                        };
                        Ok(Value::Boolean(true))
                    }
                    // A missing key empties the target (corpus:"PA Misc Contracts"/IsolatedStorage_Behaviour,
                    // `get_missing` shows `No ` with the variable cleared).
                    None if found => {
                        args[target] = if n == 1 || n == 3 {
                            secret_text(String::new())
                        } else {
                            Value::Text(String::new().into())
                        };
                        Ok(Value::Boolean(false))
                    }
                    None => {
                        refuse_missing_key_form("Get", &args[0], n == 1 || n == 3)?;
                        self.isolated_storage_missing("Get", scope_at.and_then(|i| args.get(i)), &key)
                    }
                }
            }
            other => unsupported(format!("IsolatedStorage.{other}")),
        }
    }
}

const BASE64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

pub(crate) fn base64(bytes: &[u8]) -> String {
    let mut out = String::new();
    for chunk in bytes.chunks(3) {
        let n = chunk
            .iter()
            .enumerate()
            .fold(0u32, |n, (i, b)| n | (u32::from(*b) << (16 - 8 * i)));
        for i in 0..4 {
            if i <= chunk.len() {
                out.push(BASE64[((n >> (18 - 6 * i)) & 63) as usize] as char);
            } else {
                out.push('=');
            }
        }
    }
    out
}

impl Session {
    /// `EncryptionEnabled`, `EncryptionKeyExists`, `Encrypt` and `Decrypt`, for a tier that has an
    /// encryption key (corpus:"Probe Version Encryption", BC 27.5 on bc-linux). Encrypted text is
    /// 344 characters (256 bytes in base 64) and differs on every call; this session remembers what it
    /// encrypted, so `Decrypt` returns it. Text that is not encrypted data raises the pinned error;
    /// text that looks like encrypted data this session did not make is refused.
    fn encryption_op(&mut self, id: al_ir::BuiltinId, args: &mut [Value]) -> Option<Result<Value, Signal>> {
        Some(match id {
            ids::SYSTEM_ENCRYPTIONENABLED_1 => match self.encryption_key {
                // A key made after a delete counts as a key (corpus:"LT Encryption Key Lifecycle":
                // EncryptionKey_Lifecycle_StateAfterEachCall `after_create_enabled`).
                crate::EncryptionKey::Present | crate::EncryptionKey::Recreated => Ok(Value::Boolean(true)),
                crate::EncryptionKey::Deleted => Ok(Value::Boolean(false)),
            },
            ids::SYSTEM_ENCRYPTIONKEYEXISTS_1 => {
                Ok(Value::Boolean(self.encryption_key != crate::EncryptionKey::Deleted))
            }
            // Pinned: a key exists at the start; DeleteEncryptionKey with a key leaves none and EncryptionEnabled No, a second one
            // with no key runs without error; CreateEncryptionKey with no key makes one (session-system/isolated-storage/
            // corpus:"LT Encryption Key Delete"/Delete_WithKey_ThenWithout_ThenRestore). Creating while a key exists is not pinned.
            ids::SYSTEM_DELETEENCRYPTIONKEY_1 => {
                self.encryption_key = crate::EncryptionKey::Deleted;
                self.encrypted.clear();
                Ok(Value::Null)
            }
            ids::SYSTEM_CREATEENCRYPTIONKEY_1 => {
                // With a key in place the call raises, and the key stays (corpus:"LT Encryption Key Lifecycle" `create_when_present`, `create_again`).
                if self.encryption_key != crate::EncryptionKey::Deleted {
                    return Some(Err(crate::transactions::al_error_code(
                        "Unable to create a new encryption key. An encryption key already exists.",
                        "EncryptionCreated",
                    )));
                }
                if self.ret_used {
                    return Some(unsupported("the result of CreateEncryptionKey (not pinned)"));
                }
                self.encryption_key = crate::EncryptionKey::Recreated;
                Ok(Value::Null)
            }
            // Encrypt with no key raises; with a key made after a delete it works (corpus:"LT Encryption Key Lifecycle" `after_delete_encrypt`,
            // `after_create_encrypt`). Decrypt after a delete is not pinned.
            ids::SYSTEM_ENCRYPT_1 if self.encryption_key == crate::EncryptionKey::Deleted => {
                Err(crate::transactions::al_error_code(
                    "An encryption key is required to complete the request.",
                    "EncryptionNotCreated",
                ))
            }
            ids::SYSTEM_DECRYPT_1 if self.encryption_key != crate::EncryptionKey::Present => {
                unsupported("Decrypt after the encryption key was deleted or made again (not pinned)")
            }
            ids::SYSTEM_ENCRYPT_1 => {
                let Some(plain) = args.first().and_then(al_builtins::native::text_of) else {
                    return Some(unsupported("Encrypt of something that is not text"));
                };
                if plain.is_empty() {
                    return Some(Ok(Value::Text(String::new().into())));
                }
                let mut bytes = Vec::with_capacity(256);
                for _ in 0..16 {
                    bytes.extend_from_slice(&self.fresh_guid());
                }
                let cipher = base64(&bytes);
                self.encrypted.insert(cipher.clone(), plain.to_string());
                Ok(Value::Text(cipher.into()))
            }
            ids::SYSTEM_DECRYPT_1 => {
                let Some(cipher) = args.first().and_then(al_builtins::native::text_of) else {
                    return Some(unsupported("Decrypt of something that is not text"));
                };
                if let Some(plain) = self.encrypted.get(cipher.as_str()) {
                    return Some(Ok(Value::Text(plain.clone().into())));
                }
                let looks_encrypted = cipher.len() == 344
                    && cipher
                        .bytes()
                        .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'+' | b'/' | b'='));
                if cipher.is_empty() || looks_encrypted {
                    return Some(unsupported(
                        "Decrypt of text this session did not encrypt (the key and the empty text are not pinned)",
                    ));
                }
                Err(crate::transactions::al_error_code(
                    "Unable to decrypt data. The data was encrypted using a different key.",
                    "Encryption:Format",
                ))
            }
            _ => return None,
        })
    }
}

/// The IsolatedStorage method of session builtin `id` and its overload number; `None`: another builtin.
fn isolated_storage_method(id: al_ir::BuiltinId) -> Option<(&'static str, u32)> {
    match id {
        ids::ISOLATEDSTORAGE_CONTAINS_1 => Some(("Contains", 1)),
        ids::ISOLATEDSTORAGE_CONTAINS_2 => Some(("Contains", 2)),
        ids::ISOLATEDSTORAGE_DELETE_1 => Some(("Delete", 1)),
        ids::ISOLATEDSTORAGE_GET_1 => Some(("Get", 1)),
        ids::ISOLATEDSTORAGE_GET_2 => Some(("Get", 2)),
        ids::ISOLATEDSTORAGE_GET_3 => Some(("Get", 3)),
        ids::ISOLATEDSTORAGE_GET_4 => Some(("Get", 4)),
        ids::ISOLATEDSTORAGE_SET_1 => Some(("Set", 1)),
        ids::ISOLATEDSTORAGE_SET_2 => Some(("Set", 2)),
        ids::ISOLATEDSTORAGE_SETENCRYPTED_1 => Some(("SetEncrypted", 1)),
        ids::ISOLATEDSTORAGE_SETENCRYPTED_2 => Some(("SetEncrypted", 2)),
        _ => None,
    }
}

/// The NumberSequence method of session builtin `id`; `None`: another builtin.
pub(crate) fn number_sequence_method(id: al_ir::BuiltinId) -> Option<&'static str> {
    match id {
        ids::NUMBERSEQUENCE_CURRENT_1 => Some("Current"),
        ids::NUMBERSEQUENCE_DELETE_1 => Some("Delete"),
        ids::NUMBERSEQUENCE_EXISTS_1 => Some("Exists"),
        ids::NUMBERSEQUENCE_INSERT_1 => Some("Insert"),
        ids::NUMBERSEQUENCE_NEXT_1 => Some("Next"),
        ids::NUMBERSEQUENCE_RANGE_1 | ids::NUMBERSEQUENCE_RANGE_2 => Some("Range"),
        ids::NUMBERSEQUENCE_RESTART_1 => Some("Restart"),
        _ => None,
    }
}

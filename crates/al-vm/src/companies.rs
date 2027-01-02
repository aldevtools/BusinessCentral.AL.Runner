//! Companies: the company a record works in, `ChangeCompany`, and what the Company table does to
//! the rows of the companies it names.
//!
//! The store keys a per-company table by company (ADR-005), so a record in another company is a
//! record whose access context names that company: no seam changes. A company exists while its row
//! is in the Company table (record/TestRecordChangeCompanyRows.al:128-145), plus the session company.
//!
//! The company a record works in, ChangeCompany, the Company table's rows per company. Under
//! `--companies` (`Session::companies`), `cx_for` refuses a dependency app's per-company table in
//! another declared company (ADR-046 decision 5) unless the database holds no row of it there
//! (`starts_empty_in`, amendment 4), and the tables `company_unknown` marks (decision 6). Entry
//! points: `find_company`, `cx_for`, `flowfield_source_cx` (the source table of a FlowField), `change_company`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::Value;
use al_data::{AccessContext, Store, TableDef};
use al_ir::BASE_APPLICATION_APP_ID;
use std::rc::Rc;

/// The Company row `Database.CopyCompany` inserts, while it does (`Session::copy_company`): the insert gives the row its Id and
/// copies the rows of the source company between the Before and the After event (`Session::company_insert_after_before_event`).
pub(crate) struct CopyCompanyInsert {
    pub(crate) rec: Rec,
    source: String,
    destination: String,
    name_at: usize,
    id_at: usize,
    /// [`al_data::memory::MemStore::company_stamp`] of the source when the copy started: a Before subscriber that wrote into the
    /// source (ChangeCompany, committed or not) changes it (not measured: refused where the rows are copied).
    source_stamp: u64,
    /// Whether the rows are copied (the Before insert event is over). A Company insert or a `Database.CopyCompany` of a
    /// subscriber of the After event is main's answer; one of a Before subscriber is refused (main refused every Before subscriber).
    copied: bool,
}

/// The object id of the platform's Company table.
pub(crate) const COMPANY_TABLE: u32 = 2_000_000_006;

/// The company of the corpus CI database other than the session company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder).
const CORPUS_OTHER_COMPANY: &str = "My Company";

/// Base Application's Company Information table.
const COMPANY_INFORMATION: u32 = 79;

/// The id of the app System Application, which holds the table User Login.
const SYSTEM_APPLICATION_APP_ID: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

/// The (app id, table id) of the tables that hold no row in [`CORPUS_OTHER_COMPANY`] (see [`Session::starts_empty_in`]):
/// of Base Application Company Information, General Ledger Setup, Source Code Setup, Sales & Receivables Setup, CDS Connection
/// Setup and CRM Connection Setup, and of System Application User Login (9008): install-upgrade/UlInstallUserLoginTests.al
/// (`CompanyOpen_ChangeCompany_UserLoginRows`, `InstallPerCompany_ChangeCompany_UserLoginRows`, `InstallPerDatabase_UserLoginRows`,
/// `TestSession_Control_UserLoginRows`: IsEmpty Yes, Count 0, FindFirst and Get find no row in "My Company", on BC 27.5, 28.5 and 29.0).
const EMPTY_IN_CORPUS_OTHER_COMPANY: [(&str, u32); 7] = [
    (BASE_APPLICATION_APP_ID, 79),
    (BASE_APPLICATION_APP_ID, 98),
    (BASE_APPLICATION_APP_ID, 242),
    (BASE_APPLICATION_APP_ID, 311),
    (BASE_APPLICATION_APP_ID, 5330),
    (BASE_APPLICATION_APP_ID, 7200),
    (SYSTEM_APPLICATION_APP_ID, 9008),
];

impl Session {
    /// The Company table, if the program compiled it.
    pub(crate) fn company_table(&self) -> Option<std::sync::Arc<TableDef>> {
        self.engine.tables[self.engine.program.objects.table(COMPANY_TABLE)?].clone()
    }

    /// CompanyProperty.DisplayName: non-empty (corpus:"Test BC Platform Contracts"/CompanyProperty_DisplayName_NonEmpty).
    /// That it is the company's name when no display name is set is an assumption (docs/probes-needed.md); a company whose row
    /// states a display name is not pinned: refused.
    pub(crate) fn company_display_name(&self) -> Result<Value, Signal> {
        if self.company_display_name_set() {
            return al_builtins::native::unsupported(
                "CompanyProperty.DisplayName of a company whose Display Name is set (not pinned)",
            );
        }
        Ok(Value::Text(self.cx.company.clone().into()))
    }

    /// Whether the session company's row of the Company table states a Display Name.
    fn company_display_name_set(&self) -> bool {
        let Some(t) = self.company_table() else {
            return false;
        };
        let (Ok(key), Some(at)) = (
            ops::convert(Value::Text(self.cx.company.to_string().into()), &t.fields[0].ty),
            t.fields.iter().position(|f| f.name == "Display Name"),
        ) else {
            return false;
        };
        matches!(al_data::Store::get(&self.store, &self.cx, &t, &[key]), Ok(Some(row))
            if matches!(&row[at], Value::Text(s) if !s.is_empty()))
    }

    /// Whether `t` is the Company table.
    pub(crate) fn is_company_table(&self, t: &TableDef) -> bool {
        self.is_company_object(t.object)
    }

    /// Whether the table of object index `object` is the Company table.
    pub(crate) fn is_company_object(&self, object: u32) -> bool {
        self.engine.program.objects[object as usize].id == Some(COMPANY_TABLE)
    }

    /// A Rename of the Company row of a company `--companies` selected is refused (ADR-046), and so is one of the
    /// session company's row in install code.
    pub(crate) fn refuse_selected_company_rename(
        &self,
        temporary: bool,
        t: &TableDef,
        old: &[Value],
        new: &[Value],
    ) -> Result<(), Signal> {
        if !temporary
            && self.is_company_table(t)
            && let (Some(from), Some(to)) = (
                old.first().and_then(al_builtins::native::text_of),
                new.first().and_then(al_builtins::native::text_of),
            )
            && from != to
        {
            if self.companies.iter().any(|company| company == &from) {
                return unsupported(format!(
                    "renaming selected company {from} under --companies is not supported (ADR-046)"
                ));
            }
            // No corpus test pins a rename of the current company; in install code it would leave the copies of the
            // install baseline reading different rows (issue 9244).
            if self.install_scope && from == self.host.identity.company_name() {
                return unsupported(format!(
                    "renaming the session company {from} in install code is not supported (ADR-046)"
                ));
            }
        }
        Ok(())
    }

    /// The name of the company `name` refers to, as the Company table spells it. The session
    /// company always exists; another one exists while its row does. A program that never compiled
    /// the Company table has no way to make a company, so the session company is the only one.
    pub(crate) fn find_company(&self, name: &str) -> Result<Option<String>, Signal> {
        // The name is case sensitive (corpus:"Probe Chg Company Missing"/ChangeCompany_EmptyNameIsTheSessionCompany_AndTheNameIsCaseSensitive).
        if !self.cx.company.is_empty() && name == &*self.cx.company {
            return Ok(Some(self.cx.company.to_string()));
        }
        let Some(t) = self.company_table() else {
            return Ok(None);
        };
        let Ok(key) = ops::convert(Value::Text(name.to_string().into()), &t.fields[0].ty) else {
            // A name longer than the key field cannot be a company's.
            return Ok(None);
        };
        let row = self
            .store
            .get(&self.cx, &t, &[key])
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        // The store matches a text key without regard to case; the company's own spelling must match.
        Ok(row
            .and_then(|r| al_builtins::native::text_of(&r[0]))
            .map(String::from)
            .filter(|stored| stored == name))
    }

    /// Whether the company `name` exists: `find_company`, or the corpus database's second company `My Company`, which
    /// the Company table lacks unless `--companies` declares it (corpus PR 2323, the case "GU7586 Service Clients":
    /// `GetUrl(ClientType::Api, 'My Company')` names an existing company, `'MY COMPANY'` does not).
    pub(crate) fn company_exists(&self, name: &str) -> Result<bool, Signal> {
        Ok(name == CORPUS_OTHER_COMPANY || self.find_company(name)?.is_some())
    }

    /// The error of a company that does not exist, for `ChangeCompany` with the answer dropped and
    /// for `RecordRef.Open` (record/TestChangeCompanyFiltersCopyDeleteContracts.al:225-227, 253-256).
    pub(crate) fn company_missing(name: &str) -> Signal {
        crate::transactions::al_error_code(&format!("The company \"{name}\" does not exist."), "DB:RecordNotFound")
    }

    /// The access context of an operation on `rec` (table `t`): the record's company, else the
    /// session's. A record in another company is refused on a table whose rows the install
    /// baseline made for the session company, since a company BC creates holds such rows too.
    pub(crate) fn cx_for(&self, rec: &Rec, t: &TableDef) -> Result<AccessContext, Signal> {
        let r = rec.borrow();
        self.cx_in(r.company.as_deref(), r.temporary, t)
    }

    /// The company (as `RecordState::company`) whose rows of `src_t`, the source table, a FlowField of `rec` is calculated from.
    /// A stored record's own company. A temporary record keeps it apart from `CurrentCompany()`, at its handle of the
    /// temporary table (`TempId::source_company`).
    ///
    /// A probe row of a temporary record (filters, page controls) keeps the record's handle, so it reads the same company.
    ///
    /// Not measured, so as for any record: a source table whose rows in that company this runtime does not know (`cx_in`
    /// refuses it for a stored record), and a company that no longer exists. There a temporary record reads the session's
    /// company, a probe row its `CurrentCompany()`.
    pub(crate) fn flowfield_source_company(&self, rec: &Rec, src_t: &TableDef) -> Option<String> {
        let r = rec.borrow();
        let source = r.temp_id.as_ref().and_then(|id| id.source_company()).filter(|company| {
            self.cx_in(Some(company), false, src_t).is_ok() && self.company_exists(company).unwrap_or(false)
        });
        if let Some(company) = source {
            assume(Assumption::TempRecordFlowfieldCompany);
            return Some(company.to_string());
        }
        if r.temporary { None } else { r.company.clone() }
    }

    /// The access context a FlowField of `rec` reads its source table `src_t` in ([`Self::flowfield_source_company`]).
    pub(crate) fn flowfield_source_cx(&self, rec: &Rec, src_t: &TableDef) -> Result<AccessContext, Signal> {
        let company = self.flowfield_source_company(rec, src_t);
        let of_session = rec.borrow().temporary && company.is_none();
        self.cx_in(company.as_deref(), of_session, src_t)
    }

    /// [`Self::cx_for`] of a record whose own company is `switched` (none: the session's).
    pub(crate) fn cx_in(&self, switched: Option<&str>, temporary: bool, t: &TableDef) -> Result<AccessContext, Signal> {
        let company = switched.unwrap_or(&self.cx.company);
        let backed_company = self.backed_companies.iter().any(|known| known == company);
        // ADR-046 decision 5, under the `--companies` opt-in: in a declared company other than the session company only
        // the per-company tables of the apps under test are answered, unless the backup was explicitly selected to supply
        // that company's rows.
        if !self.companies.is_empty() && t.per_company && !temporary {
            if let Some(why) = self.company_unknown.get(&(company.to_string(), t.object)) {
                return unsupported(format!("{} in company {company}: {why}", t.name));
            }
            if !company.is_empty()
                && company != self.companies[0]
                && self.companies.iter().any(|c| c == company)
                && !backed_company
                && !self.install_scope
                && (self.engine.install_facts.get())
                    .is_some_and(|f| f.company_open_elsewhere.contains(&(t.object as usize)))
            {
                return unsupported(al_builtins::refuse!(
                    crate::refusal::keys::SESSION_INSTALL_EVENTS_OTHER_COMPANY,
                    "{table} in company {company}: its rows there depend on subscribers that BC runs in each company of an install session (the dependency apps' Company Triggers subscribers, and the OnAfterInitialization and OnAfterLogin subscribers System Application raises there), which without backup data run only in the session company (ADR-046 decision 5; corpus PR 1589, install-upgrade/IsInstallSessionTests.al:65)",
                    table = t.name,
                    company = company
                ));
            }
            if !company.is_empty()
                && company != self.companies[0]
                && self.companies.iter().any(|c| c == company)
                && !self
                    .engine
                    .install_facts
                    .get()
                    .is_some_and(|f| f.under_test_tables.contains(&(t.object as usize)))
                && !backed_company
            {
                if self.starts_empty_in(company, t) {
                    return Ok(AccessContext {
                        company: company.into(),
                        user: self.cx.user.clone(),
                    });
                }
                return unsupported(format!(
                    "{} in company {company}: what the dependency apps and the platform hold in a company other than the session company is not known; under --companies only the tables of the apps under test are answered there (ADR-046 decision 5)",
                    t.name
                ));
            }
            if switched.is_some()
                && self.companies.iter().any(|c| c == company)
                && !self.engine.unseeded.contains_key(&(t.object as usize))
            {
                return Ok(AccessContext {
                    company: company.into(),
                    user: self.cx.user.clone(),
                });
            }
        }
        // A temporary record keeps its rows when it changes company (record/TestChangeCompanyFiltersCopy
        // DeleteContracts.al:133-136): its rows do not belong to a company.
        let Some(company) = switched.filter(|_| !temporary) else {
            return Ok(self.cx.clone());
        };
        // A company `Database.CopyCompany` made from the session company holds its rows as they were
        // (corpus:"LT Y22 Copy Company Tests"/Y22_CopyCompany_CopiesCompanyAndRows), install rows included,
        // and the rows of the restored database (test data) too: the store serves the source's there (al-runner issue 6507).
        let full_copy = self.full_copies.contains(company);
        if t.per_company
            && !temporary
            && (self.engine.unseeded.contains_key(&(t.object as usize))
                || ((self.baseline_rows.contains(&t.object) || self.backs_rows(t.object))
                    && !full_copy
                    && !self.starts_empty_in_made(company, t)))
        {
            return unsupported(format!(
                "{} in company {company}: a company BC creates holds the rows installing the apps and Company-Initialize make there, and this runtime made them only for the session company",
                t.name
            ));
        }
        Ok(AccessContext {
            company: company.into(),
            user: self.cx.user.clone(),
        })
    }

    /// Whether the per-company table `t` of a dependency app or the platform holds no row in `company`, a declared company
    /// other than the session company, in the database the run models (ADR-046 amendment 4). Its rows there are then
    /// what install code and tests write.
    ///
    /// - With test data, the restored database says (`TableProvider::holds_rows_in`): BC has what that database holds.
    /// - Without test data the run models the corpus CI database, whose "My Company" holds no row of these Base
    ///   Application tables, the same on the three supported majors: CDS Connection Setup
    ///   (record/BfInstallTests.al `SecondCompany_CdsConnectionSetup_ComparedWithSessionCompany`,
    ///   corpus PR 804), CRM Connection Setup (the same file, `SecondCompany_CrmConnectionSetup_ComparedWithSessionCompany` at :317-318,
    ///   corpus issue 811), General Ledger Setup, Sales & Receivables Setup and Company Information (the same file,
    ///   `SecondCompany_SetupTablesReadByCompanyInitialize_ComparedWithSessionCompany`), Source Code Setup
    ///   (`corpus:"LT BF Install Tests"/Companies_BaseTableRows_ReadFromATest`). Every other table there holds rows no test pins (Report Selections, No. Series, Job
    ///   Queue Entry) or is not pinned, and stays refused (decision 5).
    fn starts_empty_in(&self, company: &str, t: &TableDef) -> bool {
        let program = &self.engine.program;
        let obj = &program.objects[t.object as usize];
        let app_id = program.apps.get(obj.app as usize).map(|a| a.id.as_str());
        match &self.engine.test_data {
            Some(td) => {
                let request = al_host::testdata::TableRequest {
                    name: obj.name.clone(),
                    app_id: app_id.map(str::to_string),
                    per_company: t.per_company,
                    ..Default::default()
                };
                td.holds_rows_in(company, &request) == Some(false)
            }
            None => {
                company == CORPUS_OTHER_COMPANY
                    && app_id.zip(obj.id).is_some_and(|(a, id)| {
                        EMPTY_IN_CORPUS_OTHER_COMPANY
                            .iter()
                            .any(|(app, table)| a.eq_ignore_ascii_case(app) && *table == id)
                    })
            }
        }
    }

    /// Whether `company` is one AL code made in this run (a Company row the run did not declare, or a copy of one; ADR-046:
    /// the run's own companies are the session company and the declared ones) and `t` a table pinned to hold no row in
    /// such a company as it is made: Company Information, whose primary-key row a test inserts in the company it made
    /// with `Company.Insert` (session-system/company/Y22CopyCompany.al:90-94; the copy holds that row as it is, :132,
    /// :154). Its rows there are then what AL code wrote; a copy of the company holds them as the source did.
    fn starts_empty_in_made(&self, company: &str, t: &TableDef) -> bool {
        let program = &self.engine.program;
        let obj = &program.objects[t.object as usize];
        company != &*self.cx.company
            && !self.companies.iter().any(|c| c == company)
            && !self.full_copies.contains(company)
            && self.of_base_application(obj.app)
            && obj.id == Some(COMPANY_INFORMATION)
    }

    /// `CurrentCompany` of `rec`.
    pub(crate) fn current_company_of(&self, rec: &Rec) -> String {
        rec.borrow()
            .company
            .clone()
            .unwrap_or_else(|| self.cx.company.to_string())
    }

    /// The company a name stands for in `Open(.., Company)` and `ChangeCompany`: the empty name and
    /// the session company's name are the session company (`None`); another name must be in the
    /// Company table.
    pub(crate) fn resolve_company(&self, name: &str) -> Result<Option<Option<String>>, Signal> {
        if name.is_empty() {
            return Ok(Some(None));
        }
        Ok(self
            .find_company(name)?
            .map(|c| (c.as_str() != &*self.cx.company).then_some(c)))
    }

    /// `Record.ChangeCompany` and `RecordRef.ChangeCompany`: true once `rec` works in the company;
    /// false when no such company exists. An empty name is the session company
    /// (corpus:"Test Record Get"/Record_ChangeCompany_ValidCompany_ChangesContext).
    pub(crate) fn change_company(&mut self, rec: &Rec, args: &[Value]) -> Result<Value, Signal> {
        let name = match args.first() {
            None => String::new(),
            Some(v) => match al_builtins::native::text_of(v) {
                Some(n) => n,
                None => return unsupported(format!("ChangeCompany with {}", v.describe())),
            }
            .to_string(),
        };
        let Some(target) = self.resolve_company(&name)? else {
            // `Boolean?`: false when the answer is used (also on a temporary record), the error when
            // it is dropped (corpus:"Probe Chg Company Missing"/ChangeCompany_ToAMissingCompany_FalseOrAnError).
            if !self.ret_used && !rec.borrow().temporary {
                return Err(Self::company_missing(&name));
            }
            return Ok(Value::Boolean(false));
        };
        // The filters, the current key and the marks stay (a mark is a primary key), and a
        // temporary record keeps its rows (:25-30).
        let mut r = rec.borrow_mut();
        r.change_company_called = true;
        // The FlowFields of a temporary record follow, also when its own company stays: a share of another variable's
        // table took that variable's source company over. A record of a TableType = Temporary table always reads the
        // session's (assumption temp-record-flowfield-company).
        if self.engine.object_facts[r.table as usize].table_type != Some(al_ir::TableType::Temporary)
            && let Some(id) = &mut r.temp_id
        {
            id.set_source_company(target.as_deref());
        }
        if r.company == target {
            return Ok(Value::Boolean(true));
        }
        r.company = target;
        Ok(Value::Boolean(true))
    }

    /// `Database.CopyCompany(SourceName, DestinationName)`. The errors: a source that is not a company is RecordNotFound
    /// on the Company table and makes no destination, also when the result is used; the source as its own destination is
    /// RecordExists (corpus:"LT O Small Builtins"/O_Database_CopyCompany). The destination names that fail, and the result `true`
    /// of a copy: session-system/company/Y22CopyCompany.al (corpus pin 92031e20, BC 27-29). Every other shape is
    /// refused.
    pub(crate) fn copy_company(&mut self, args: &[Value]) -> Result<Value, Signal> {
        if self.copy_company.as_ref().is_some_and(|c| !c.copied) {
            return unsupported(
                "Database.CopyCompany inside a subscriber of a Database.CopyCompany (no stable result: LtCsModeTests.al header)",
            );
        }
        let (Some(source), Some(destination)) = (
            args.first().and_then(al_builtins::native::text_of),
            args.get(1).and_then(al_builtins::native::text_of),
        ) else {
            return unsupported("Database.CopyCompany with arguments that are not text");
        };
        let (source, destination) = (source.to_string(), destination.to_string());
        let source_is = self.company_spelled(&source)?;
        let destination_is = self.company_spelled(&destination)?;
        // Errors whose result form is not pinned.
        let statement_only = |s: &Self, e: Signal| {
            if s.ret_used {
                unsupported("Database.CopyCompany with the result used, on an error only its statement form pins")
            } else {
                Err(e)
            }
        };
        match source_is {
            // corpus:"LT O Small Builtins"/O_Database_CopyCompany; with the result used: Y22CopyCompany.al Y22_CopyCompany_ReturnValueMissingSource.
            Some(false) if destination_is == Some(false) => {
                let e = crate::transactions::al_error_code(
                    &format!("The Company does not exist. Identification fields and values: Name='{source}'"),
                    "DB:RecordNotFound",
                );
                Err(e)
            }
            Some(true) if destination == source => {
                // corpus:"LT O Small Builtins"/O_Database_CopyCompany.
                let e = crate::transactions::al_error_code(
                    &format!(
                        "The record in table Company already exists. Identification fields and values: Name='{destination}'"
                    ),
                    "DB:RecordExists",
                );
                statement_only(self, e)
            }
            // Y22CopyCompany.al Y22_CopyCompany_DestinationNames ('').
            Some(true) if destination.is_empty() => {
                let e = crate::transactions::al_error_code(
                    "Company name cannot be empty or only consist of spaces.",
                    "DB:Ok",
                );
                statement_only(self, e)
            }
            // Y22CopyCompany.al Y22_CopyCompany_DestinationNames (31 characters; the Company name holds 30).
            Some(true) if destination.chars().count() > 30 && destination_is.is_none() => {
                let e = crate::transactions::al_error_code(
                    &format!(
                        "The length of the string is {}, but it must be less than or equal to 30 characters. Value: {destination}",
                        destination.chars().count()
                    ),
                    "StringLengthExceeded",
                );
                statement_only(self, e)
            }
            // Y22CopyCompany.al Y22_CopyCompany_DestinationNames (the source's name in lower case).
            Some(true) if destination != source && destination.to_lowercase() == source.to_lowercase() => {
                let e = crate::transactions::al_error_code(
                    &format!(
                        "Cannot rename or create a new company with the name ({destination}) because a company with the same name already exists"
                    ),
                    "DB:Ok",
                );
                statement_only(self, e)
            }
            Some(true) if destination_is == Some(false) && !destination.trim().is_empty() => {
                self.copy_company_rows(&source, &destination)?;
                // Y22CopyCompany.al Y22_CopyCompany_ReturnValue: true.
                Ok(if self.ret_used {
                    Value::Boolean(true)
                } else {
                    Value::Null
                })
            }
            _ => unsupported(
                "Database.CopyCompany with these names (not pinned: a missing source with an existing destination, another existing company as the destination, a name in another case, a name of spaces)",
            ),
        }
    }

    /// The copy of `Database.CopyCompany` (corpus:"LT Y22 Copy Company Tests"/Y22_CopyCompany_CopiesCompanyAndRows,
    /// corpus pin 92031e20): a new Company row with the destination's name, `Evaluation Company` as the source's,
    /// `Display Name` and `Business Profile Id` empty, a new `Id` and `SystemId`; every per-company row of the source as it
    /// is (system fields included); tables that are not per company unchanged. No trigger or table event of a copied row
    /// and no database trigger runs; the Company's `OnAfterInsertEvent` runs once for the new row.
    fn copy_company_rows(&mut self, source: &str, destination: &str) -> Result<Value, Signal> {
        // Copying the session company inside a test meets the test runner's own row on BC
        // (types/variant/OSmallBuiltins.al:87-90).
        if self.in_test_codeunit && source == &*self.cx.company {
            return unsupported(
                "Database.CopyCompany of the session company while a test runs: on BC it meets the test runner's own row in Test Method Line (types/variant/OSmallBuiltins.al:87-90; the error is not pinned)",
            );
        }
        // The copy is part of the session's transaction (Y22CopyCompany.al Y22_CopyCompany_InWriteTransaction: a rollback
        // removes it). That probe wrote only a shared table before the copy; whether the copy takes the source's own
        // uncommitted rows, or a Company row written in the transaction, is not pinned.
        if self.store.company_changed(source) {
            return unsupported(
                "Database.CopyCompany of a company with rows written in the open transaction (not pinned)",
            );
        }
        // A company AL code made in the run is copied as without the opt-in: its rows are what AL code wrote there
        // (Y22CopyCompany.al copies such a company, the corpus runs under the opt-in).
        if source != &*self.cx.company && self.companies.iter().any(|c| c == source) {
            return unsupported(
                "Database.CopyCompany of a company other than the session company under --companies (ADR-046 decision 5: its rows are not all known)",
            );
        }
        let Some(t) = self.company_table() else {
            return unsupported("Database.CopyCompany without the Company table");
        };
        if self.store.table_changed(&self.cx, &t) {
            return unsupported(
                "Database.CopyCompany after a write to the Company table in the open transaction (not pinned)",
            );
        }
        // The Company's database trigger was not observed (LtCs*.al bind only the table events).
        if self.global_enabled(&t, crate::globaltriggers::GlobalOp::Insert)? {
            return unsupported(
                "Database.CopyCompany with the database insert trigger on for the Company table (not pinned)",
            );
        }
        let key = ops::convert(Value::Text(source.to_string().into()), &t.fields[0].ty)
            .map_err(|_| Signal::Unsupported("Database.CopyCompany: a source name that is no Company key".into()))?;
        let Some(source_row) = self
            .store
            .get(&self.cx, &t, &[key])
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?
        else {
            return unsupported("Database.CopyCompany of a company that has no row in the Company table");
        };
        let at = |id: u32| t.fields.iter().position(|f| f.id == id);
        let (Some(name_at), Some(evaluation_at), Some(id_at)) = (at(1), at(2), at(8000)) else {
            return unsupported("Database.CopyCompany on a Company table without Name, Evaluation Company and Id");
        };
        // Only these fields were observed; a source with any other field set (system fields aside) is not pinned.
        for (i, f) in t.fields.iter().enumerate() {
            let observed = [1, 2, 3, 8000, 8005].contains(&f.id) || f.id >= 2_000_000_000;
            let default = self.default_value(&f.ty);
            if !observed && !ops::compare(&source_row[i], &default).is_ok_and(|o| o.is_eq()) {
                return unsupported(format!(
                    "Database.CopyCompany of a company whose field {} is set (what the copy holds there is not pinned)",
                    f.name
                ));
            }
        }
        let Value::Record(company) = self.default_value(&al_builtins::value::RtType::Record(t.object, false)) else {
            unreachable!("a record type makes a record")
        };
        {
            let mut c = company.borrow_mut();
            c.fields[name_at] = ops::convert(Value::Text(destination.to_string().into()), &t.fields[name_at].ty)
                .map_err(|_| {
                    Signal::Unsupported("Database.CopyCompany: a destination name that is no Company key".into())
                })?;
            c.fields[evaluation_at] = source_row[evaluation_at].clone();
        }
        let outer = self.copy_company.replace(CopyCompanyInsert {
            rec: company.clone(),
            source: source.to_string(),
            destination: destination.to_string(),
            name_at,
            id_at,
            source_stamp: self.store.company_stamp(source),
            copied: false,
        });
        let inserted = self.record_op(
            al_builtins::record_op::RecordOp::Insert,
            &company,
            &mut [Value::Boolean(false)],
        );
        self.copy_company = outer;
        inserted?;
        Ok(Value::Null)
    }

    /// Whether `rec` is the Company row the running `Database.CopyCompany` inserts.
    pub(crate) fn is_copy_company_row(&self, rec: &Rec) -> bool {
        self.copy_company.as_ref().is_some_and(|c| Rc::ptr_eq(&c.rec, rec))
    }

    /// After the Before insert event of a Company row: a plain `Insert()` gives Rec its Id. For the Company row
    /// `Database.CopyCompany` inserts, between the Before and the After insert event, the new company gets its
    /// Id and the rows of the source, under the Name the Before subscribers left in Rec (LtCsModeTests.al `Before_SetsName_After_Reads`:
    /// the rows are in the company of the changed name). Rec.Id is empty in the Before event and set in the After event, the
    /// new company does not exist before it (LtCsCombinedTests.al header, LtCsModeTests.al `Before_ReadsRows`). A Name changed to
    /// another that is free is the measured one; any other name the subscribers set is not pinned. A Company insert by a
    /// subscriber of the copy is not pinned (LtCsModeTests.al header: no stable result).
    pub(crate) fn company_insert_after_before_event(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run_trigger: bool,
    ) -> Result<(), Signal> {
        if !self.is_company_table(t) {
            return Ok(());
        }
        if self.copy_company.as_ref().is_none_or(|c| c.copied) {
            // A plain Company insert: Rec.Id is empty in the Before event and set in the After event, as for the copy
            // (LtCsCombinedTests.al header and `setup log 5`, BC 27-29). Only the insert with RunTrigger false is measured
            // (`setup log 3`, rt=No); an `Insert(true)` keeps main's result, and a preset Id stays.
            let id_at = t.fields.iter().position(|f| f.id == 8000);
            if let Some(i) = id_at
                && !run_trigger
                && !rec.borrow().temporary
                && matches!(rec.borrow().fields[i], Value::Guid(g) if g == [0; 16])
            {
                rec.borrow_mut().fields[i] = Value::Guid(self.fresh_guid());
            }
            return Ok(());
        }
        if !self.is_copy_company_row(rec) {
            return unsupported(
                "a Company insert by a subscriber of Database.CopyCompany (no stable result: LtCsModeTests.al header)",
            );
        }
        let Some(c) = self.copy_company.as_ref() else {
            return Ok(());
        };
        let (source, destination, name_at, id_at) = (c.source.clone(), c.destination.clone(), c.name_at, c.id_at);
        if self.store.company_stamp(&source) != c.source_stamp {
            return unsupported(
                "Database.CopyCompany of a source company that a subscriber of the Company insert wrote into before the copy (not pinned: the cells copy an untouched source)",
            );
        }
        let name = al_builtins::native::text_of(&rec.borrow().fields[name_at]).map(|n| n.to_string());
        let Some(name) = name else {
            return unsupported("Database.CopyCompany: a Name a subscriber left that is no text");
        };
        if name != destination && !(self.company_spelled(&name)? == Some(false) && !name.trim().is_empty()) {
            return unsupported(
                "Database.CopyCompany with a subscriber that sets the Company Name to a taken, empty or other-case name (not pinned: only a free name, LtCsModeTests.al Before_SetsName_After_Reads)",
            );
        }
        rec.borrow_mut().fields[id_at] = Value::Guid(self.fresh_guid());
        self.store.copy_company(&source, &name);
        if let Some(c) = self.copy_company.as_mut() {
            c.copied = true;
        }
        if source == *self.cx.company || self.full_copies.contains(&source) {
            self.full_copies.insert(name);
        }
        Ok(())
    }

    /// Whether `name` is a company spelled exactly so (`Some(true)`), no company in any case (`Some(false)`), or a
    /// company spelled in another case or a name that is no key of the Company table (`None`).
    fn company_spelled(&self, name: &str) -> Result<Option<bool>, Signal> {
        if self.find_company(name)?.is_some() {
            return Ok(Some(true));
        }
        let Some(t) = self.company_table() else {
            return Ok(Some(false));
        };
        let Ok(key) = ops::convert(Value::Text(name.to_string().into()), &t.fields[0].ty) else {
            return Ok(None);
        };
        let row = self
            .store
            .get(&self.cx, &t, &[key])
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        Ok(row.is_none().then_some(false))
    }

    /// Marks the session company as an evaluation company: its row of the Company table gets `Evaluation Company` Yes
    /// (field 2), committed. BCApps' CI creates the Uncategorized lane's company so (`New-CompanyInBcContainer
    /// -evaluationCompany`, build/scripts/ImportTestDataInBcContainer.ps1:903, :954); a recipe fact, not a language rule.
    /// Without the Company table, or without the session company's row, nothing changes.
    pub fn mark_evaluation_company(&mut self) {
        let Some(t) = self.company_table() else { return };
        let Some(at) = t.fields.iter().position(|f| f.id == 2) else {
            return;
        };
        let Ok(key) = ops::convert(Value::Text(self.cx.company.to_string().into()), &t.fields[0].ty) else {
            return;
        };
        let Ok(Some(mut row)) = self.store.get(&self.cx, &t, &[key]) else {
            return;
        };
        row[at] = Value::Boolean(true);
        if self.store.modify(&self.cx, &t, row).is_ok() {
            self.commit_transaction();
        }
    }

    /// Before a Company row goes: the session company's row stays (not pinned). A company deleted
    /// with or without triggers takes its data with it and a new company of the name starts empty
    /// (record/TestChangeCompanyFiltersCopyDeleteContracts.al:170-212 with triggers, :425-461
    /// DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty without).
    pub(crate) fn before_company_row_delete(&mut self, name: &str, _run_trigger: bool) -> Result<(), Signal> {
        if !self.cx.company.is_empty() && name == &*self.cx.company {
            return unsupported("Delete of the session company's row in the Company table (not pinned)");
        }
        Ok(())
    }

    /// After a Company row went: the company's rows are gone.
    pub(crate) fn after_company_row_delete(&mut self, name: &str) {
        self.store.drop_company(name);
        self.full_copies.remove(name);
    }
}

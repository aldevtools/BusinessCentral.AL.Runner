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
//! points: `find_company`, `cx_for`, `change_company`. `Database.CopyCompany` and the Company insert
//! events of its new row: `copy_company_rows`, `copy_company_insert_event`.

use crate::Session;
use crate::records::Rec;
use al_builtins::describe::Describe;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::Value;
use al_data::{AccessContext, Store, TableDef};
use al_ir::{BASE_APPLICATION_APP_ID, SYSTEM_APPLICATION_APP_ID};

/// The object id of the platform's Company table.
pub(crate) const COMPANY_TABLE: u32 = 2_000_000_006;

/// The company of the corpus CI database other than the session company (record/BfInstallTests.al:47-64).
const CORPUS_OTHER_COMPANY: &str = "My Company";

/// System Application's User Login table.
const USER_LOGIN: u32 = 9008;

/// The platform's Windows Language table.
const WINDOWS_LANGUAGE: u32 = 2_000_000_045;

/// The platform's AllObjWithCaption table.
const ALL_OBJ_WITH_CAPTION: u32 = 2_000_000_058;

/// Base Application's Company Information table.
const COMPANY_INFORMATION: u32 = 79;

/// The Base Application tables that hold no row in [`CORPUS_OTHER_COMPANY`] (see [`Session::starts_empty_in`]): Company
/// Information, General Ledger Setup, Source Code Setup, Sales & Receivables Setup, CDS Connection Setup, CRM Connection
/// Setup.
const EMPTY_IN_CORPUS_OTHER_COMPANY: [u32; 6] = [79, 98, 242, 311, 5330, 7200];

impl Session {
    /// The Company table, if the program compiled it.
    pub(crate) fn company_table(&self) -> Option<std::sync::Arc<TableDef>> {
        let oi = self
            .engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.id == Some(COMPANY_TABLE) && o.table.is_some())?;
        self.engine.tables[oi].clone()
    }

    /// CompanyProperty.DisplayName: non-empty (session-system/TestBCPlatformContracts.al:CompanyProperty_DisplayName_NonEmpty).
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
        self.engine.program.objects[t.object as usize].id == Some(COMPANY_TABLE)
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
        // The name is case sensitive (record/TestChangeCompanyFiltersCopyDeleteContracts.al:243-245).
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
        let company = r.company.as_deref().unwrap_or(&self.cx.company);
        // ADR-046 decision 5, under the `--companies` opt-in: in a declared company other than the session company only
        // the per-company tables of the apps under test are answered, unless the backup was explicitly selected to supply
        // that company's rows.
        if !self.companies.is_empty() && t.per_company && !r.temporary {
            if let Some(why) = self.company_unknown.get(&(company.to_string(), t.object)) {
                return unsupported(format!("{} in company {company}: {why}", t.name));
            }
            if !company.is_empty()
                && company != self.companies[0]
                && self.companies.iter().any(|c| c == company)
                && !self.backed_companies.iter().any(|known| known == company)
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
            if self.decision_5_covers(company, t, r.temporary) {
                if self.starts_empty_in(company, t) {
                    return Ok(AccessContext {
                        company: company.into(),
                        user: self.cx.user.clone(),
                    });
                }
                if self.install_reads_user_login(company, t) {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::InstallUserLoginOtherCompany,
                    );
                    return Ok(AccessContext {
                        company: company.into(),
                        user: self.cx.user.clone(),
                    });
                }
                if self.install_reads_windows_language(company, t) {
                    return Ok(AccessContext {
                        company: company.into(),
                        user: self.cx.user.clone(),
                    });
                }
                return Err(Self::decision_5_refusal(company, t));
            }
            if r.company.is_some()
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
        let Some(company) = r.company.as_ref().filter(|_| !r.temporary) else {
            return Ok(self.cx.clone());
        };
        // A company `Database.CopyCompany` made from the session company holds its rows as they were
        // (session-system/company/Y22CopyCompany.al:Y22_CopyCompany_CopiesCompanyAndRows), install rows included,
        // and the rows of the restored database (test data) too: the store serves the source's there (al-runner issue 6507).
        let full_copy = self.full_copies.contains(company.as_str());
        if t.per_company
            && !r.temporary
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
            company: company.clone().into(),
            user: self.cx.user.clone(),
        })
    }

    /// Whether ADR-046 decision 5 applies to a record of table `t` in `company` (under the `--companies` opt-in): a declared
    /// company other than the session company, a per-company table of neither the apps under test nor a backup that was
    /// selected to supply that company's rows.
    fn decision_5_covers(&self, company: &str, t: &TableDef, temporary: bool) -> bool {
        !self.companies.is_empty()
            && t.per_company
            && !temporary
            && !company.is_empty()
            && company != self.companies[0]
            && self.companies.iter().any(|c| c == company)
            && !self
                .engine
                .install_facts
                .get()
                .is_some_and(|f| f.under_test_tables.contains(&(t.object as usize)))
            && !self.backed_companies.iter().any(|known| known == company)
    }

    fn decision_5_refusal(company: &str, t: &TableDef) -> Signal {
        Signal::unsupported(format!(
            "{} in company {company}: what the dependency apps and the platform hold in a company other than the session company is not known; under --companies only the tables of the apps under test are answered there (ADR-046 decision 5)",
            t.name
        ))
    }

    /// Whether a record of `t` in `company` is the install session's read of System Application's User Login in the other
    /// company of the corpus CI database. BC answers the read there, in company open and in the install code, and the
    /// install session does not create or change the row (install-upgrade/IsInstallSessionTests.al:90-93, fixtures
    /// IsInstallSession.al:78-87, :126-143, :176-188, corpus 31df2f4d, 76bf0c44). Which row BC holds there is not measured,
    /// only that the answer does not change: the store's answer (no row, as nothing wrote one) runs through the assumption
    /// `install-user-login-other-company`. A write refuses (`refuse_install_other_company_write`); with test data, in another
    /// company or outside install code the read refuses as decision 5 says.
    fn install_reads_user_login(&self, company: &str, t: &TableDef) -> bool {
        self.install_scope
            && self.engine.test_data.is_none()
            && company == CORPUS_OTHER_COMPANY
            && self.is_table_of_app(t, USER_LOGIN, SYSTEM_APPLICATION_APP_ID)
    }

    /// Whether a record of `t` in `company` is the install session's read of the platform's Windows Language in the other
    /// company of the corpus CI database or with no company chosen (OnInstallAppPerDatabase). BC reads the same rows there
    /// as in the session company and in the test session: in the company-open subscriber and OnInstallAppPerCompany of
    /// both companies and in OnInstallAppPerDatabase, Count, Get of present and missing rows, an equality SetRange with
    /// FindSet and Next, and a RecordRef checksum over every field of every row (install-upgrade/
    /// WlInstallWindowsLanguageTests.al:117-129, :156-165, fixtures WlInstallWindowsLanguage.al:61-82, :84-133). The
    /// whole content of the table is the same, and the provider does not depend on the company: in the other company
    /// every read is answered. With no company chosen only the measured operations are (`install_blank_company_read`). A
    /// write refuses (`refuse_install_other_company_write`, and the blank-company refusal of `record_op_inner`); with test
    /// data, in another company or outside install code the read refuses as before.
    pub(crate) fn install_reads_windows_language(&self, company: &str, t: &TableDef) -> bool {
        self.install_scope
            && self.engine.test_data.is_none()
            && (company == CORPUS_OTHER_COMPANY || company.is_empty())
            && self.is_table_of_app(t, WINDOWS_LANGUAGE, crate::platform::objects::al_sema_platform_app_id())
    }

    /// Whether `method` on `t` with no company chosen (`args` its arguments) is an operation the install session measures
    /// there: on the platform's Windows Language Count, Get, FindSet and Next (`install_reads_windows_language`,
    /// WlInstallWindowsLanguage.al:84-133); on a table of an app, CalcFields of lookup FlowFields into AllObjWithCaption
    /// (`install_blank_company_lookup`).
    pub(crate) fn install_blank_company_read(
        &self,
        method: al_builtins::record_op::RecordOp,
        t: &TableDef,
        args: &[Value],
    ) -> bool {
        use al_builtins::record_op::RecordOp;
        match method {
            RecordOp::Count | RecordOp::Get | RecordOp::FindSet | RecordOp::Next => {
                self.install_reads_windows_language("", t)
            }
            RecordOp::CalcFields => self.install_blank_company_lookup(t, args),
            _ => false,
        }
    }

    /// Whether a CalcFields of the field positions `args` on a record of the per-company table `t`, in OnInstallAppPerDatabase
    /// (no company chosen), is the one the corpus measures: each asked field a FlowField `lookup` of "Object Caption" or
    /// "Object Name" of the platform's AllObjWithCaption `where("Object Type" = const(Codeunit), "Object ID" = field(..))`.
    /// BC calculates them there as the test session does (install-upgrade/install-triggers/AllObjInstallColumns.al:485-540 `CheckCu` 'db', fixture
    /// xapp-a/AllObjInstallXa.al:48-66 table 94698 and :386-394 `TryCuDescribe`). Without test data only, as the probe ran.
    fn install_blank_company_lookup(&self, t: &TableDef, args: &[Value]) -> bool {
        let program = &self.engine.program;
        let platform = crate::platform::objects::al_sema_platform_app_id();
        let looks_up_caption_or_name = |a: &Value| {
            let Value::Integer(p) = a else { return false };
            let own = program.objects[t.object as usize].table.as_ref();
            let Some(calc) = own
                .and_then(|d| d.fields.get(*p as usize))
                .and_then(|f| f.calc.as_ref())
            else {
                return false;
            };
            let source = &program.objects[calc.table];
            let name_of = |f: usize| {
                source
                    .table
                    .as_ref()
                    .and_then(|d| d.fields.get(f))
                    .map(|f| f.name.as_str())
            };
            let codeunit = |v: &al_ir::CalcValue| {
                matches!(v, al_ir::CalcValue::Const(al_ir::Const::Option(i, names))
                    if names.get(*i as usize).map(String::as_str) == Some("Codeunit"))
            };
            let conds = &calc.conds;
            calc.method == al_ir::CalcMethod::Lookup
                && !calc.negate
                && source.id == Some(ALL_OBJ_WITH_CAPTION)
                && program
                    .apps
                    .get(source.app as usize)
                    .is_some_and(|a| a.id.eq_ignore_ascii_case(platform))
                && matches!(calc.field.and_then(name_of), Some("Object Caption" | "Object Name"))
                && conds.len() == 2
                && name_of(conds[0].field) == Some("Object Type")
                && codeunit(&conds[0].value)
                && name_of(conds[1].field) == Some("Object ID")
                && matches!(conds[1].value, al_ir::CalcValue::Field(_))
        };
        self.install_scope
            && self.engine.test_data.is_none()
            && !args.is_empty()
            && args.iter().all(looks_up_caption_or_name)
    }

    /// Whether `t` is table `id` of the app `app_id`.
    fn is_table_of_app(&self, t: &TableDef, id: u32, app_id: &str) -> bool {
        let program = &self.engine.program;
        let obj = &program.objects[t.object as usize];
        obj.id == Some(id)
            && program
                .apps
                .get(obj.app as usize)
                .is_some_and(|a| a.id.eq_ignore_ascii_case(app_id))
    }

    /// A write of `method` to a record an install-session read of the other company covers (`install_reads_user_login`,
    /// `install_reads_windows_language`) is refused as decision 5 refuses it: only the read is measured.
    pub(crate) fn refuse_install_other_company_write(
        &self,
        rec: &Rec,
        t: &TableDef,
        writes: bool,
    ) -> Result<(), Signal> {
        let r = rec.borrow();
        let company = r.company.as_deref().unwrap_or(&self.cx.company);
        if writes
            && self.decision_5_covers(company, t, r.temporary)
            && (self.install_reads_user_login(company, t) || self.install_reads_windows_language(company, t))
        {
            return Err(Self::decision_5_refusal(company, t));
        }
        Ok(())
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
    ///   (`BfInstallTests.al:74-95`). Every other table there holds rows no test pins (Report Selections, No. Series, Job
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
                    && app_id.is_some_and(|a| a.eq_ignore_ascii_case(BASE_APPLICATION_APP_ID))
                    && obj.id.is_some_and(|id| EMPTY_IN_CORPUS_OTHER_COMPANY.contains(&id))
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
            && program
                .apps
                .get(obj.app as usize)
                .is_some_and(|a| a.id.eq_ignore_ascii_case(BASE_APPLICATION_APP_ID))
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
    /// (record/TestRecordGet.al:145-153).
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
            // it is dropped (record/TestChangeCompanyFiltersCopyDeleteContracts.al:221-231).
            if !self.ret_used && !rec.borrow().temporary {
                return Err(Self::company_missing(&name));
            }
            return Ok(Value::Boolean(false));
        };
        // The filters, the current key and the marks stay (a mark is a primary key), and a
        // temporary record keeps its rows (:25-30).
        let mut r = rec.borrow_mut();
        r.change_company_called = true;
        if r.company == target {
            return Ok(Value::Boolean(true));
        }
        r.company = target;
        Ok(Value::Boolean(true))
    }

    /// `Database.CopyCompany(SourceName, DestinationName)`. The errors: a source that is not a company is RecordNotFound
    /// on the Company table and makes no destination, also when the result is used; the source as its own destination is
    /// RecordExists (types/variant/OSmallBuiltins.al:92-112). The destination names that fail, and the result `true`
    /// of a copy: session-system/company/Y22CopyCompany.al (corpus pin 92031e20, BC 27-29). Every other shape is
    /// refused.
    pub(crate) fn copy_company(&mut self, args: &[Value]) -> Result<Value, Signal> {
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
            // OSmallBuiltins.al:98, :106-108; with the result used: Y22CopyCompany.al Y22_CopyCompany_ReturnValueMissingSource.
            Some(false) if destination_is == Some(false) => {
                let e = crate::transactions::al_error_code(
                    &format!("The Company does not exist. Identification fields and values: Name='{source}'"),
                    "DB:RecordNotFound",
                );
                Err(e)
            }
            Some(true) if destination == source => {
                // OSmallBuiltins.al:102, :109-110.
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

    /// The copy of `Database.CopyCompany` (session-system/company/Y22CopyCompany.al:Y22_CopyCompany_CopiesCompanyAndRows,
    /// corpus pin 92031e20): a new Company row with the destination's name, `Evaluation Company` as the source's,
    /// `Display Name` and `Business Profile Id` empty, a new `Id` and `SystemId`; every per-company row of the source as it
    /// is (system fields included); tables that are not per company unchanged. No trigger or table event of a copied row
    /// and no database trigger runs; the Company's `OnAfterInsertEvent` runs once for the new row. Its insert events:
    /// [`Session::copy_company_insert_event`].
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
        // The Company's database insert trigger during the copy was not observed (Y22CopyCompany.al does not set it up; the
        // probe of assumption copycompany-company-insert-events cannot: GetDatabaseTableTriggerSetup is cached per session).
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
        let at = |id: u32| crate::hostvalues::position_of(&t, id);
        let (Some(name_at), Some(evaluation_at), Some(_)) = (at(1), at(2), at(8000)) else {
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
        self.store.copy_company(source, destination);
        let full_copy = (source == &*self.cx.company || self.full_copies.contains(source))
            && self.full_copies.insert(destination.to_string());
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
        // The Id comes after OnBeforeInsertEvent (`copy_company_before_insert`). The insert runs no trigger of the Company
        // table; its events get RunTrigger true (`copy_company_insert_event`).
        self.copy_company_insert = true;
        let inserted = self.record_op(
            al_builtins::record_op::RecordOp::Insert,
            &company,
            &mut [Value::Boolean(false)],
        );
        self.copy_company_insert = false;
        // A failed copy leaves no new company (CopyCompanyInsertEvents.al:276-279, :327-330: the transaction's rollback
        // takes the rows and the Company row); it is no full copy either.
        if inserted.is_err() && full_copy {
            self.full_copies.remove(destination);
        }
        inserted?;
        Ok(Value::Null)
    }

    /// The Company's insert events of the row [`Session::copy_company_rows`] inserts (assumption
    /// copycompany-company-insert-events, corpus branch probe-copycompany-insert-events,
    /// session-system/company/CopyCompanyInsertEvents.al, its pull request not open yet): OnBeforeInsertEvent, then
    /// OnAfterInsertEvent, once each, both with RunTrigger true (:141, :176). The record_op of the insert raises no other
    /// event. While the subscribers run the mark is off, so a Company insert they make is an insert of its own.
    pub(crate) fn copy_company_insert_event(&mut self, t: &TableDef, event: &str, rec: &Rec) -> Result<(), Signal> {
        self.copy_company_insert = false;
        let r = match event {
            "onbeforeinsertevent" => self.copy_company_before_insert(t, rec),
            "onafterinsertevent" => self.copy_company_after_insert(t, rec),
            other => unsupported(format!("Database.CopyCompany: the Company's {other} (not measured)")),
        };
        self.copy_company_insert = true;
        r
    }

    /// OnBeforeInsertEvent of the copy's Company row: its subscribers see a null Id and a SystemId (:177), and the row gets
    /// its Id after them. A change to Display Name or Evaluation Company is kept (:198, :223-228); an error fails the copy
    /// (:244, :276-279). The probe's subscriber reads and changes only `Rec` and logs in memory (:13): one that reaches a
    /// table of the database or commits, or changes another field, refuses.
    fn copy_company_before_insert(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let Some(id_at) = crate::hostvalues::position_of(t, 8000) else {
            return unsupported("Database.CopyCompany on a Company table without Id");
        };
        if self.listened(t, "onbeforeinsertevent", None)? {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CopycompanyCompanyInsertEvents);
            let (accesses, commits) = (self.store.accesses(), self.commits);
            let entered = rec.borrow().fields.clone();
            let raised = self.raise_table_event(t, "onbeforeinsertevent", rec, None, true, None);
            if self.store.accesses() != accesses || self.commits != commits {
                return unsupported(
                    "Database.CopyCompany: a subscriber of the Company's OnBeforeInsertEvent that reads or writes a table or commits (not measured)",
                );
            }
            raised?;
            let r = rec.borrow();
            let kept = |i: usize| [2, 3].contains(&t.fields[i].id);
            if let Some(i) = (0..t.fields.len())
                .find(|&i| !kept(i) && !ops::compare(&entered[i], &r.fields[i]).is_ok_and(|o| o.is_eq()))
            {
                return unsupported(format!(
                    "Database.CopyCompany: a subscriber of the Company's OnBeforeInsertEvent that changes {} (not measured)",
                    t.fields[i].name
                ));
            }
        }
        let id = self.fresh_guid();
        rec.borrow_mut().fields[id_at] = Value::Guid(id);
        Ok(())
    }

    /// OnAfterInsertEvent of the copy's Company row, as main ran it (Y22CopyCompany.al:136, 'company insert LT Y22 Dst;'),
    /// with RunTrigger true (CopyCompanyInsertEvents.al:176); an error fails the copy (:295, :327-330). Flagged when a
    /// subscriber declares RunTrigger: only the probe measures its value.
    fn copy_company_after_insert(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        if !self.listened(t, "onafterinsertevent", None)? {
            return Ok(());
        }
        let engine = self.engine.clone();
        let declares_run_trigger = self
            .event_subscribers(t.object as usize, "onafterinsertevent")?
            .iter()
            .any(|s| {
                let r = &engine.program.objects[s.object].routines[s.routine];
                r.locals[..r.params]
                    .iter()
                    .any(|p| p.name.eq_ignore_ascii_case("RunTrigger"))
            });
        if declares_run_trigger {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CopycompanyCompanyInsertEvents);
        }
        self.raise_table_event(t, "onafterinsertevent", rec, None, true, None)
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

/// The companies the selected test-data provider explicitly backs (`Session::backed_companies`).
pub(crate) fn backed_companies(engine: &crate::Engine) -> Vec<String> {
    engine
        .test_data
        .as_ref()
        .and_then(|data| data.provider.known_companies())
        .unwrap_or_default()
}

/// The companies the host declares for a session of `engine` working in `company`. Without test data the session company
/// is the host's (ADR-058 `company.name` may rename it), and it is the first of the list (ADR-046 decision 2): the list
/// follows it, so install code, the Company table and `CompanyName()` agree. A list the rename would give a company twice
/// stays as given: the command line refuses it before the run (`alrunner-cli` `stability::check_company_names`). With
/// test data the restored company and the backup's list stay as they are.
fn declared_companies(engine: &crate::Engine, host: &al_host::Host, company: &str) -> al_host::Companies {
    let declared = host.identity.companies();
    match &engine.test_data {
        None => declared.with_session_renamed(company).unwrap_or(declared),
        Some(_) => declared,
    }
}

/// The platform identity of the session of `host`: all companies, when the host declares them, are the restored test
/// data's.
pub(crate) fn host_ident(engine: &crate::Engine, host: &al_host::Host, company: &str) -> crate::platform::Ident {
    let mut ident = crate::platform::Ident::of(host);
    let declared = declared_companies(engine, host, company);
    let restored = match declared {
        al_host::Companies::All => engine
            .test_data
            .as_ref()
            .map(|td| td.provider.known_companies().unwrap_or_else(|| td.provider.companies())),
        _ => None,
    };
    ident.resolve_companies(declared, restored);
    ident
}

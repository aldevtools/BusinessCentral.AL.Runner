//! What the apps of the corpus CI database hold in "My Company", its company other than the session company (ADR-046
//! amendments 4 and 13, al-runner issue 12177): the one owner of which of their per-company tables a run without test data
//! answers as empty there. A table corpus tests pin as empty is a clean answer ([`PINNED_EMPTY`]). On a run known to be of W1
//! (`Engine::w1_database`) each other table that a sweep of that database looked at and found without rows, on the version
//! of the run, or else the nearest measured one (`al_version::other_company_tables`), is empty too: assumption
//! `other-company-empty-tables`. After AL code
//! deleted the company and inserted it again, so are the swept tables that held rows. The sweep says nothing about a company
//! without its row or one that holds a copy of the session company. The rest stays refused (decision 5).
//!
//! Entry point: `Session::empty_in_corpus_other_company`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_data::TableDef;
use al_ir::{BASE_APPLICATION_APP_ID, TableType};

/// The company of the corpus CI database other than the session company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder).
pub(super) const CORPUS_OTHER_COMPANY: &str = "My Company";

/// The id of the app System Application, which holds the table User Login.
const SYSTEM_APPLICATION_APP_ID: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

/// The (app id, table id) of the tables that corpus tests pin to hold no row in [`CORPUS_OTHER_COMPANY`], the same on the
/// three supported majors:
/// - Company Information, General Ledger Setup, Sales & Receivables Setup (record/BfInstallTests.al
///   `SecondCompany_SetupTablesReadByCompanyInitialize_ComparedWithSessionCompany`), Source Code Setup
///   (`corpus:"LT BF Install Tests"/Companies_BaseTableRows_ReadFromATest`), CDS Connection Setup (the same file,
///   `SecondCompany_CdsConnectionSetup_ComparedWithSessionCompany`, corpus PR 804) and CRM Connection Setup
///   (`SecondCompany_CrmConnectionSetup_ComparedWithSessionCompany` at :317-318, corpus issue 811) of Base Application;
/// - User Login (9008) of System Application: install-upgrade/UlInstallUserLoginTests.al
///   (`CompanyOpen_ChangeCompany_UserLoginRows`, `InstallPerCompany_ChangeCompany_UserLoginRows`,
///   `InstallPerDatabase_UserLoginRows`, `TestSession_Control_UserLoginRows`: IsEmpty Yes, Count 0, FindFirst and Get find
///   no row there).
const PINNED_EMPTY: [(&str, u32); 7] = [
    (BASE_APPLICATION_APP_ID, 79),
    (BASE_APPLICATION_APP_ID, 98),
    (BASE_APPLICATION_APP_ID, 242),
    (BASE_APPLICATION_APP_ID, 311),
    (BASE_APPLICATION_APP_ID, 5330),
    (BASE_APPLICATION_APP_ID, 7200),
    (SYSTEM_APPLICATION_APP_ID, 9008),
];

/// The apps of the measured database that declare a per-company table: System Application, Business Foundation, Base
/// Application, System Application Test Library and Test Runner. A table of any other app was not there to be looked at.
const MEASURED_APPS: [&str; 5] = [
    SYSTEM_APPLICATION_APP_ID,
    "f3552374-a1f2-4356-848e-196002525837",
    BASE_APPLICATION_APP_ID,
    "9856ae4f-d1a7-46ef-89bb-6ef056398228",
    "23de40a6-dfe8-4f80-80db-d70f83ce8caf",
];

impl Session {
    /// Before the rows of `company` go with its Company row: marks the tables of [`CORPUS_OTHER_COMPANY`] that hold a write
    /// (`MemStore::note_written`, which a rollback undoes and every copy of the store carries). A table written in the
    /// transaction that deletes the company keeps its rows on BC when the company is inserted again (assumption
    /// `other-company-empty-tables`).
    pub(super) fn note_writes_before_delete(&mut self, company: &str) {
        if company != CORPUS_OTHER_COMPANY {
            return;
        }
        for object in self.store.objects_written_in(company) {
            self.store.note_written(object);
        }
    }

    /// Whether the per-company table `t` of a dependency app holds no row in `company` of the corpus CI database, which a
    /// run without test data models. An answer the sweep alone gives marks its assumption.
    pub(super) fn empty_in_corpus_other_company(&self, company: &str, t: &TableDef) -> bool {
        let program = &self.engine.program;
        let obj = &program.objects[t.object as usize];
        let (Some(app), Some(id)) = (program.apps.get(obj.app as usize), obj.id) else {
            return false;
        };
        if company != CORPUS_OTHER_COMPANY {
            return false;
        }
        let of = |known: &str| app.id.eq_ignore_ascii_case(known);
        if PINNED_EMPTY.iter().any(|(known, table)| *table == id && of(known)) {
            return true;
        }
        let facts = &self.engine.object_facts[t.object as usize];
        let of_the_sweep = self.engine.w1_database
            && MEASURED_APPS.into_iter().any(of)
            && matches!(facts.table_type, None | Some(TableType::Normal))
            && !(facts.moved || facts.removed);
        // The sweep speaks for a company that has its row and is not a copy: a record switched before the company's
        // delete is answered no read on BC, and a copy of the session company holds that company's rows
        // (assumption `other-company-empty-tables`).
        if !of_the_sweep || self.full_copies.contains(company) || !matches!(self.find_company(company), Ok(Some(_))) {
            return false;
        }
        let target = self.engine.target.as_ref();
        let Some(found) = al_version::other_company_tables(target) else {
            return false;
        };
        let sweep = &found.value;
        // Deleted and inserted again, the company is a new one: each swept table is empty there, also those that held rows
        // (corpus-pr3187:"LT OC Remade Company Tests"/RemadeCompany_IsEmptyAndTakesASession), and also for a record switched
        // before the delete. A table written before the delete can keep its rows on BC
        // ([`Session::note_writes_before_delete`]), so the sweep does not answer it.
        let empty = match self.store.company_was_dropped(company) {
            true => sweep.looked_at(id) && !self.store.was_written(t.object),
            false => sweep.found_empty(id),
        };
        if empty {
            assume(Assumption::OtherCompanyEmptyTables);
            // A version without a sweep of its own: the answer is also flagged as inherited.
            inherited_in(target, found);
        }
        empty
    }
}

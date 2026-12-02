//! Issue 9931: a session company the variant renamed (ADR-058 `company.name`) is the first company of the
//! `--companies` list when the run has no test data; with test data the session works in the restored company and the
//! list is the backup's. Stability tooling the corpus cannot reach: the corpus has no way to rename the session company.

use al_host::testdata::{TableError, TableProvider, TableRequest, TableRows, TestData};
use std::sync::Arc;

struct Backup;

impl TableProvider for Backup {
    fn company(&self) -> &str {
        "CRONUS"
    }
    fn companies(&self) -> Vec<String> {
        vec!["CRONUS".into(), "Other".into()]
    }
    fn source(&self) -> String {
        "backup".into()
    }
    fn read(&self, _: &TableRequest) -> Result<Arc<TableRows>, TableError> {
        Err(TableError::Absent)
    }
}

fn session(data: bool, host: al_host::Host) -> al_vm::Session {
    let lowered = al_testkit::compile("codeunit 50100 C { }");
    let mut engine = al_vm::Engine::new(lowered.program.clone(), al_testkit::blocked(&lowered));
    if data {
        Arc::get_mut(&mut engine).expect("engine is not shared").test_data = Some(TestData::new(Arc::new(Backup)));
    }
    al_vm::Session::with_host(engine, host)
}

fn list(names: &str) -> al_host::Companies {
    al_host::Companies::parse(names).unwrap()
}

#[test]
fn without_test_data_the_list_starts_with_the_renamed_session_company() {
    let host = al_host::Host::default()
        .in_company("S")
        .with_companies(list("CRONUS,Other"));
    assert_eq!(session(false, host).companies(), ["S", "Other"]);
}

#[test]
fn without_test_data_a_rename_to_another_listed_company_leaves_the_list_as_given() {
    let host = al_host::Host::default()
        .in_company("Other")
        .with_companies(list("CRONUS,Other"));
    assert_eq!(session(false, host).companies(), ["CRONUS", "Other"]);
}

#[test]
fn with_test_data_the_session_stays_in_the_restored_company_and_the_list_is_unchanged() {
    let host = al_host::Host::default()
        .in_company("S")
        .with_companies(list("CRONUS,Other"));
    let s = session(true, host);
    assert_eq!(s.companies(), ["CRONUS", "Other"]);
}

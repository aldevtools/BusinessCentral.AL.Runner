//! The `Key` virtual table and the keys of a table without a SystemId key: corpus pull request 2781, assumption
//! `key-table-declared-key-properties`. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const PROBE: &str = include_str!("../fixtures/key-virtual-table/Probe.al");

/// Every test of `codeunit` passes, and each carries the entry when `marked`, none of them when not.
fn check(codeunit: &str, tests: usize, marked: bool) {
    use al_sema::workspace::{AppKind, AppSource};
    let src = format!("{PROBE}\n{}", include_str!("../fixtures/outside-sc/Assert.al"));
    let bytes = std::fs::read(al_testfiles::system_app()).unwrap();
    let system = al_deps::package::read_package(&bytes).expect("System.app reads").1;
    let app = |id: &str, name: &str, files: Vec<(String, String)>| AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: vec![],
        files,
    };
    let (_, l) = al_sema::lower::compile_apps_with(
        vec![
            app("main", "main", vec![("main.al".into(), src)]),
            app(al_sema::workspace::PLATFORM_APP_ID, "System", system),
        ],
        vec![AppKind::Workspace, AppKind::Dependency],
        &Default::default(),
        None,
        Default::default(),
    );
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = al_vm::Engine::new(l.program.clone(), blocked);
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == codeunit)
        .expect("the codeunit");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    assert_eq!(outcomes.len(), tests);
    for (name, r) in &outcomes {
        assert_eq!(*r, Outcome::Pass, "{name}");
        let has = hits
            .iter()
            .any(|(h, m)| h == name && m.contains(&Assumption::KeyTableDeclaredKeyProperties));
        assert_eq!(has, marked, "{name}");
    }
}

/// `CurrentKeyIndex` and `KeyIndex` of a `TableType = Temporary` table do not count a SystemId key.
#[test]
fn key_index_reads_of_a_table_without_a_system_id_key() {
    check("KVT SystemId", 2, true);
}

/// SQLIndex and MaintainSQLIndex read by their number (FieldRef, a filter, TransferFields) are flagged.
#[test]
fn reads_by_field_number_are_flagged() {
    check("KVT Reads", 3, true);
}

/// The missing SystemId row, the declared spelling of names and a CRM table are flagged.
#[test]
fn key_rows_of_the_cells() {
    check("KVT Rows", 4, true);
}

/// `Key` and `SumIndexFields` of the table types only an on-premise app may use list fields like a Normal table (corpus PR 2781).
#[test]
fn lists_of_the_on_premise_table_types() {
    check("KVT OnPrem Types", 3, true);
}

/// A read whose answer does not depend on the missing key stays a clean pass.
#[test]
fn a_declared_key_of_a_temporary_type_is_not_flagged() {
    check("KVT Unmarked", 9, false);
}

/// Only a read of the value itself is flagged: a primary key that is not clustered because another key is, by each carrier of
/// the value (a temporary copy, also under another key and by a filter), and a list with a name spelled in another case, or one
/// that holds a comma or a quote. A count or another column of such a row, a list in the declared spelling and a value AL wrote
/// are not (`KVT Unmarked`).
#[test]
fn a_value_that_rests_on_the_entry_is_flagged_where_it_is_read() {
    check("KVT Clustered", 11, true);
}

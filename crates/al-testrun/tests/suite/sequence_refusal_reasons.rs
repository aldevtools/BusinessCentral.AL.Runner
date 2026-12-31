//! The refusal of a number sequence an earlier test changed under a runner codeunit with TestIsolation = Function names the
//! first shape no cell has (al-vm `storage_checkpoint/runner_rollback.rs` `NotKept`, al-runner issue 10628). The text is
//! al-runner's own diagnostic (ADR-009): no corpus case reads it. One test per shape AL code reaches, on BC 29.0: in each
//! codeunit the sequence was there before the codeunit (the install codeunit of a dependency made it), test A takes the
//! shape and a Range (a test of Nexts alone is kept by `next_kept` whatever else it does), and test B, which takes a Next,
//! is refused with the text. The shapes only a log reaches are in al-vm `storage_checkpoint/runner_rollback/reasons_tests.rs`.
//! Two reasons have no cell here: a session start fails the test under TestIsolation = Function before it can draw
//! ("Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled"), and the
//! run of a test runner codeunit is one only under a test codeunit host (ADR-066); without one it is a plain run.

use super::chain_numbers::manifest;
use super::runner_isolation::ROWS;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use std::sync::OnceLock;

/// The objects the cells call.
const OBJECTS: &str = r#"
table 50750 "RR Blob" { fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { Clustered = true; } } }
codeunit 50751 "RR Pub"
{
    [InternalEvent(false, true)]
    procedure OnPing() begin end;
}
codeunit 50752 "RR Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RR Pub", 'OnPing', '', false, false)]
    local procedure Ping() begin end;
}
report 50753 "RR Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(R; "Row") { } }
}
xmlport 50754 "RR Port"
{
    Direction = Export;
    schema { textelement(Root) { textelement(Child) { trigger OnBeforePassVariable() begin Child := 'x'; end; } } }
}
page 50755 "RR Card"
{
    PageType = Card;
    SourceTable = "Row";
    layout { area(Content) { field(K; Rec.K) { } } }
}
codeunit 50756 "RR Empty" { trigger OnRun() begin end; }
codeunit 50757 "RR No OnRun" { procedure Nothing() begin end; }
report 50758 "RR Runs"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(R; "Row") { } }
    trigger OnPostReport() begin Codeunit.Run(Codeunit::"RR Empty"); end;
}
report 50762 "RR Report Fails"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(R; "Row") { } }
    trigger OnPostReport() begin Error('the report fails'); end;
}
report 50763 "RR With Page"
{
    ProcessingOnly = true;
    dataset { dataitem(R; "Row") { } }
}
report 50764 "RR Renders" { dataset { dataitem(R; "RR Blob") { column(K; K) { } } } }
report 50765 "RR Renders No Page" { UseRequestPage = false; dataset { dataitem(R; "RR Blob") { column(K; K) { } } } }
codeunit 50759 "RR Traps Inside" { trigger OnRun() begin asserterror Error('inside'); end; }
codeunit 50760 "RR Twice"
{
    trigger OnRun() var Rows: Codeunit "Rows"; begin Rows.Put('TWICE'); Rows.Put('TWICE'); end;
}
codeunit 50761 "RR Steps"
{
    [TryFunction]
    procedure TryRun() begin Codeunit.Run(Codeunit::"RR Empty"); end;

    [TryFunction]
    procedure TryTrap() begin asserterror Error('trapped'); end;

    [TryFunction]
    procedure TryTake(V: Integer) begin end;

    procedure Throw(): Integer begin Error('in the arguments'); end;

    [TryFunction]
    procedure TryBlockedCommit() begin BlockedCommit(); end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure BlockedCommit() begin Commit(); end;
}
"#;

/// Each cell: its number, the OnRun of the codeunit, the steps of test A before its Next, and the expected end of the text.
const CELLS: &[(u32, &str, &str, &str)] = &[
    (1, "", "Pub.OnPing();", "an isolated event's subscriber"),
    (
        2,
        "",
        "Report.RunModal(Report::\"RR Runs\", false);",
        "a Commit(), a Codeunit.Run, a trapped error or another report inside a report",
    ),
    (
        11,
        "",
        "asserterror Report.Run(Report::\"RR Report Fails\", false);",
        "a report that raised an error",
    ),
    // The codeunit's OnRun runs a report and only reads: the report is named, not the OnRun (review of PR 10910, MED 1).
    (24, "Report.Run(Report::\"RR Report\", false);", "", "a report run"),
    (
        3,
        "",
        "Holder.B.CreateOutStream(Out); Xmlport.Export(Xmlport::\"RR Port\", Out);",
        "an XMLport run",
    ),
    (4, "", "Card.OpenView(); Card.Close();", "a page or TestPage operation"),
    (
        6,
        "",
        "Codeunit.Run(Codeunit::\"RR No OnRun\");",
        "a Codeunit.Run of a codeunit without an OnRun",
    ),
    (
        8,
        "",
        "if Steps.TryRun() then;",
        "a Codeunit.Run inside a TryFunction whose result is used",
    ),
    (
        10,
        "",
        "Codeunit.Run(Codeunit::\"RR Traps Inside\");",
        "an asserterror inside a Codeunit.Run, an XMLport or a page",
    ),
    (
        12,
        "",
        "if Steps.TryTrap() then;",
        "an error trapped inside a TryFunction whose result is used",
    ),
    (
        13,
        "",
        "if Steps.TryTake(Steps.Throw()) then;",
        "an error in the arguments of a TryFunction call",
    ),
    (
        14,
        "",
        "if Codeunit.Run(Codeunit::\"RR Twice\") then;",
        "a guarded Codeunit.Run that failed at its commit",
    ),
    (
        15,
        "",
        "asserterror NumberSequence.Next('RR MISSING');",
        "a Next or Range that took no number",
    ),
    (16, "", "NumberSequence.Restart('RR 16');", "a NumberSequence.Restart"),
    (19, "Rows.Put('ONRUN');", "", "an OnRun that did more than read"),
    // Pull request 10827, review round 2.
    (21, "", "", "a draw from a sequence with a negative increment"),
    (
        22,
        "",
        "if Steps.TryBlockedCommit() then;",
        "a Commit() that raised an error",
    ),
];

/// The sequences of the cells, of every company, made before the tests by an install codeunit.
const SEQUENCES: &[u32] = &[
    1, 2, 3, 4, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 22, 23, 24, 25, 26,
];

fn cell(n: u32, on_run: &str, a: &str) -> String {
    format!(
        r#"
codeunit {id} "RR Cell {n}"
{{
    Subtype = Test;
    var
        Rows: Codeunit "Rows";
        Pub: Codeunit "RR Pub";
        Steps: Codeunit "RR Steps";
    trigger OnRun() begin {on_run} end;
    [Test] procedure A_Draws()
    var
        Holder: Record "RR Blob";
        Out: OutStream;
        Card: TestPage "RR Card";
    begin
        {a}
        if NumberSequence.Range('RR {n}', 2) = 0 then;
    end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR {n}'); end;
}}
"#,
        id = 50800 + n
    )
}

/// The cells whose test A is not the plain one: a TransactionModel (9), a failed test (17), an earlier test (18), a report that
/// a handler answers, with its request page (20) and without it (25, 26), an earlier test under AutoRollback that only writes a row (23, pull request 10827, review round 2).
const OWN_CELLS: &str = r#"
codeunit 50820 "RR Cell 20"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('Answer')]
    procedure A_Draws() begin Report.Run(Report::"RR With Page"); if NumberSequence.Range('RR 20', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 20'); end;
    [ReportHandler]
    procedure Answer(var R: Report "RR With Page") begin end;
}
codeunit 50825 "RR Cell 25"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('Answer')]
    procedure A_Draws() begin Report.Run(Report::"RR Renders", false); if NumberSequence.Range('RR 25', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 25'); end;
    [ReportHandler]
    procedure Answer(var R: Report "RR Renders") begin end;
}
codeunit 50826 "RR Cell 26"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('Answer')]
    procedure A_Draws() begin Report.Run(Report::"RR Renders No Page"); if NumberSequence.Range('RR 26', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 26'); end;
    [ReportHandler]
    procedure Answer(var R: Report "RR Renders No Page") begin end;
}
codeunit 50809 "RR Cell 9"
{
    Subtype = Test;
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Draws() begin if NumberSequence.Range('RR 9', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 9'); end;
}
codeunit 50817 "RR Cell 17"
{
    Subtype = Test;
    [Test] procedure A_Draws() begin if NumberSequence.Range('RR 17', 2) = 0 then; Codeunit.Run(Codeunit::"RR Empty"); Error('the test fails'); end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 17'); end;
}
codeunit 50818 "RR Cell 18"
{
    Subtype = Test;
    [Test] procedure A0_Opens() var Card: TestPage "RR Card"; begin Card.OpenView(); Card.Close(); end;
    [Test] procedure A_Draws() begin if NumberSequence.Range('RR 18', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 18'); end;
}
codeunit 50823 "RR Cell 23"
{
    Subtype = Test;
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A0_Writes() var Holder: Record "RR Blob"; begin Holder.K := 23; Holder.Insert(); end;
    [Test] procedure A_Draws() begin if NumberSequence.Range('RR 23', 2) = 0 then; end;
    [Test] procedure B_Reads() begin NumberSequence.Next('RR 23'); end;
}
"#;

fn app(id: &str, deps: &[&str], src: String) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    }
}

/// Every cell, run once on BC 29.0 under a runner with TestIsolation = Function. The install codeunit of a dependency makes
/// the sequences before the tests.
fn outcomes() -> &'static Vec<(u32, String, Outcome)> {
    static RUN: OnceLock<Vec<(u32, String, Outcome)>> = OnceLock::new();
    RUN.get_or_init(|| {
        let inserts: String = SEQUENCES
            .iter()
            .map(|n| format!("NumberSequence.Insert('RR {n}'); "))
            .collect::<String>()
            // Cell 21 draws from a sequence with a negative increment.
            + "NumberSequence.Insert('RR 21', 0, -1); ";
        let install = format!(
            "codeunit 50749 \"RR Install\" {{ Subtype = Install; trigger OnInstallAppPerCompany() begin {inserts}end; }}"
        );
        let cells: String = CELLS.iter().map(|(n, on_run, a, _)| cell(*n, on_run, a)).collect();
        // The newest version the cells of the rule ran on.
        let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.0").expect("a version"));
        let rt = CorpusRuntime::try_run_suites_with(
            vec![
                app("main", &["base"], format!("{ROWS}\n{OBJECTS}\n{OWN_CELLS}\n{cells}")),
                app("base", &[], install),
            ],
            vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
            &[manifest("Me"), manifest("Microsoft")],
            &Default::default(),
            Some(&target),
            Default::default(),
            &[SuiteRun::everything()],
            &RunOptions {
                isolation: Some(TestIsolation::Function),
                ..Default::default()
            },
        )
        .expect("the run starts");
        rt.results().iter().map(|r| (r.codeunit, r.test.clone(), r.outcome.clone())).collect()
    })
}

/// Test B of cell `n` is refused, and the text names `why` as the first shape no cell has, after test A (`a`).
fn names(n: u32, a: &str, why: &str) {
    let o = outcomes();
    let codeunit = 50800 + n;
    let b = o
        .iter()
        .find(|r| r.0 == codeunit && r.1 == "B_Reads")
        .unwrap_or_else(|| panic!("no B_Reads of cell {n} in {o:?}"));
    let expected = format!(
        "an earlier test of this codeunit, {a}, changed number sequence 'RR {n}' that existed before it: what the \
         rollback of TestIsolation = Function leaves of it is not measured; no cell has {why}"
    );
    assert!(
        matches!(&b.2, Outcome::NotRun(m) if m.contains(&expected)),
        "cell {n}: {:?}\nexpected: {expected}",
        b.2
    );
}

fn cell_names(n: u32) {
    let (_, _, _, why) = CELLS.iter().find(|c| c.0 == n).unwrap_or_else(|| panic!("no cell {n}"));
    names(n, "A_Draws", why);
}

#[test]
fn an_isolated_event() {
    cell_names(1);
}

#[test]
fn a_run_inside_a_report_by_run_modal() {
    cell_names(2);
}

#[test]
fn an_xmlport() {
    cell_names(3);
}

#[test]
fn a_testpage() {
    cell_names(4);
}

#[test]
fn a_run_without_on_run() {
    cell_names(6);
}

#[test]
fn a_run_inside_a_used_try_function() {
    cell_names(8);
}

#[test]
fn another_transaction_model() {
    names(9, "A_Draws", "a step under a TransactionModel other than AutoCommit");
}

#[test]
fn a_trap_inside_a_run() {
    cell_names(10);
}

#[test]
fn a_report_that_failed() {
    cell_names(11);
}

#[test]
fn a_trap_inside_a_used_try_function() {
    cell_names(12);
}

#[test]
fn an_error_in_the_arguments_of_a_try_function() {
    cell_names(13);
}

#[test]
fn a_guarded_run_that_fails_at_its_commit() {
    cell_names(14);
}

#[test]
fn a_draw_that_failed() {
    cell_names(15);
}

#[test]
fn a_restart() {
    cell_names(16);
}

#[test]
fn a_test_that_failed_beside_a_run_without_a_row() {
    names(
        17,
        "A_Draws",
        "a failed test with a Codeunit.Run, but one run that ended well and only wrote rows, without a Commit() in the test",
    );
}

#[test]
fn an_earlier_test_and_its_shape() {
    names(
        18,
        "A_Draws",
        "a page or TestPage operation, in an earlier test, A0_Opens",
    );
}

#[test]
fn an_on_run_that_writes() {
    cell_names(19);
}

#[test]
fn a_report_in_on_run() {
    cell_names(24);
}

#[test]
fn a_report_that_a_handler_answers() {
    names(
        20,
        "A_Draws",
        "a report run that shows a request page or that a handler answers",
    );
}

/// A `[ReportHandler]` also takes a run that shows no request page (review of PR 11075, round 1).
#[test]
fn a_report_without_a_page_that_a_handler_answers() {
    for n in [25, 26] {
        names(
            n,
            "A_Draws",
            "a report run that shows a request page or that a handler answers",
        );
    }
}

#[test]
fn a_draw_from_a_descending_sequence() {
    cell_names(21);
}

#[test]
fn a_commit_that_raised_in_a_used_try_function() {
    cell_names(22);
}

#[test]
fn an_earlier_test_under_auto_rollback_that_only_writes_a_row() {
    names(
        23,
        "A_Draws",
        "a draw without a Commit() before it, after a test under TransactionModel::AutoRollback that wrote a row",
    );
}

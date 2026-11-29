//! The tests of the Blob a record never loaded (crates/al-vm/tests/store/blob_insert_unloaded.rs, issue 9286) that run a
//! test codeunit the way `al-runner test` does (al-testrun): the assumption mark of each test, and the Commit under
//! each test isolation.

const TWO_TESTS: &str = r#"
table 50133 "Bi Flag Row"
{
    fields { field(1; K; Code[20]) { } field(2; Body; Blob) { } }
    keys { key(PK; K) { } }
}
codeunit 50134 "Bi Flag Tests"
{
    Subtype = Test;

    [Test]
    procedure InsertCopy()
    var L: Record "Bi Flag Row"; C: Record "Bi Flag Row"; OutS: OutStream;
    begin
        L.K := 'A';
        L.Body.CreateOutStream(OutS);
        OutS.WriteText('hello');
        L.Insert();
        L.Get('A');
        C := L;
        C.K := 'B';
        C.Insert();
    end;

    [Test]
    procedure ReadTheRow()
    var R: Record "Bi Flag Row";
    begin
        R.Get('B');
        if R.Body.HasValue() then Error('the row holds a Blob');
    end;

    [Test]
    procedure ReadAnotherRow()
    var R: Record "Bi Flag Row";
    begin
        R.Get('A');
        R.CalcFields(Body);
        if not R.Body.HasValue() then Error('the source row lost its Blob');
    end;
}
"#;

#[test]
fn a_read_of_a_row_the_assumption_stored_without_a_blob_is_flagged_in_a_later_test() {
    use al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored as A;
    let outcomes = al_testkit::outcomes_and_marks_in(TWO_TESTS, "Bi Flag Tests");
    let marks = |name: &str| {
        let (_, outcome, marks) = outcomes.iter().find(|(n, _, _)| n == name).expect("the test ran");
        assert!(matches!(outcome, al_testrun::Outcome::Pass), "{name}: {outcome:?}");
        marks.contains(&A)
    };
    assert!(marks("InsertCopy"));
    assert!(marks("ReadTheRow"));
    assert!(!marks("ReadAnotherRow"));
}

const COMMIT_TEST: &str = r#"
table 50135 "Bi Commit Row"
{
    fields { field(1; K; Code[20]) { } field(2; Body; Blob) { } }
    keys { key(PK; K) { } }
}
codeunit 50136 "Bi Commit Tests"
{
    Subtype = Test;

    [Test]
    procedure InsertCommitCalcFields()
    var L: Record "Bi Commit Row"; C: Record "Bi Commit Row"; OutS: OutStream;
    begin
        L.K := 'A';
        L.Body.CreateOutStream(OutS);
        OutS.WriteText('hello');
        L.Insert();
        L.Get('A');
        C := L;
        C.K := 'B';
        C.Insert();
        Commit();
        C.CalcFields(Body);
        Error('HasValue=%1', C.Body.HasValue());
    end;
}
"#;

/// The outcome of the one test of `COMMIT_TEST` under `isolation`.
fn commit_test_under(isolation: al_testrun::isolation::TestIsolation) -> String {
    let l = al_testkit::compile(COMMIT_TEST);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "Bi Commit Tests")
        .expect("the test codeunit");
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        isolation,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        None,
        al_testrun::host::RunClock::begin(),
    );
    match &outcomes[0].1 {
        al_testrun::Outcome::Fail(m) => m.clone(),
        other => panic!("{other:?}"),
    }
}

#[test]
fn calcfields_after_a_commit_keeps_the_unloaded_view_under_codeunit_isolation() {
    // S3, measured under TestIsolation = Codeunit (test runner 130450).
    assert!(commit_test_under(al_testrun::isolation::TestIsolation::Codeunit).contains("HasValue=Yes"));
}

#[test]
fn calcfields_after_a_commit_under_function_isolation_reads_the_row() {
    // Not measured: CalcFields reads the row, which the Insert left without a Blob.
    assert!(commit_test_under(al_testrun::isolation::TestIsolation::Function).contains("HasValue=No"));
}

const MODIFY_BETWEEN: &str = r#"
table 50137 "Bi Modify Row"
{
    fields { field(1; K; Code[20]) { } field(2; Body; Blob) { } field(3; Note; Text[30]) { } }
    keys { key(PK; K) { } }
}
codeunit 50138 "Bi Modify Tests"
{
    Subtype = Test;

    [Test]
    procedure InsertCopy()
    var L: Record "Bi Modify Row"; C: Record "Bi Modify Row"; OutS: OutStream;
    begin
        L.K := 'A';
        L.Body.CreateOutStream(OutS);
        OutS.WriteText('hello');
        L.Insert();
        L.Get('A');
        C := L;
        C.K := 'B';
        C.Insert();
    end;

    [Test]
    procedure ModifyAnotherField()
    var R: Record "Bi Modify Row";
    begin
        R.Get('B');
        R.Note := 'changed';
        R.Modify();
    end;

    [Test]
    procedure ReadTheRow()
    var R: Record "Bi Modify Row";
    begin
        R.Get('B');
        R.CalcFields(Body);
        if R.Body.HasValue() then Error('the row holds a Blob');
    end;
}
"#;

/// Copilot review of PR 9591: a Modify that leaves the Blob of a row the assumption stored without a Blob as it is keeps
/// the row's mark, so a read in a later test is still flagged.
#[test]
fn a_modify_of_another_field_keeps_the_mark_of_a_row_stored_without_a_blob() {
    use al_builtins::assumptions::Assumption::BlobNeverLoadedNotStored as A;
    let outcomes = al_testkit::outcomes_and_marks_in(MODIFY_BETWEEN, "Bi Modify Tests");
    for name in ["InsertCopy", "ModifyAnotherField", "ReadTheRow"] {
        let (_, outcome, marks) = outcomes.iter().find(|(n, _, _)| n == name).expect("the test ran");
        assert!(matches!(outcome, al_testrun::Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.contains(&A), "{name}");
    }
}

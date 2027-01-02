//! Which reads of a platform table by a subscriber of a started session's OnCompanyOpen start the transaction (assumption
//! `company-open-pending-transaction`): only a method a cell of that table has is answered by the table, every other keeps the
//! answer of the read list, where a `FindSet` that found a row starts it. A cell has a `FindSet` of the computed table Integer
//! with a filter, none without one. A test whose session opens only because of a cell of that table is a flagged pass.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::assumptions::Assumption;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 2000000026 Integer { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { Clustered = true; } } }
table 50790 "PR Arm" { fields { field(1; Id; Integer) { } field(2; What; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50791 "PR Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Opened()
    var
        Arm: Record "PR Arm";
        Numbers: Record Integer;
        Id: Integer;
    begin
        if not Arm.Get(1) then
            exit;
        Commit();
        case Arm.What of
            'filtered':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.FindSet() then;
                end;
            'unfiltered':
                if Numbers.FindSet() then;
            'isempty':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.IsEmpty() then;
                end;
            'try':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.FindSet() then;
                    if TrySet() then;
                    exit;
                end;
            'tryread':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.FindSet() then;
                    if not TrySet() then
                        Error('the filtered FindSet started the transaction');
                    exit;
                end;
            'twoset':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.FindSet() then;
                    CurrentTransactionType(TransactionType::Browse);
                    CurrentTransactionType(TransactionType::Snapshot);
                    exit;
                end;
            'browse':
                begin
                    Numbers.SetRange(Number, 1, 3);
                    if Numbers.FindSet() then;
                    CurrentTransactionType(TransactionType::Browse);
                    exit;
                end;
            'nested':
                begin
                    Arm.What := 'filtered';
                    Arm.Modify();
                    Commit();
                    if not StartSession(Id, Codeunit::"PR Started") then
                        Error('the inner session did not start');
                    exit;
                end;
        end;
        CurrentTransactionType(TransactionType::Update);
    end;

    [TryFunction]
    local procedure TrySet()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;
}
codeunit 50792 "PR Started" { trigger OnRun() begin end; }
codeunit 50793 "PR Tests"
{
    Subtype = Test;
    [Test] procedure MeasuredFilteredFindSet()
    var
        Id: Integer;
    begin
        Arm('filtered');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the filtered FindSet started the transaction');
    end;
    [Test] procedure UnmeasuredFindSet()
    var
        Id: Integer;
    begin
        Arm('unfiltered');
        if StartSession(Id, Codeunit::"PR Started") then
            Error('the FindSet without a filter started no transaction');
    end;
    [Test] procedure FilteredIsEmpty()
    var
        Id: Integer;
    begin
        Arm('isempty');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the filtered IsEmpty started the transaction');
    end;
    [Test] procedure SetInATryFunction()
    var
        Id: Integer;
    begin
        Arm('try');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the error of a set in a TryFunction ended the open');
    end;
    [Test] procedure SetInATryFunctionWhoseResultIsRead()
    var
        Id: Integer;
    begin
        Arm('tryread');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the set in the TryFunction raised');
    end;
    [Test] procedure SecondSetAfterASetTheReadListIgnores()
    var
        Id: Integer;
    begin
        Arm('twoset');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the set to Snapshot raised');
    end;
    [Test] procedure SetTheReadListIgnores()
    var
        Id: Integer;
    begin
        Arm('browse');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the set to Browse raised');
    end;
    [Test] procedure OpenInsideAnOpen()
    var
        Id: Integer;
    begin
        Arm('nested');
        if not StartSession(Id, Codeunit::"PR Started") then
            Error('the outer session did not start');
    end;
    local procedure Arm(What: Text[30])
    var
        Row: Record "PR Arm";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.What := What;
        Row.Insert();
        Commit();
    end;
}
"#;

#[test]
fn a_method_no_cell_has_keeps_the_answer_of_the_read_list() {
    let opts = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        ..Default::default()
    };
    let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), OBJECTS.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    // Each pass rests on whether the read started the transaction, so each is flagged; the open that the read list decides the
    // same way leaves nothing a test sees. The caught set is flagged whether the subscriber reads the result or not.
    let flagged =
        |r: &al_testrun::runtime::TestResult| r.assumptions.contains(&Assumption::CompanyOpenPendingTransaction);
    let outcomes: Vec<_> = (rt.results().iter())
        .map(|r| (r.test.as_str(), &r.outcome, flagged(r)))
        .collect();
    assert_eq!(
        outcomes,
        [
            ("MeasuredFilteredFindSet", &Outcome::Pass, true),
            ("UnmeasuredFindSet", &Outcome::Pass, true),
            ("FilteredIsEmpty", &Outcome::Pass, false),
            ("SetInATryFunction", &Outcome::Pass, true),
            ("SetInATryFunctionWhoseResultIsRead", &Outcome::Pass, true),
            // By the read list the type stays UpdateNoLocks at the set to Browse, and the set to Snapshot raises.
            ("SecondSetAfterASetTheReadListIgnores", &Outcome::Pass, true),
            ("SetTheReadListIgnores", &Outcome::Pass, false),
            ("OpenInsideAnOpen", &Outcome::Pass, true),
        ]
    );
}

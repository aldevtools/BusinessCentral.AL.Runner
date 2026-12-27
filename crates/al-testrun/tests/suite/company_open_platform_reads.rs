//! Which reads of a platform table by a subscriber of a started session's OnCompanyOpen start the transaction (assumption
//! `company-open-pending-transaction`): only a method a cell of that table has is answered by the table, every other keeps the
//! answer of the read list, where a `FindSet` that found a row starts it. A cell has a `FindSet` of the computed table Integer
//! with a filter, none without one.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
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
        end;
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
    let outcomes: Vec<_> = rt.results().iter().map(|r| (r.test.as_str(), &r.outcome)).collect();
    assert_eq!(
        outcomes,
        [
            ("MeasuredFilteredFindSet", &Outcome::Pass),
            ("UnmeasuredFindSet", &Outcome::Pass)
        ]
    );
}

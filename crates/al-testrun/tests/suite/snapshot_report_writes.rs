//! Which writes a report of TransactionType = Snapshot refuses, and which of them rest on the assumption
//! `transaction-type-read-only-writes` (al-vm `transaction_type.rs`, al-runner issue 10987).

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 50790 "SR Row" { fields { field(1; Id; Integer) { } field(2; Note; Text[10]) { } } keys { key(PK; Id) { } } }
report 50791 "SR Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Snapshot;
    dataset
    {
        dataitem(Loop; "SR Row")
        {
            trigger OnAfterGetRecord()
            var
                Row: Record "SR Row";
            begin
                Row.Id := 1;
                case Form.Get() of
                    'insert':
                        begin
                            Row.Id := 30;
                            Row.Insert();
                        end;
                    'if-insert':
                        begin
                            Row.Id := 30;
                            if not Row.Insert() then
                                Error('not inserted');
                        end;
                    'modify':
                        begin
                            Row.Note := 'x';
                            Row.Modify();
                        end;
                    'delete':
                        Row.Delete();
                end;
            end;
        }
    }
    var
        Form: Codeunit "SR Form";
}
codeunit 50792 "SR Form"
{
    SingleInstance = true;
    var
        Value: Text;
    procedure Set(NewValue: Text) begin Value := NewValue; end;
    procedure Get(): Text begin exit(Value); end;
}
codeunit 50793 "SR Tests"
{
    Subtype = Test;

    local procedure Refused(NewForm: Text)
    var
        Row: Record "SR Row";
        Form: Codeunit "SR Form";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Form.Set(NewForm);
        asserterror Report.Run(Report::"SR Report");
        if GetLastErrorCode() <> 'DB:TransActionIsReadOnly' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
    end;

    [Test] procedure Insert() begin Refused('insert'); end;
    [Test] procedure IfInsert() begin Refused('if-insert'); end;
    [Test] procedure Modify() begin Refused('modify'); end;
    [Test] procedure Delete() begin Refused('delete'); end;
}
"#;

/// Clean: corpus:"W3 Tx Probe"/TransactionTypeSnapshot_ReportThatWrites, whose Insert is a condition. Assumed: the statements, corpus PR 2466
/// (IsolatedSubscriberMoreCommits.al Q1, Q5 and Q6).
#[test]
fn issue_10987_a_snapshot_report_refuses_its_writes_and_only_the_pinned_form_is_clean() {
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
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let assumed = Some("transaction-type-read-only-writes");
    let mut wrong = Vec::new();
    for (test, id) in [
        ("Insert", assumed),
        ("IfInsert", None),
        ("Modify", assumed),
        ("Delete", assumed),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == test).expect(test);
        let ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        if !matches!(r.outcome, Outcome::Pass) || ids != id.into_iter().collect::<Vec<_>>() {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

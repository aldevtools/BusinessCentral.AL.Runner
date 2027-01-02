//! The commits that are no `Commit()` statement in an isolated subscriber that fails (al-runner issue 10987, al-vm
//! `isolated_commit.rs`): a used `Codeunit.Run` and a used `Xmlport.Import`. The cells R1 to R11, K1, K3, XI1 to XI4 and XK1 of
//! corpus PR 2455, IsolatedSubscriberRunCommits.al, codeunit "TxB Run Commit Tests", alike on every supported major. The answer is
//! the last error, then the rows beside the caller's three.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::value::Value;

const RUNS: &str = r#"
table 50330 "RC Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Source; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { } }
}

table 50331 "RC Payload"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 50332 "RC Publisher"
{
    procedure Raise(Scenario: Code[10])
    begin
        OnRunCell(Scenario);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnRunCell(Scenario: Code[10])
    begin
    end;
}

codeunit 50333 "RC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RC Publisher", 'OnRunCell', '', false, false)]
    local procedure OnRunCell(Scenario: Code[10])
    begin
        if Scenario in ['R3', 'R4', 'R6', 'K3', 'XI2'] then begin
            Put(10, 'subscriber');
            Commit();
        end;
        case Scenario of
            'R1', 'R3', 'K1', 'K3':
                if Codeunit.Run(Codeunit::"RC X30") then;
            'R2', 'R4':
                if Codeunit.Run(Codeunit::"RC Nothing") then;
            'R5', 'R6':
                if Codeunit.Run(Codeunit::"RC X30 Fail") then;
            'R7':
                begin
                    if Codeunit.Run(Codeunit::"RC X30") then;
                    if Codeunit.Run(Codeunit::"RC X31") then;
                end;
            'R8':
                if Codeunit.Run(Codeunit::"RC Commits") then;
            'R9':
                OneDown();
            'R10':
                Codeunit.Run(Codeunit::"RC X30");
            'R11':
                begin
                    Put(10, 'subscriber');
                    Codeunit.Run(Codeunit::"RC X30");
                end;
            'XI1', 'XI2', 'XI3', 'XI4', 'XK1':
                Import(Scenario);
        end;
        if Scenario in ['R2', 'R3', 'R4', 'R5', 'R6', 'K3', 'XI1', 'XI2', 'XI4', 'XK1'] then
            Put(20, 'subscriber');
        if not (Scenario in ['K1', 'K3', 'XK1']) then
            Error('fails');
    end;

    local procedure OneDown()
    begin
        TwoDown();
    end;

    local procedure TwoDown()
    begin
        if Codeunit.Run(Codeunit::"RC X30") then;
    end;

    // XI3 as a statement; XI4 fails at its second row.
    local procedure Import(Scenario: Code[10])
    var
        Payload: Record "RC Payload" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Payload.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<?xml version="1.0" encoding="UTF-8"?><Rows><Row><EntryNo>30</EntryNo><Source>import</Source></Row>');
        if Scenario = 'XI4' then
            OutStr.WriteText('<Row><EntryNo>NotAnInteger</EntryNo><Source>import</Source></Row>');
        OutStr.WriteText('</Rows>');
        Payload.Data.CreateInStream(InStr);
        if Scenario = 'XI3' then
            Xmlport.Import(Xmlport::"RC Import", InStr)
        else
            if Xmlport.Import(Xmlport::"RC Import", InStr) then;
    end;

    procedure Put(EntryNo: Integer; Source: Text[30])
    var
        Row: Record "RC Row";
    begin
        Row."Entry No." := EntryNo;
        Row.Source := Source;
        Row.Insert();
    end;
}

codeunit 50334 "RC X30"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "RC Subscriber";
    begin
        Subscriber.Put(30, 'run');
    end;
}

codeunit 50335 "RC X31"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "RC Subscriber";
    begin
        Subscriber.Put(31, 'run');
    end;
}

codeunit 50336 "RC X30 Fail"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "RC Subscriber";
    begin
        Subscriber.Put(30, 'run');
        Error('run fails');
    end;
}

codeunit 50337 "RC Commits"
{
    trigger OnRun()
    var
        Subscriber: Codeunit "RC Subscriber";
    begin
        Subscriber.Put(30, 'run');
        Commit();
        Subscriber.Put(31, 'run');
    end;
}

codeunit 50338 "RC Nothing"
{
    trigger OnRun()
    begin
    end;
}

xmlport 50339 "RC Import"
{
    Direction = Import;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Rows)
        {
            tableelement(Row; "RC Row")
            {
                fieldelement(EntryNo; Row."Entry No.") { }
                fieldelement(Source; Row.Source) { }
            }
        }
    }
}
codeunit 50340 C
{
    procedure Rows(Scenario: Code[10]): Text
    var
        Row: Record "RC Row";
        Publisher: Codeunit "RC Publisher";
        Subscriber: Codeunit "RC Subscriber";
        Listed: Text;
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do
            Subscriber.Put(i, 'caller');
        Commit();
        ClearLastError();
        Publisher.Raise(Scenario);
        Listed := GetLastErrorText() + ':';
        if Row.FindSet() then
            repeat
                if Row."Entry No." > 3 then
                    Listed += ' ' + Format(Row."Entry No.") + '=' + Row.Source;
            until Row.Next() = 0;
        exit(Listed);
    end;
}
"#;

#[test]
fn issue_10987_a_used_run_or_import_commits_for_the_isolated_subscriber() {
    let mut wrong = Vec::new();
    for (cell, want) in [
        ("R1", "fails: 30=run"),
        ("R2", "fails:"),
        ("R3", "fails: 10=subscriber 30=run"),
        ("R4", "fails: 10=subscriber"),
        ("R5", "fails:"),
        ("R6", "fails: 10=subscriber"),
        ("R7", "fails: 30=run 31=run"),
        ("R8", "fails: 30=run 31=run"),
        ("R9", "fails: 30=run"),
        ("R10", "fails:"),
        ("R11", "fails:"),
        ("K1", ": 30=run"),
        ("K3", ": 10=subscriber 20=subscriber 30=run"),
        ("XI1", "fails: 30=import"),
        ("XI2", "fails: 10=subscriber 30=import"),
        ("XI3", "fails:"),
        ("XI4", "fails:"),
        ("XK1", ": 20=subscriber 30=import"),
    ] {
        take_hits();
        let got =
            al_testkit::text(al_testkit::run_with(RUNS, "C", "Rows", vec![Value::Code(cell.into())]).map(|(v, _)| v));
        let flagged = take_hits().contains(&Assumption::IsolatedSubscriberCommitKept);
        // Flagged where something committed and the subscriber failed.
        let served = want.starts_with("fails: ") || cell == "R2";
        if got != want || flagged != served {
            wrong.push(format!("{cell}: {got} (flagged: {flagged})"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

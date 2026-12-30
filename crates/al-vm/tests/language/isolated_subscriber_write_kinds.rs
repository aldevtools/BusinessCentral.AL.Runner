//! The kinds of write around the Commit of an isolated subscriber that fails (al-runner issue 10987, al-vm `isolated_commit.rs`): the
//! cells of corpus PR 2450, IsolatedSubscriberWriteKinds.al, codeunit "TxB Write Kind Tests", the same on BC 27.5, 28.5 and 29.0.
//! `-A` cells: the write, Commit, insert row 20, Error: the write stays. `-B` cells: insert row 10, Commit, the write, Error: the
//! write is undone. K0 is the control without an error.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::value::Value;

const KINDS: &str = r#"
table 50320 "K Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Source; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { } }
}

codeunit 50321 "K Publisher"
{
    procedure Raise(Scenario: Code[10])
    begin
        OnKind(Scenario);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnKind(Scenario: Code[10])
    begin
    end;
}

codeunit 50322 "K Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"K Publisher", 'OnKind', '', false, false)]
    local procedure OnKind(Scenario: Code[10])
    begin
        if Scenario.EndsWith('-B') then begin
            Put(10, 'subscriber');
            Commit();
        end;
        Write(CopyStr(Scenario, 1, 2));
        if not Scenario.EndsWith('-B') then
            Commit();
        if Scenario.EndsWith('-A') then
            Put(20, 'subscriber');
        if Scenario <> 'K0' then
            Error('fails');
    end;

    local procedure Write(Kind: Text)
    var
        Row: Record "K Row";
        Ref: RecordRef;
    begin
        case Kind of
            'MA', 'K0':
                Row.ModifyAll(Source, 'modified');
            'DA':
                begin
                    Row.SetRange("Entry No.", 1, 2);
                    Row.DeleteAll();
                end;
            'RN':
                begin
                    Row.Get(2);
                    Row.Rename(22);
                end;
            'RI':
                begin
                    Ref.Open(Database::"K Row");
                    Ref.Field(1).Value := 30;
                    Ref.Field(2).Value := 'recref';
                    Ref.Insert();
                end;
            'RM':
                begin
                    Ref.Open(Database::"K Row");
                    Ref.Field(1).SetRange(2);
                    Ref.FindFirst();
                    Ref.Field(2).Value := 'recref';
                    Ref.Modify();
                end;
        end;
    end;

    procedure Put(EntryNo: Integer; Source: Text[30])
    var
        Row: Record "K Row";
    begin
        Row."Entry No." := EntryNo;
        Row.Source := Source;
        Row.Insert();
    end;
}
codeunit 50323 C
{
    procedure Rows(Scenario: Code[10]): Text
    var
        Row: Record "K Row";
        Publisher: Codeunit "K Publisher";
        Subscriber: Codeunit "K Subscriber";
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
                Listed += ' ' + Format(Row."Entry No.") + '=' + Row.Source;
            until Row.Next() = 0;
        exit(Listed);
    end;
}
"#;

#[test]
fn issue_10987_every_kind_of_write_before_the_commit_stays_and_after_it_is_undone() {
    const UNDONE: &str = "fails: 1=caller 2=caller 3=caller 10=subscriber";
    let mut wrong = Vec::new();
    for (cell, want) in [
        ("MA-A", "fails: 1=modified 2=modified 3=modified"),
        ("MA-B", UNDONE),
        ("DA-A", "fails: 3=caller"),
        ("DA-B", UNDONE),
        ("RN-A", "fails: 1=caller 3=caller 22=caller"),
        ("RN-B", UNDONE),
        ("RI-A", "fails: 1=caller 2=caller 3=caller 30=recref"),
        ("RI-B", UNDONE),
        ("RM-A", "fails: 1=caller 2=recref 3=caller"),
        ("RM-B", UNDONE),
        ("K0", ": 1=modified 2=modified 3=modified"),
    ] {
        take_hits();
        let got =
            al_testkit::text(al_testkit::run_with(KINDS, "C", "Rows", vec![Value::Code(cell.into())]).map(|(v, _)| v));
        let flagged = take_hits().contains(&Assumption::IsolatedSubscriberCommitKept);
        if got != want || flagged != (cell != "K0") {
            wrong.push(format!("{cell}: {got} (flagged: {flagged})"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

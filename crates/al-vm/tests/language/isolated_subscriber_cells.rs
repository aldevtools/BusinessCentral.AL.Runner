//! The cells of corpus PR 2405 (merged, not yet pinned), IsolatedCommitBoundaries.al, codeunit corpus-pr2405:"TxB Event Tests", that
//! settle the review of al-runner PR 10992 (issue 10987, al-vm `isolated_commit.rs`), one test per cell, each with the
//! readings of BC 27.5, 28.5 and 29.0 (the same on all three): an isolated subscriber's error undoes its writes since
//! the last Commit, and every Commit is durable, whatever the Commit's call depth (H1), the writes before it (H2), the
//! other subscribers (H3), a nested isolated event (H4), rows the caller committed (H5) or the error and publisher
//! route (H6). Each test is named for its cell (`h1b_...` for IsolatedEvent_Commit_InHelperThenError_CommittedRowStays). Each restore that
//! keeps a commit is flagged `isolated-subscriber-commit-kept` until a corpus bump pins the cells.

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::text;

/// The objects of the probe, renamed, and codeunit `C` with one routine per cell: it sets the cell up as the probe's test
/// does, raises, and returns what the probe observes.
const CELLS: &str = r#"
table 50310 "B Row" { fields { field(1; "Entry No."; Integer) { } field(2; Source; Text[30]) { } } keys { key(PK; "Entry No.") { } } }
table 50311 "B Trig Row"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Source; Text[30]) { } }
    keys { key(PK; "Entry No.") { } }
    trigger OnInsert()
    var Side: Record "B Side Row";
    begin
        Side."Entry No." := "Entry No."; Side.Source := 'trigger'; Side.Insert();
        if Source = 'raise' then Error('trigger refuses the insert');
    end;
}
table 50312 "B Side Row" { fields { field(1; "Entry No."; Integer) { } field(2; Source; Text[30]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50313 "B Pub"
{
    var RunScenario: Code[20]; RunFailsAfter: Boolean;
    trigger OnRun()
    begin
        OnOne(RunScenario);
        if RunFailsAfter then Error('run fails after the event');
    end;
    procedure SetRun(Scenario: Code[20]; FailsAfter: Boolean) begin RunScenario := Scenario; RunFailsAfter := FailsAfter; end;
    procedure RaiseOne(Scenario: Code[20]) begin OnOne(Scenario); end;
    procedure RaiseTwo(Scenario: Code[20]) begin OnTwo(Scenario); end;
    procedure RaiseThree(Scenario: Code[20]) begin OnThree(Scenario); end;
    procedure RaiseInner(Scenario: Code[20]) begin OnInner(Scenario); end;
    [IntegrationEvent(false, false, true)] local procedure OnOne(Scenario: Code[20]) begin end;
    [IntegrationEvent(false, false, true)] local procedure OnTwo(Scenario: Code[20]) begin end;
    [IntegrationEvent(false, false, true)] local procedure OnThree(Scenario: Code[20]) begin end;
    [IntegrationEvent(false, false, true)] local procedure OnInner(Scenario: Code[20]) begin end;
}
codeunit 50314 "B Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Reset() begin Entries := ''; end;
    procedure Add(Entry: Text) begin if Entries <> '' then Entries += ';'; Entries += Entry; end;
    procedure Get(): Text begin exit(Entries); end;
    procedure Seen(Who: Text): Text var Row: Record "B Row";
    begin
        exit(StrSubstNo('%1(1=%2,10=%3,20=%4)', Who, Row.Get(1), Row.Get(10), Row.Get(20)));
    end;
}
codeunit 50315 "B Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnOne', '', false, false)] local procedure OnOne(Scenario: Code[20]) begin Work(Scenario); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnTwo', '', false, false)] local procedure OnTwo(Scenario: Code[20]) begin Work(Scenario); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnThree', '', false, false)] local procedure OnThree(Scenario: Code[20]) begin Work(Scenario); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnInner', '', false, false)] local procedure OnInner(Scenario: Code[20]) begin InnerWork(Scenario); end;
    local procedure Work(Scenario: Code[20])
    var Row: Record "B Row"; P: Codeunit "B Pub"; Log: Codeunit "B Log";
    begin
        Log.Add('base');
        case Scenario of
            'BASE', 'H3A', 'H3B', 'H3C': begin Ins(1); Commit(); Ins(20); Error('subscriber fails'); end;
            'H1B': begin Ins(1); CommitHere(); Ins(20); Error('subscriber fails'); end;
            'H2B': begin Row.Get(50); Row.Source := 'subscriber'; Row.Modify(); Commit(); Ins(20); Error('subscriber fails'); end;
            'H2C': begin Row.Get(50); Row.Delete(); Commit(); Ins(20); Error('subscriber fails'); end;
            'H2F': begin InsTrig(1, 'side'); Commit(); Ins(20); Error('subscriber fails'); end;
            'H2G': begin Ins(1); Commit(); InsTrig(20, 'side'); Error('subscriber fails'); end;
            'H4A', 'H4B', 'H4C', 'H4D':
                begin
                    Ins(1); Commit(); P.RaiseInner(Scenario); Log.Add('outer-after-inner'); Ins(20);
                    if Scenario <> 'H4D' then Error('subscriber fails');
                end;
            'H5B': begin Row.Get(101); Row.Source := 'subscriber'; Row.Modify(); Commit(); Ins(20); Error('subscriber fails'); end;
            'H5C': begin Ins(1); Commit(); Row.Get(101); Row.Source := 'subscriber'; Row.Modify(); Error('subscriber fails'); end;
            'H6B': begin Ins(1); Commit(); InsTrig(20, 'raise'); end;
        end;
    end;
    local procedure InnerWork(Scenario: Code[20])
    var Log: Codeunit "B Log";
    begin
        Log.Add('inner');
        case Scenario of
            'H4A': Ins(3);
            'H4B', 'H4D': begin Ins(3); Error('inner subscriber fails'); end;
            'H4C': begin Ins(3); Commit(); Ins(4); Error('inner subscriber fails'); end;
        end;
    end;
    local procedure Ins(EntryNo: Integer) var Row: Record "B Row"; begin Row."Entry No." := EntryNo; Row.Source := 'subscriber'; Row.Insert(); end;
    local procedure InsTrig(EntryNo: Integer; Source: Text[30]) var Row: Record "B Trig Row"; begin Row."Entry No." := EntryNo; Row.Source := Source; Row.Insert(true); end;
    local procedure CommitHere() begin Commit(); end;
}
codeunit 50316 "B Second Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnTwo', '', false, false)] local procedure OnTwo(Scenario: Code[20]) begin Work(Scenario); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnThree', '', false, false)] local procedure OnThree(Scenario: Code[20]) begin Work(Scenario); end;
    local procedure Work(Scenario: Code[20])
    var Row: Record "B Row"; Log: Codeunit "B Log";
    begin
        case Scenario of
            'H3A', 'H3C': begin Log.Add('writer'); Row."Entry No." := 10; Row.Source := 'writer'; Row.Insert(); end;
            'H3B': Log.Add(Log.Seen('reader'));
        end;
    end;
}
codeunit 50317 "B Third Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"B Pub", 'OnThree', '', false, false)]
    local procedure OnThree(Scenario: Code[20]) var Log: Codeunit "B Log"; begin Log.Add(Log.Seen('reader')); end;
}
codeunit 50100 C
{
    local procedure Init()
    var Row: Record "B Row"; Trig: Record "B Trig Row"; Side: Record "B Side Row"; Log: Codeunit "B Log";
    begin
        Row.DeleteAll(); Trig.DeleteAll(); Side.DeleteAll(); Commit(); Log.Reset(); ClearLastError();
    end;
    local procedure Seed(First: Integer; Second: Integer)
    var Row: Record "B Row";
    begin
        Init();
        Row."Entry No." := First; Row.Source := 'caller'; Row.Insert();
        if Second <> 0 then begin Row."Entry No." := Second; Row.Source := 'caller'; Row.Insert(); end;
        Commit();
    end;
    local procedure Has(EntryNo: Integer): Text var Row: Record "B Row"; begin exit(Format(Row.Get(EntryNo))); end;
    local procedure SourceOf(EntryNo: Integer): Text var Row: Record "B Row";
    begin
        if not Row.Get(EntryNo) then exit('<no row>');
        exit(Row.Source);
    end;
    local procedure HasTrig(EntryNo: Integer): Text var Row: Record "B Trig Row"; begin exit(Format(Row.Get(EntryNo))); end;
    local procedure HasSide(EntryNo: Integer): Text var Row: Record "B Side Row"; begin exit(Format(Row.Get(EntryNo))); end;
    local procedure Count(): Text var Row: Record "B Row"; begin exit(Format(Row.Count())); end;
    local procedure Rows(): Text begin exit(StrSubstNo('1=%1 20=%2 count=%3 error=%4', Has(1), Has(20), Count(), GetLastErrorText())); end;
    local procedure Trig(EntryNo: Integer): Text
    begin
        exit(StrSubstNo('%1 trig=%2 side=%3', Rows(), HasTrig(EntryNo), HasSide(EntryNo)));
    end;
    local procedure Subscribers(): Text var Log: Codeunit "B Log";
    begin
        exit(StrSubstNo('order=%1 10=%2 %3', Log.Get(), Has(10), Rows()));
    end;
    local procedure Nested(): Text var Log: Codeunit "B Log";
    begin
        exit(StrSubstNo('order=%1 3=%2 4=%3 %4', Log.Get(), Has(3), Has(4), Rows()));
    end;
    procedure H1b(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H1B'); exit(Rows()); end;
    procedure H2b(): Text var P: Codeunit "B Pub"; begin Seed(50, 0); P.RaiseOne('H2B'); exit('50=' + SourceOf(50) + ' ' + Rows()); end;
    procedure H2c(): Text var P: Codeunit "B Pub"; begin Seed(50, 0); P.RaiseOne('H2C'); exit('50=' + Has(50) + ' ' + Rows()); end;
    procedure H2f(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H2F'); exit(Trig(1)); end;
    procedure H2g(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H2G'); exit(Trig(20)); end;
    procedure H3a(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseTwo('H3A'); exit(Subscribers()); end;
    procedure H3b(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseTwo('H3B'); exit(Subscribers()); end;
    procedure H3c(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseThree('H3C'); exit(Subscribers()); end;
    procedure H4a(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H4A'); exit(Nested()); end;
    procedure H4b(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H4B'); exit(Nested()); end;
    procedure H4c(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H4C'); exit(Nested()); end;
    procedure H4d(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H4D'); exit(Nested()); end;
    procedure H5b(): Text var P: Codeunit "B Pub"; begin Seed(101, 102); P.RaiseOne('H5B'); exit('101=' + SourceOf(101) + ' ' + Rows()); end;
    procedure H5c(): Text var P: Codeunit "B Pub"; begin Seed(101, 102); P.RaiseOne('H5C'); exit('101=' + SourceOf(101) + ' ' + Rows()); end;
    procedure H6b(): Text var P: Codeunit "B Pub"; begin Init(); P.RaiseOne('H6B'); exit(Trig(20)); end;
    procedure H6d(): Text var P: Codeunit "B Pub"; Ok: Boolean;
    begin
        Init(); P.SetRun('BASE', true);
        if P.Run() then Ok := true;
        exit(StrSubstNo('run ok=%1 %2', Ok, Rows()));
    end;
}"#;

/// What routine `cell` of `C` returns, and whether the restore ran through `isolated-subscriber-commit-kept`.
fn cell(cell: &str) -> (String, bool) {
    take_hits();
    let got = text(al_testkit::run_in(CELLS, "C", cell));
    (got, take_hits().contains(&Assumption::IsolatedSubscriberCommitKept))
}

/// The readings of `cell`, flagged.
fn reads(name: &str, expected: &str) {
    let (got, flagged) = cell(name);
    assert_eq!(got, expected, "{name}");
    assert!(flagged, "{name}: not flagged");
}

// HIGH 1: the Commit in a helper keeps what it committed, as in the body (corpus PR 2400, CommitThenError_RowsAfterTheEvent).
#[test]
fn h1b_commit_in_a_helper() {
    reads("H1b", "1=Yes 20=No count=1 error=subscriber fails");
}

// HIGH 2: a committed Modify and a committed Delete stay; a trigger's second-table write before the Commit stays, one after it
// is rolled back.
#[test]
fn h2b_committed_modify() {
    reads("H2b", "50=subscriber 1=No 20=No count=1 error=subscriber fails");
}
#[test]
fn h2c_committed_delete() {
    reads("H2c", "50=No 1=No 20=No count=0 error=subscriber fails");
}
#[test]
fn h2f_trigger_second_table_before_the_commit() {
    reads("H2f", "1=No 20=No count=0 error=subscriber fails trig=Yes side=Yes");
}
#[test]
fn h2g_trigger_second_table_after_the_commit() {
    reads("H2g", "1=Yes 20=No count=1 error=subscriber fails trig=No side=No");
}

// HIGH 3: each subscriber's error is undone before the next subscriber runs.
#[test]
fn h3a_an_earlier_failing_subscriber_then_a_writer() {
    reads(
        "H3a",
        "order=base;writer 10=Yes 1=Yes 20=No count=2 error=subscriber fails",
    );
}
#[test]
fn h3b_a_reader_after_the_failing_subscriber() {
    reads(
        "H3b",
        "order=base;reader(1=Yes,10=No,20=No) 10=No 1=Yes 20=No count=1 error=subscriber fails",
    );
}
#[test]
fn h3c_three_subscribers() {
    let (got, flagged) = cell("H3c");
    assert!(flagged, "{got}");
    assert!(
        got.ends_with("10=Yes 1=Yes 20=No count=2 error=subscriber fails"),
        "{got}"
    );
    assert!(got.contains("reader(1=Yes,") && got.contains(",20=No)"), "{got}");
}

// HIGH 4: a nested isolated event's subscriber keeps its own transaction; its Commit is durable for the outer one too.
#[test]
fn h4a_the_inner_subscriber_succeeds() {
    reads(
        "H4a",
        "order=base;inner;outer-after-inner 3=Yes 4=No 1=Yes 20=No count=2 error=subscriber fails",
    );
}
#[test]
fn h4b_the_inner_subscriber_errors_without_a_commit() {
    reads(
        "H4b",
        "order=base;inner;outer-after-inner 3=No 4=No 1=Yes 20=No count=1 error=subscriber fails",
    );
}
#[test]
fn h4c_the_inner_subscriber_commits_then_errors() {
    reads(
        "H4c",
        "order=base;inner;outer-after-inner 3=Yes 4=No 1=Yes 20=No count=2 error=subscriber fails",
    );
}
#[test]
fn h4d_the_inner_subscriber_errors_and_the_outer_one_ends_cleanly() {
    let (got, _) = cell("H4d");
    assert_eq!(
        got,
        "order=base;inner;outer-after-inner 3=No 4=No 1=Yes 20=Yes count=2 error=inner subscriber fails"
    );
}

// HIGH 5: rows the caller committed before the raise: the subscriber's Modify before its Commit stays, one after is undone.
#[test]
fn h5b_a_modify_before_the_commit() {
    reads("H5b", "101=subscriber 1=No 20=No count=2 error=subscriber fails");
}
#[test]
fn h5c_a_modify_after_the_commit() {
    reads("H5c", "101=caller 1=Yes 20=No count=3 error=subscriber fails");
}

// HIGH 6: the error from a table trigger, and a raise inside a used Codeunit.Run that fails after the event.
#[test]
fn h6b_the_error_from_on_insert() {
    reads(
        "H6b",
        "1=Yes 20=No count=1 error=trigger refuses the insert trig=No side=No",
    );
}
#[test]
fn h6d_a_used_codeunit_run_that_fails_after_the_event() {
    reads("H6d", "run ok=No 1=Yes 20=No count=1 error=run fails after the event");
}

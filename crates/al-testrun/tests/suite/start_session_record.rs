//! What a session `StartSession` starts under Disabled test isolation sees of the record handed to it, and a start with a
//! Timeout. Measured on BC 29 by corpus writer Y30 (SaaS sandbox under Microsoft's runner 130451; probe branch
//! al-runtime-rs-probe-y30-session at 76761008, tests/al-language/session/lt-y30-startsession-isol-disabled/
//! Y30StartSessionIsolDisabled.al): a temporary record hands over a temporary record with all the caller's rows and its
//! current row, the caller keeps its rows; filters, marks with MarkedOnly and field values not yet saved are handed over.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const OBJECTS: &str = r#"
table 50780 "SR Row" { fields { field(1; Id; Integer) { } field(2; Info; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50781 "SR Result" { fields { field(1; Name; Text[50]) { } field(2; Value; Text[250]) { } } keys { key(PK; Name) { Clustered = true; } } }
codeunit 50782 "SR Worker"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Ids: Text;
    begin
        Put('temp', Format(Rec.IsTemporary()));
        Put('current', Format(Rec.Id) + '|' + Rec.Info);
        Put('filters', Rec.GetFilters());
        Put('count', Format(Rec.Count()));
        if Rec.FindSet() then
            repeat
                Ids += Format(Rec.Id) + ',';
            until Rec.Next() = 0;
        Put('ids', Ids);
        Rec.Reset();
        Put('count_after_reset', Format(Rec.Count()));
        Commit();
    end;
    local procedure Put(Name: Text; Value: Text)
    var
        Res: Record "SR Result";
    begin
        Res.Name := CopyStr(Name, 1, MaxStrLen(Res.Name));
        Res.Value := CopyStr(Value, 1, MaxStrLen(Res.Value));
        if not Res.Insert() then
            Res.Modify();
    end;
}
codeunit 50783 "SR Sleeper"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Res: Record "SR Result";
    begin
        Res.Name := 'start';
        Res.Insert();
        Commit();
        Sleep(10000);
        Res.Name := 'end';
        Res.Insert();
        Commit();
    end;
}
codeunit 50784 "SR Quick"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Res: Record "SR Result";
    begin
        Res.Name := 'quick';
        Res.Insert();
    end;
}
codeunit 50786 "SR Same Text"
{
    trigger OnRun()
    begin
        Error('Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance of an object.');
    end;
}
codeunit 50787 "SR Read"
{
    trigger OnRun()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info) then;
        if Info.Name() = '' then;
    end;
}
codeunit 50792 "SR Restart Then Xmlns"
{
    trigger OnRun()
    var
        Names: XmlNamespaceManager;
    begin
        NumberSequence.Restart('SR-NUMBERS', 5);
        Names.AddNamespace('xmlns', 'urn:own');
    end;
}
codeunit 50793 "SR Xmlns"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Res: Record "SR Result";
        Names: XmlNamespaceManager;
    begin
        Names.AddNamespace('xmlns', 'urn:own');
        Res.Name := 'after';
        Res.Insert();
    end;
}
codeunit 50794 "SR Starts Xmlns"
{
    trigger OnRun()
    var
        Sid: Integer;
    begin
        if StartSession(Sid, Codeunit::"SR Xmlns") then;
    end;
}
codeunit 50790 "SR Number Then Error"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Res: Record "SR Result";
    begin
        Res.Name := 'number';
        Res.Insert();
        if NumberSequence.Next('SR-NUMBERS') = 0 then;
        Error('plain');
    end;
}
codeunit 50791 "SR Number Then Read"
{
    TableNo = "SR Row";
    trigger OnRun()
    var
        Res: Record "SR Result";
        Info: ModuleInfo;
    begin
        Res.Name := 'number';
        Res.Insert();
        if NumberSequence.Next('SR-NUMBERS') = 0 then;
        if NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info) then;
        if Info.Name() = '' then;
    end;
}
codeunit 50795 "SR Numbers Then Xmlns"
{
    trigger OnRun()
    var
        Res: Record "SR Result";
    begin
        if NumberSequence.Exists('SR-NUMBERS') then;
        if NumberSequence.Range('SR-NUMBERS', 3) = 0 then;
        Commit();
        if NumberSequence.Next('SR-NUMBERS') = 0 then;
        if NumberSequence.Current('SR-NUMBERS') = 0 then;
        Res.Name := 'number';
        Res.Insert();
        asserterror Codeunit.Run(Codeunit::"SR Declares");
    end;
}
codeunit 50796 "SR Declares"
{
    trigger OnRun()
    var
        Names: XmlNamespaceManager;
    begin
        Names.AddNamespace('xmlns', 'urn:own');
    end;
}
codeunit 50785 "SR Tests"
{
    Subtype = Test;
    local procedure Seed()
    var
        Row: Record "SR Row";
        Res: Record "SR Result";
    begin
        Row.DeleteAll();
        Res.DeleteAll();
        Row.Id := 10; Row.Info := 'real10'; Row.Insert();
        Row.Id := 11; Row.Info := 'real11'; Row.Insert();
        Row.Id := 12; Row.Info := 'real12'; Row.Insert();
        Commit();
    end;
    local procedure Line(): Text
    var
        Res: Record "SR Result";
        T: Text;
    begin
        if Res.FindSet() then
            repeat
                T += Res.Name + '=' + Res.Value + ' ';
            until Res.Next() = 0;
        exit(T);
    end;
    local procedure Expect(Want: Text)
    begin
        if Line() <> Want then Error('worker saw: %1', Line());
    end;
    [Test] procedure Temporary()
    var
        TempRow: Record "SR Row" temporary;
        Sid: Integer;
    begin
        Seed();
        TempRow.Id := 1; TempRow.Info := 'temp1'; TempRow.Insert();
        TempRow.Id := 2; TempRow.Info := 'temp2'; TempRow.Insert();
        TempRow.Id := 3; TempRow.Info := 'temp3'; TempRow.Insert();
        TempRow.Get(2);
        if not StartSession(Sid, Codeunit::"SR Worker", CompanyName(), TempRow) then Error('not started');
        Expect('count=3 count_after_reset=3 current=2|temp2 filters= ids=1,2,3, temp=Yes ');
        if TempRow.Count() <> 3 then Error('caller count %1', TempRow.Count());
    end;
    [Test] procedure Filters()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.SetRange(Id, 11, 12);
        Row.SetFilter(Info, '<>%1', 'x');
        Row.FindFirst();
        if not StartSession(Sid, Codeunit::"SR Worker", CompanyName(), Row) then Error('not started');
        Expect('count=2 count_after_reset=3 current=11|real11 filters=Id: 11..12, Info: <>x ids=11,12, temp=No ');
    end;
    [Test] procedure Marks()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10); Row.Mark(true);
        Row.Get(12); Row.Mark(true);
        Row.MarkedOnly(true);
        Row.FindFirst();
        if not StartSession(Sid, Codeunit::"SR Worker", CompanyName(), Row) then Error('not started');
        Expect('count=2 count_after_reset=3 current=10|real10 filters=Marked: Yes ids=10,12, temp=No ');
    end;
    [Test] procedure Unsaved()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(11);
        Row.Info := 'changed-not-saved';
        if not StartSession(Sid, Codeunit::"SR Worker", CompanyName(), Row) then Error('not started');
        Expect('count=3 count_after_reset=3 current=11|changed-not-saved filters= ids=10,11,12, temp=No ');
    end;
    [Test] procedure TimeoutNotReached()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10);
        if not StartSession(Sid, Codeunit::"SR Quick", CompanyName(), Row, 2000) then Error('not started');
        if Sid <= 0 then Error('sid %1', Sid);
        if Session.IsSessionActive(Sid) then Error('still active');
        Expect('quick= ');
    end;
    [Test] procedure SleepsWithoutTimeout()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10);
        StartSession(Sid, Codeunit::"SR Sleeper", CompanyName(), Row);
    end;
    local procedure Sequence()
    begin
        Seed();
        if NumberSequence.Exists('SR-NUMBERS') then
            NumberSequence.Delete('SR-NUMBERS');
        NumberSequence.Insert('SR-NUMBERS', 1, 1);
        Commit();
    end;
    [Test] procedure NumberThenError()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Sequence();
        Row.Get(10);
        if not StartSession(Sid, Codeunit::"SR Number Then Error", CompanyName(), Row) then Error('not started');
    end;
    [Test] procedure NumbersThenXmlns()
    var
        Sid: Integer;
    begin
        Sequence();
        if not StartSession(Sid, Codeunit::"SR Numbers Then Xmlns") then Error('not started');
        Expect('');
        if NumberSequence.Next('SR-NUMBERS') <> 5 then Error('a number came back');
    end;
    [Test] procedure RestartThenXmlns()
    var
        Sid: Integer;
    begin
        Sequence();
        if not StartSession(Sid, Codeunit::"SR Restart Then Xmlns") then Error('not started');
    end;
    [Test] procedure XmlnsTimeout()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10);
        if not StartSession(Sid, Codeunit::"SR Xmlns", CompanyName(), Row, 60000) then Error('not started');
        Expect('after= ');
    end;
    [Test] procedure XmlnsFiltered()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.SetRange(Id, 11, 12);
        if not StartSession(Sid, Codeunit::"SR Xmlns", CompanyName(), Row) then Error('not started');
        Expect('after= ');
    end;
    [Test] procedure XmlnsTemporary()
    var
        TempRow: Record "SR Row" temporary;
        Sid: Integer;
    begin
        Seed();
        TempRow.Insert();
        if not StartSession(Sid, Codeunit::"SR Xmlns", CompanyName(), TempRow) then Error('not started');
        Expect('after= ');
    end;
    [Test] procedure XmlnsInAChain()
    var
        Sid: Integer;
    begin
        Seed();
        if not StartSession(Sid, Codeunit::"SR Starts Xmlns") then Error('not started');
        Expect('after= ');
    end;
    [Test] procedure XmlnsMeasured()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10);
        if not StartSession(Sid, Codeunit::"SR Xmlns", CompanyName(), Row) then Error('not started');
        Expect('');
    end;
    [Test] procedure NumberThenRead()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Sequence();
        Row.Get(10);
        if not StartSession(Sid, Codeunit::"SR Number Then Read", CompanyName(), Row) then Error('not started');
    end;
    [Test] procedure ReadAfterFailedLookup()
    var
        Sid: Integer;
    begin
        Seed();
        if not StartSession(Sid, Codeunit::"SR Read") then Error('not started');
    end;
    [Test] procedure ErrorWithTheReadsText()
    var
        Sid: Integer;
    begin
        Seed();
        StartSession(Sid, Codeunit::"SR Same Text");
    end;
    [Test] procedure TimeoutPassed()
    var
        Row: Record "SR Row";
        Sid: Integer;
    begin
        Seed();
        Row.Get(10);
        StartSession(Sid, Codeunit::"SR Sleeper", CompanyName(), Row, 2000);
    end;
}
"#;

fn results() -> Vec<(String, Outcome, Vec<&'static str>)> {
    results_of(OBJECTS)
}

fn results_of(source: &str) -> Vec<(String, Outcome, Vec<&'static str>)> {
    let opts = RunOptions {
        isolation: Some(TestIsolation::Disabled),
        ..Default::default()
    };
    // A target of the 28 series, where a failed session's rollback is measured (assumption `failed-session-rolls-back`).
    let target = al_version::Target::for_bc(al_version::BcVersion::new(28, 5));
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), source.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    );
    rt.results()
        .iter()
        .map(|r| {
            (
                r.test.clone(),
                r.outcome.clone(),
                r.assumptions.iter().map(|a| a.info().id).collect(),
            )
        })
        .collect()
}

fn of<'a>(r: &'a [(String, Outcome, Vec<&'static str>)], test: &str) -> &'a (String, Outcome, Vec<&'static str>) {
    r.iter()
        .find(|(t, _, _)| t == test)
        .unwrap_or_else(|| panic!("no {test} in {r:?}"))
}

#[test]
fn a_temporary_filtered_marked_or_unsaved_record_is_handed_to_the_session() {
    let r = results();
    for t in ["Temporary", "Filters", "Marks", "Unsaved"] {
        assert_eq!(of(&r, t).1, Outcome::Pass, "{t}: {r:?}");
    }
}

/// A session that ends before its Timeout runs as one without; one that would still run at the Timeout is refused
/// (BC stops it there while the caller runs on and `IsSessionActive` answers true: a session that runs alongside the
/// caller is not modelled).
#[test]
fn a_timeout_the_session_does_not_reach_runs_and_one_it_reaches_is_refused() {
    let r = results();
    let quick = of(&r, "TimeoutNotReached");
    assert_eq!(quick.1, Outcome::Pass, "{r:?}");
    assert!(quick.2.contains(&"startsession-timeout-not-reached"), "{quick:?}");
    assert!(
        matches!(&of(&r, "TimeoutPassed").1, Outcome::NotRun(m) if m.contains("Timeout")),
        "{r:?}"
    );
}

/// A session that waits (Sleep) is still active while the starting session runs on (Y30StartSessionIsolDisabled.al
/// Y30_StartSession_NoTimeout_Control: `active_after_start` true while the session sleeps): a session that runs alongside
/// the starting one is not modelled, so it is refused.
#[test]
fn a_session_that_sleeps_is_refused() {
    let r = results();
    assert!(
        matches!(&of(&r, "SleepsWithoutTimeout").1, Outcome::NotRun(m) if m.contains("Sleep")),
        "{r:?}"
    );
}

/// An `Error` of AL code with the text of the `ModuleInfo` read's exception is not that exception: the text never decides, and
/// with no Record handed over it ends as any literal `Error` does (assumption `failed-session-rolls-back`). Measured on real
/// BC 28.5 with this codeunit in a standalone probe app, standalone-probe-11383-11439-expectations-c259e14ef160, cell
/// ErrorWithTheReadsText: `StartSession` answers true, the session is no longer active and the caller has no last error.
#[test]
fn an_al_error_with_the_text_of_the_module_info_read_is_not_that_error() {
    let r = results();
    let read = of(&r, "ReadAfterFailedLookup");
    assert_eq!(read.1, Outcome::Pass, "{r:?}");
    assert!(read.2.contains(&"failed-session-rolls-back"), "{read:?}");
    let same_text = of(&r, "ErrorWithTheReadsText");
    assert_eq!(same_text.1, Outcome::Pass, "{r:?}");
    assert!(same_text.2.contains(&"failed-session-rolls-back"), "{same_text:?}");
}

/// A session whose failed end is not served still goes on over `AddNamespace('xmlns', ...)`: the test is not refused.
#[test]
fn a_session_of_an_unmeasured_shape_goes_on_over_the_reserved_prefix() {
    let r = results();
    for test in [
        "RestartThenXmlns",
        "XmlnsTimeout",
        "XmlnsFiltered",
        "XmlnsTemporary",
        "XmlnsInAChain",
    ] {
        let run = of(&r, test);
        assert_eq!(run.1, Outcome::Pass, "{r:?}");
        assert!(!run.2.contains(&"failed-session-rolls-back"), "{run:?}");
    }
    let measured = of(&r, "XmlnsMeasured");
    assert_eq!(measured.1, Outcome::Pass, "{r:?}");
    assert!(measured.2.contains(&"failed-session-rolls-back"), "{measured:?}");
}

/// An install and a company-open subscriber go on over `AddNamespace('xmlns', ...)`: one error there would stop every test.
#[test]
fn an_install_and_the_company_open_go_on_over_the_reserved_prefix() {
    let src = r#"
table 50780 "SR Around" { fields { field(1; Name; Code[20]) { } } keys { key(PK; Name) { Clustered = true; } } }
codeunit 50781 "SR Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Open: Codeunit "SR Open";
    begin
        Open.DeclareThenAdd('INSTALL');
    end;
}
codeunit 50782 "SR Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    begin
        DeclareThenAdd('OPEN');
    end;
    procedure DeclareThenAdd(Name: Code[20])
    var
        Around: Record "SR Around";
        Names: XmlNamespaceManager;
    begin
        Names.AddNamespace('xmlns', 'urn:own');
        Around.Name := Name;
        if Around.Insert() then;
    end;
}
codeunit 50785 "SR Around Tests"
{
    Subtype = Test;
    [Test] procedure Installed()
    var
        Around: Record "SR Around";
    begin
        Around.Get('INSTALL');
    end;
    [Test] procedure Opened()
    var
        Around: Record "SR Around";
    begin
        Around.Get('OPEN');
    end;
}
"#;
    let r = results_of(src);
    for test in ["Installed", "Opened"] {
        let run = of(&r, test);
        assert_eq!(run.1, Outcome::Pass, "{r:?}");
        assert!(run.2.is_empty(), "{run:?}");
    }
}

/// A number taken in a session stays taken whether the session ends with `Error`, with the `ModuleInfo` read's error or with
/// the reserved-prefix error, wherever the call stands (assumption `failed-session-number-stays`).
#[test]
fn a_number_taken_in_a_session_stays_taken_for_every_ending() {
    let r = results();
    for test in ["NumberThenError", "NumberThenRead", "NumbersThenXmlns"] {
        let run = of(&r, test);
        assert_eq!(run.1, Outcome::Pass, "{r:?}");
        assert!(run.2.contains(&"failed-session-number-stays"), "{run:?}");
    }
}

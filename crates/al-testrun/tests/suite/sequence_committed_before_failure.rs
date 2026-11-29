//! A number sequence that an AL Commit() kept after a Record write that followed its insert, in the same test method body,
//! stays for the later tests of the codeunit after a failed test, under al-runner's own runner with TestIsolation =
//! Codeunit, after a failure the runner trusts. The cells copy corpus PR 1647 (open), tests/al-language-isolation-
//! probe/src/SqMixedAccess.al MA, and corpus PR 1713 (open), SqEarlierCommit.al EA-EG, measured on BC 27.5, 28.5 and
//! 29.0 under runners 130450 and 61301. Until a corpus bump pins them, a test that reads such a sequence is a flagged
//! pass; every other shape keeps main's answer.

use super::runner_isolation::{not_run, results_on};
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;

const ID: &str = "sequence-committed-before-failure";

type Row = (u32, String, Outcome, Vec<&'static str>);

/// The reading of a sequence, its current value and the next number; the stretch the cells make it in (SqMixedAccessFixture.al
/// InsertRow, TempRecord :402, Builtins :416, QueryRead :426, RecordRefExtra :439): a Record write, a temporary Record
/// (which no cell of `sequence-after-failed-test` measures), session builtins, a Query read and RecordRef calls, then the
/// AL Commit().
const FIXTURE: &str = r#"
codeunit 50795 "P9 Read"
{
    procedure State(Name: Text): Text
    begin
        if not NumberSequence.Exists(Name) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(Name), NumberSequence.Next(Name)));
    end;

    procedure Mixed(Row: Text)
    var
        Rows: Codeunit "Rows";
        T: Record "Row" temporary;
        Q: Query "P9 Rows";
        RecRef: RecordRef;
        FldRef: FieldRef;
        Discard: Text;
    begin
        Rows.Put(Row);
        T.K := 'TEMP';
        T.Insert();
        Discard := CompanyName() + UserId() + Format(GuiAllowed()) + Format(WorkDate()) + Format(CurrentDateTime());
        Discard += Format(GlobalLanguage()) + Format(CurrentClientType()) + Format(UserSecurityId()) + Format(SessionId());
        Q.Open();
        while Q.Read() do
            Discard += Q.K;
        Q.Close();
        RecRef.Open(Database::"Row");
        Discard += Format(RecRef.FieldCount());
        FldRef := RecRef.Field(1);
        FldRef.Value := 'INIT';
        RecRef.SetRecFilter();
        Discard += RecRef.GetFilters();
        RecRef.Close();
        if Discard = '' then;
    end;
}
query 50795 "P9 Rows" { elements { dataitem(R; "Row") { column(K; K) { } } } }
"#;

fn cells_on(src: &str, target: Option<&al_version::Target>) -> Vec<Row> {
    results_on(&format!("{FIXTURE}\n{src}"), TestIsolation::Codeunit, target)
}

fn row<'a>(o: &'a [Row], test: &str) -> &'a Row {
    o.iter()
        .find(|r| r.1 == test)
        .unwrap_or_else(|| panic!("no {test} in {o:?}"))
}

/// `test` failed with `seen` and passed through `ID`.
fn flagged(o: &[Row], test: &str, seen: &str) {
    let r = row(o, test);
    assert_eq!(r.2, Outcome::Fail(seen.into()), "{test}: {o:?}");
    assert!(r.3.contains(&ID), "{test} is not flagged {ID}: {r:?}");
}

/// Every supported major: the cells are measured on BC 27.5, 28.5 and 29.0.
fn majors() -> Vec<Option<al_version::Target>> {
    [27, 28, 29]
        .map(|m| Some(al_version::Target::for_bc(al_version::BcVersion::new(m, 5))))
        .into()
}

// EG (SqEarlierCommit.al:536): a Page call in the failed test after the Commit() does not change it.
// EC (SqEarlierCommit.al): an earlier test inserts, writes a Record, a temporary Record, Commit(); the next test writes
// and fails; the sequence stays and its number is not taken back. EA: a failed test before the insert does not change it.
// MA (SqMixedAccess.al:98): the insert, the stretch and the Commit() in the failed test itself, then a Record write.
const KEPT: &str = r#"
codeunit 50796 "P9 EC"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9EC', 1, 1); NumberSequence.Next('P9EC'); F.Mixed('EC-B1'); Commit(); Rows.Put('EC-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('EC-C1'); Error('B deliberate'); end;
    [Test] procedure C_ECReads() begin Error('OBS %1', F.State('P9EC')); end;
}
codeunit 50797 "P9 EA"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_WritesFails() begin Rows.Put('EA-A1'); Error('A deliberate'); end;
    [Test] procedure B_InsertsCommits() begin NumberSequence.Insert('P9EA', 1, 1); NumberSequence.Next('P9EA'); F.Mixed('EA-B1'); Commit(); end;
    [Test] procedure C_CommitsTakesFails() begin Rows.Put('EA-C1'); Commit(); NumberSequence.Next('P9EA'); Rows.Put('EA-C2'); Error('C deliberate'); end;
    [Test] procedure D_EAReads() begin Error('OBS %1', F.State('P9EA')); end;
}
page 50795 "P9 Page" { PageType = Card; }
codeunit 50804 "P9 EG"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9EG', 1, 1); NumberSequence.Next('P9EG'); F.Mixed('EG-B1'); Commit(); end;
    [Test] [HandlerFunctions('PageClose')] procedure B_PageFails() var P: Page "P9 Page"; begin Rows.Put('EG-C1'); P.Run(); Rows.Put('EG-C2'); Error('B deliberate'); end;
    [Test] procedure C_EGReads() begin Error('OBS %1', F.State('P9EG')); end;
    [PageHandler] procedure PageClose(var P: TestPage "P9 Page") begin P.Close(); end;
}
codeunit 50798 "P9 MA"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommitsFails() begin NumberSequence.Insert('P9MA', 1, 1); NumberSequence.Next('P9MA'); F.Mixed('MA-B1'); Commit(); Rows.Put('MA-B2'); Error('A deliberate'); end;
    [Test] procedure B_MAReads() begin Error('OBS %1', F.State('P9MA')); end;
}
"#;

#[test]
fn a_commit_after_a_record_write_in_the_body_of_the_insert_keeps_the_sequence_on_every_major() {
    for target in majors() {
        let o = cells_on(KEPT, target.as_ref());
        flagged(&o, "C_ECReads", "OBS cur=1 next=2");
        flagged(&o, "D_EAReads", "OBS cur=2 next=3");
        flagged(&o, "B_MAReads", "OBS cur=1 next=2");
        flagged(&o, "C_EGReads", "OBS cur=1 next=2");
    }
}

// EC with a failure that is not trusted: the test before it was refused while it ran and wrote the row the failed test
// reads. On BC that row exists, so the failed test writes nothing after the Commit(), a shape no cell measures: what the
// runner saw after the Commit() is not BC's path, and main's refusal stays.
const UNTRUSTED: &str = r#"
codeunit 50799 "P9 Untrusted"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9UT', 1, 1); NumberSequence.Next('P9UT'); F.Mixed('UT-B1'); Commit(); end;
    [Test] procedure B_RefusedMidRun() begin Sleep(-1); Rows.Put('UT-X'); end;
    [Test] procedure C_ReadsWritesFails() begin if not Rows.Has('UT-X') then Rows.Put('UT-C1'); Error('C deliberate'); end;
    [Test] procedure D_UTReads() begin Error('OBS %1', F.State('P9UT')); end;
}
"#;

#[test]
fn an_untrusted_failure_keeps_mains_refusal() {
    let o = cells_on(UNTRUSTED, None);
    assert!(not_run(&row(&o, "C_ReadsWritesFails").2, "not trusted"), "{o:?}");
    let r = row(&o, "D_UTReads");
    assert!(not_run(&r.2, "number sequence"), "{o:?}");
    assert!(!r.3.contains(&ID), "{r:?}");
}

// Shapes the cells do not measure keep main's refusal: no Record write between the insert and the Commit() (only a
// temporary Record), a Page call between the insert and the Commit(), a Commit() inside a guarded Codeunit.Run, a
// Commit() inside an event subscriber, a TestPage the failed test opens after the Commit() (EG runs its page by Page.Run
// and a handler), a failed test that writes no row after the Commit() (each cell writes one in the failed test itself),
// also when the insert's test writes one after its Commit(), and a builtin of a kind the stretch of the cells does not
// have between the insert and the Commit() (IsolatedStorage, an unguarded Codeunit.Run).
const NOT_MEASURED: &str = r#"
page 50795 "P9 Page" { PageType = Card; }
codeunit 50800 "P9 No Write"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() var T: Record "Row" temporary; begin Rows.Put('NW-B0'); NumberSequence.Insert('P9NW', 1, 1); T.K := 'TEMP'; T.Insert(); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('NW-C1'); Error('B deliberate'); end;
    [Test] procedure C_NWReads() begin Error('OBS %1', F.State('P9NW')); end;
}
codeunit 50801 "P9 Page Between"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] [HandlerFunctions('PageClose')] procedure A_InsertsCommits() var P: Page "P9 Page"; begin NumberSequence.Insert('P9PB', 1, 1); NumberSequence.Next('P9PB'); F.Mixed('PB-B1'); P.Run(); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('PB-C1'); Error('B deliberate'); end;
    [Test] procedure C_PBReads() begin Error('OBS %1', F.State('P9PB')); end;
    [PageHandler] procedure PageClose(var P: TestPage "P9 Page") begin P.Close(); end;
}
codeunit 50811 "P9 TestPage After"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TA', 1, 1); NumberSequence.Next('P9TA'); F.Mixed('TA-B1'); Commit(); end;
    [Test] procedure B_TestPageFails() var P: TestPage "P9 Page"; begin Rows.Put('TA-C1'); P.OpenView(); P.Close(); Rows.Put('TA-C2'); Error('B deliberate'); end;
    [Test] procedure C_TAReads() begin Error('OBS %1', F.State('P9TA')); end;
}
codeunit 50812 "P9 No Write After"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9WA', 1, 1); NumberSequence.Next('P9WA'); F.Mixed('WA-B1'); Commit(); end;
    [Test] procedure B_ReadsFails() begin if Rows.Has('WA-B1') then; Error('B deliberate'); end;
    [Test] procedure C_WAReads() begin Error('OBS %1', F.State('P9WA')); end;
}
codeunit 50813 "P9 Write In Insert Test"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommitsWrites() begin NumberSequence.Insert('P9WI', 1, 1); NumberSequence.Next('P9WI'); F.Mixed('WI-B1'); Commit(); Rows.Put('WI-B2'); end;
    [Test] procedure B_ReadsFails() begin if Rows.Has('WI-B1') then; Error('B deliberate'); end;
    [Test] procedure C_WIReads() begin Error('OBS %1', F.State('P9WI')); end;
}
codeunit 50814 "P9 Isolated Storage"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9IS', 1, 1); NumberSequence.Next('P9IS'); F.Mixed('IS-B1'); IsolatedStorage.Set('P9IS', 'x'); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('IS-C1'); Error('B deliberate'); end;
    [Test] procedure C_ISReads() begin Error('OBS %1', F.State('P9IS')); end;
}
codeunit 50815 "P9 Nothing" { trigger OnRun() begin end; }
codeunit 50816 "P9 Run Between"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9RB', 1, 1); NumberSequence.Next('P9RB'); F.Mixed('RB-B1'); Codeunit.Run(Codeunit::"P9 Nothing"); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('RB-C1'); Error('B deliberate'); end;
    [Test] procedure C_RBReads() begin Error('OBS %1', F.State('P9RB')); end;
}
codeunit 50805 "P9 Committer"
{
    trigger OnRun() var F: Codeunit "P9 Read"; begin NumberSequence.Insert('P9GR', 1, 1); NumberSequence.Next('P9GR'); F.Mixed('GR-B1'); Commit(); end;
}
codeunit 50806 "P9 Guarded"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_RunsCommitter() begin if Codeunit.Run(Codeunit::"P9 Committer") then; end;
    [Test] procedure B_WritesFails() begin Rows.Put('GR-C1'); Error('B deliberate'); end;
    [Test] procedure C_GRReads() begin Error('OBS %1', F.State('P9GR')); end;
}
codeunit 50807 "P9 Pub"
{
    procedure Raise() begin OnCommitHere(); end;
    [IntegrationEvent(false, false)] local procedure OnCommitHere() begin end;
}
codeunit 50808 "P9 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"P9 Pub", 'OnCommitHere', '', false, false)]
    local procedure CommitHere() begin Commit(); end;
}
codeunit 50809 "P9 Subscriber"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; Pub: Codeunit "P9 Pub";
    [Test] procedure A_InsertsRaises() begin NumberSequence.Insert('P9SB', 1, 1); NumberSequence.Next('P9SB'); F.Mixed('SB-B1'); Pub.Raise(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('SB-C1'); Error('B deliberate'); end;
    [Test] procedure C_SBReads() begin Error('OBS %1', F.State('P9SB')); end;
}
"#;

#[test]
fn shapes_the_cells_do_not_measure_keep_mains_refusal() {
    let o = cells_on(NOT_MEASURED, None);
    for test in [
        "C_NWReads",
        "C_PBReads",
        "C_GRReads",
        "C_SBReads",
        "C_TAReads",
        "C_WAReads",
        "C_WIReads",
        "C_ISReads",
        "C_RBReads",
    ] {
        let r = row(&o, test);
        assert!(not_run(&r.2, "number sequence"), "{test}: {o:?}");
        assert!(!r.3.contains(&ID), "{test}: {r:?}");
    }
}

// A Commit() in a procedure the body calls (the Initialize shape of the SCM tests), in a MessageHandler, or in the OnRun
// of a codeunit the body runs without a guard: no cell measures a Commit() outside the body's own frame ending the
// insert's transaction (SqFailedSeq.al S1H :843 and S1P :935 commit in the inserting body), so main's refusal stays on
// every major.
const CALLED: &str = r#"
codeunit 50810 "P9 Called"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9CA', 1, 1); NumberSequence.Next('P9CA'); F.Mixed('CA-B1'); CommitHere(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('CA-C1'); Error('B deliberate'); end;
    [Test] procedure C_CAReads() begin Error('OBS %1', F.State('P9CA')); end;
    local procedure CommitHere() begin Commit(); end;
}
codeunit 50817 "P9 Handler"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] [HandlerFunctions('CommitOnMessage')] procedure A_InsertsCommits() begin NumberSequence.Insert('P9HA', 1, 1); NumberSequence.Next('P9HA'); F.Mixed('HA-B1'); Message('commit'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('HA-C1'); Error('B deliberate'); end;
    [Test] procedure C_HAReads() begin Error('OBS %1', F.State('P9HA')); end;
    [MessageHandler] procedure CommitOnMessage(Msg: Text[1024]) begin Commit(); end;
}
codeunit 50818 "P9 Commit OnRun" { trigger OnRun() begin Commit(); end; }
codeunit 50819 "P9 Unguarded"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9UG', 1, 1); NumberSequence.Next('P9UG'); F.Mixed('UG-B1'); Codeunit.Run(Codeunit::"P9 Commit OnRun"); end;
    [Test] procedure B_WritesFails() begin Rows.Put('UG-C1'); Error('B deliberate'); end;
    [Test] procedure C_UGReads() begin Error('OBS %1', F.State('P9UG')); end;
}
"#;

#[test]
fn a_commit_outside_the_bodys_own_frame_keeps_mains_refusal_on_every_major() {
    for target in majors() {
        let o = cells_on(CALLED, target.as_ref());
        for test in ["C_CAReads", "C_HAReads", "C_UGReads"] {
            let r = row(&o, test);
            assert!(not_run(&r.2, "number sequence"), "{test} {target:?}: {o:?}");
            assert!(!r.3.contains(&ID), "{test}: {r:?}");
        }
    }
}

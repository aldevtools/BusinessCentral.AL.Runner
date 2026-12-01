//! A number sequence that an AL Commit() kept after a Record write that followed its insert, in the same test method body,
//! stays for the later tests of the codeunit after a failed test, under al-runner's own runner with TestIsolation =
//! Codeunit, after a failure the runner trusts. The cells copy corpus PR 1647 (open), tests/al-language-isolation-
//! probe/src/SqMixedAccess.al MA, and corpus PR 1713 (open), SqEarlierCommit.al EA-EG, measured on BC 27.5, 28.5 and
//! 29.0 under runners 130450 and 61301. Until a corpus bump pins them, a test that reads such a sequence is a flagged
//! pass; every other shape keeps main's answer.

use super::runner_isolation::{not_run, results_on, results_with};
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
    [Test] [HandlerFunctions('PageClose')] procedure B_PageFails() begin Rows.Put('EG-C1'); Page.Run(Page::"P9 Page"); Rows.Put('EG-C2'); Error('B deliberate'); end;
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
// Commit() inside an event subscriber, a failed test that writes no row after the Commit() (each cell writes one in the failed test itself),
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
        "C_SBReads",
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

// A Commit() in a MessageHandler: no cell has a handler, so main's refusal stays on every major.
const HANDLER: &str = r#"
codeunit 50817 "P9 Handler"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] [HandlerFunctions('CommitOnMessage')] procedure A_InsertsCommits() begin NumberSequence.Insert('P9HA', 1, 1); NumberSequence.Next('P9HA'); F.Mixed('HA-B1'); Message('commit'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('HA-C1'); Error('B deliberate'); end;
    [Test] procedure C_HAReads() begin Error('OBS %1', F.State('P9HA')); end;
    [MessageHandler] procedure CommitOnMessage(Msg: Text[1024]) begin Commit(); end;
}
"#;

#[test]
fn a_commit_in_a_handler_keeps_mains_refusal_on_every_major() {
    for target in majors() {
        let o = cells_on(HANDLER, target.as_ref());
        let r = row(&o, "C_HAReads");
        assert!(not_run(&r.2, "number sequence"), "{target:?}: {o:?}");
        assert!(!r.3.contains(&ID), "{r:?}");
    }
}

/// The codeunits of the called-Commit() cells (corpus PR 1713, commit 73d16905c, SqCalledCommitFixture.al): a poster
/// run on a row (Commit(), insert, Record write, Commit() two calls deep, Record write), a releaser that inserts and
/// writes, a document poster that runs the releaser and commits in its OnRun, a receipt poster that runs the poster
/// guarded, a committer whose OnRun commits in a local procedure.
const CALLED_FIXTURE: &str = r#"
codeunit 50860 "P9 Poster"
{
    TableNo = "Row";
    trigger OnRun() begin Code(Rec); end;
    local procedure Code(R: Record "Row") var Rows: Codeunit "Rows"; N: Text; begin
        Commit();
        N := 'P9' + CopyStr(R.K, 1, 2);
        if not NumberSequence.Exists(N) then NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
        Rows.Put(R.K);
        Finish();
        Rows.Put(R.K + 'X');
    end;
    local procedure Finish() begin FinishPosting(); end;
    local procedure FinishPosting() begin Commit(); end;
}
codeunit 50861 "P9 Releaser"
{
    TableNo = "Row";
    trigger OnRun() var Rows: Codeunit "Rows"; N: Text; begin
        N := 'P9' + CopyStr(Rec.K, 1, 2);
        NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
        Rows.Put(Rec.K);
    end;
}
codeunit 50862 "P9 Doc Poster"
{
    TableNo = "Row";
    trigger OnRun() var Rows: Codeunit "Rows"; begin Codeunit.Run(Codeunit::"P9 Releaser", Rec); Commit(); Rows.Put(Rec.K + 'X'); end;
}
codeunit 50863 "P9 Receipt Poster"
{
    TableNo = "Row";
    trigger OnRun() begin Code(Rec); end;
    local procedure Code(R: Record "Row") var Poster: Codeunit "P9 Poster"; Rows: Codeunit "Rows"; begin
        Commit();
        if Poster.Run(R) then;
        Rows.Put(R.K + 'Y');
        Commit();
    end;
}
codeunit 50864 "P9 Local Committer"
{
    trigger OnRun() begin CommitInLocal(); end;
    procedure CommitNow() begin Commit(); end;
    local procedure CommitInLocal() begin Commit(); end;
}
codeunit 50865 "P9 Library"
{
    procedure PostById(K: Text) var R: Record "Row"; begin R.K := CopyStr(K, 1, 30); Codeunit.Run(Codeunit::"P9 Poster", R); end;
    procedure PostByVariable(K: Text) var R: Record "Row"; P: Codeunit "P9 Poster"; begin R.K := CopyStr(K, 1, 30); P.Run(R); end;
    procedure PostGuarded(K: Text) var R: Record "Row"; begin R.K := CopyStr(K, 1, 30); Commit(); if Codeunit.Run(Codeunit::"P9 Poster", R) then; end;
    procedure CommitById() begin Codeunit.Run(Codeunit::"P9 Local Committer"); end;
    procedure ReleaseGuarded(K: Text) var R: Record "Row"; begin R.K := CopyStr(K, 1, 30); Commit(); if Codeunit.Run(Codeunit::"P9 Releaser", R) then; end;
    procedure PostDocument(K: Text) var R: Record "Row"; P: Codeunit "P9 Doc Poster"; begin R.K := CopyStr(K, 1, 30); P.Run(R); end;
    procedure PostReceipt(K: Text) var R: Record "Row"; P: Codeunit "P9 Receipt Poster"; begin R.K := CopyStr(K, 1, 30); P.Run(R); end;
}
"#;

// SqCalledCommit.al (corpus PR 1713, commit 73d16905c), measured on BC 27.5, 28.5 and 29.0 under runners 130450 and
// 61301: CA :28 a Commit() in a local procedure, CB :103 in a method of another codeunit, CD :248 two calls deep in a
// poster run by id on a row, CE :322 run through a codeunit variable, CF :396 the poster in the failed test, CJ :710 the
// failed test posts again, CL :880 a Codeunit.Run by id between the insert and the Commit() in its OnRun, CN :1032 two
// levels deep, CO :1112 the poster run guarded inside an unguarded run, CP :1186 the poster run guarded, CQ :1260 a
// guarded run that inserts and commits only by its own end, CR :1334 inserted in a nested run, committed in the outer
// OnRun. Each with the cell's frame depth at the Commit() (a local Post procedure and the library method above the
// poster, CL's library method above the run). UG: a Commit() directly in the OnRun of a codeunit run by id from the body
// (CR commits directly in OnRun, CL runs by id), depth 2 with one run frame, which no cell measures (CA has depth 2 with
// none): main's answer. GR: the guarded run of CP without a row and with the Commit() in the
// run's OnRun at depth 2, which no cell measures: main's answer.
const CALLED: &str = r#"
codeunit 50810 "P9 Called"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9CA', 1, 1); NumberSequence.Next('P9CA'); Rows.Put('CA-B1'); CommitHere(); Rows.Put('CA-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('CA-C1'); Error('B deliberate'); end;
    [Test] procedure C_CAReads() begin Error('OBS %1', F.State('P9CA')); end;
    local procedure CommitHere() begin Commit(); end;
}
codeunit 50866 "P9 Other Codeunit"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; C: Codeunit "P9 Local Committer";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9CB', 1, 1); NumberSequence.Next('P9CB'); Rows.Put('CB-B1'); C.CommitNow(); Rows.Put('CB-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('CB-C1'); Error('B deliberate'); end;
    [Test] procedure C_CBReads() begin Error('OBS %1', F.State('P9CB')); end;
}
codeunit 50867 "P9 Two Levels"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9CN', 1, 1); NumberSequence.Next('P9CN'); Rows.Put('CN-B1'); Level1(); Rows.Put('CN-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('CN-C1'); Error('B deliberate'); end;
    [Test] procedure C_CNReads() begin Error('OBS %1', F.State('P9CN')); end;
    local procedure Level1() begin Level2(); end;
    local procedure Level2() begin Commit(); end;
}
codeunit 50869 "P9 Posts In Failed"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; L: Codeunit "P9 Library";
    [Test] procedure A_CommitsPasses() begin Rows.Put('CF-B1'); Commit(); end;
    [Test] procedure B_PostsFails() begin Rows.Put('CF-C1'); Post('CF-C2'); Rows.Put('CF-C3'); Error('B deliberate'); end;
    [Test] procedure C_CFReads() begin Error('OBS %1', F.State('P9CF')); end;
    local procedure Post(K: Text) begin L.PostById(K); end;
}
codeunit 50870 "P9 Posts Again"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; L: Codeunit "P9 Library";
    [Test] procedure A_Posts() begin Post('CJ-B1'); end;
    [Test] procedure B_PostsAgainFails() begin Rows.Put('CJ-C1'); Post('CJ-C2'); Rows.Put('CJ-C3'); Error('B deliberate'); end;
    [Test] procedure C_CJReads() begin Error('OBS %1', F.State('P9CJ')); end;
    local procedure Post(K: Text) begin L.PostById(K); end;
}
codeunit 50871 "P9 Run In Stretch"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; L: Codeunit "P9 Library";
    [Test] procedure A_InsertsRunsCommitter() begin NumberSequence.Insert('P9CL', 1, 1); NumberSequence.Next('P9CL'); Rows.Put('CL-B1'); L.CommitById(); Rows.Put('CL-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('CL-C1'); Error('B deliberate'); end;
    [Test] procedure C_CLReads() begin Error('OBS %1', F.State('P9CL')); end;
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
"#;

/// `test` failed with `seen`, through `ID` on BC 27 and 28; on BC 29 the arms of `sequence-after-failed-test` that
/// corpus PR 1572 pins there (SqFailedSeq.al S1H :843, S1P :935: a Commit() in a called codeunit) may answer it first.
fn kept(o: &[Row], test: &str, seen: &str, target: Option<&al_version::Target>) {
    if target.is_some_and(|t| t.bc.major == 29) {
        let r = row(o, test);
        assert_eq!(r.2, Outcome::Fail(seen.into()), "{test}: {r:?}");
        assert!(r.3 == [ID] || r.3 == ["sequence-after-failed-test"], "{test}: {r:?}");
    } else {
        flagged(o, test, seen);
    }
}

/// One codeunit per poster cell: an earlier test posts `cell`-B1 through `procedure` of P9 Library, then writes; a test
/// writes and fails; the reader.
fn poster_cell(id: u32, cell: &str, procedure: &str) -> String {
    format!(
        r#"
codeunit {id} "P9 Posts {cell}"
{{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; L: Codeunit "P9 Library";
    [Test] procedure A_Posts() begin Post('{cell}-B1'); Rows.Put('{cell}-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('{cell}-C1'); Error('B deliberate'); end;
    [Test] procedure C_{cell}Reads() begin Error('OBS %1', F.State('P9{cell}')); end;
    local procedure Post(K: Text) begin L.{procedure}(K); end;
}}"#
    )
}

#[test]
fn a_commit_in_a_called_procedure_or_codeunit_run_of_the_cells_keeps_the_sequence_on_every_major() {
    let posters = [
        (50881, "CD", "PostById"),
        (50882, "CE", "PostByVariable"),
        (50883, "CP", "PostGuarded"),
        (50884, "CQ", "ReleaseGuarded"),
        (50885, "CR", "PostDocument"),
        (50886, "CO", "PostReceipt"),
    ]
    .map(|(id, cell, procedure)| poster_cell(id, cell, procedure))
    .concat();
    for target in majors() {
        let o = cells_on(&format!("{CALLED_FIXTURE}\n{CALLED}\n{posters}"), target.as_ref());
        for test in [
            "C_CAReads",
            "C_CBReads",
            "C_CNReads",
            "C_CDReads",
            "C_CEReads",
            "C_CPReads",
            "C_CQReads",
            "C_CRReads",
            "C_COReads",
            "C_CLReads",
        ] {
            kept(&o, test, "OBS cur=1 next=2", target.as_ref());
        }
        kept(&o, "C_CJReads", "OBS cur=2 next=3", target.as_ref());
        // CF, inserted in the failed test before its own Commit(): assumption `sequence-after-failed-test` answers it
        // first (SqFailedSeq.al S2A :1612), with the same reading.
        let r = row(&o, "C_CFReads");
        assert_eq!(r.2, Outcome::Fail("OBS cur=1 next=2".into()), "{r:?}");
        assert_eq!(r.3, ["sequence-after-failed-test"], "{r:?}");
        // GR and UG: no cell has their sequence of frames, so main answers.
        for test in ["C_GRReads", "C_UGReads"] {
            let r = row(&o, test);
            let newest = target.as_ref().is_some_and(|t| t.bc.major == 29);
            assert!(
                !r.3.contains(&ID) && (newest || not_run(&r.2, "number sequence")),
                "{test}: {r:?}"
            );
        }
    }
}

// Shapes beside the called-Commit() cells: a run that ends between the insert and the Commit() after one began there
// (two runs nested, a codeunit with no OnRun), a run through a codeunit variable or on a row between them, a guarded run
// that fails after its Commit(), a guarded run inside a guarded run, a Commit() in a table trigger an OnRun reaches.
const CALLED_NOT_MEASURED: &str = r#"
codeunit 50872 "P9 Runs Committer" { trigger OnRun() begin Codeunit.Run(Codeunit::"P9 Local Committer"); end; }
codeunit 50873 "P9 No OnRun" { procedure Nothing() begin end; }
codeunit 50874 "P9 Commits Then Fails"
{
    trigger OnRun() var Rows: Codeunit "Rows"; begin NumberSequence.Insert('P9FG', 1, 1); NumberSequence.Next('P9FG'); Rows.Put('FG-B1'); Commit(); Error('run fails'); end;
}
codeunit 50875 "P9 Outer Guarded" { trigger OnRun() begin if Codeunit.Run(Codeunit::"P9 Committer 2") then; end; }
codeunit 50876 "P9 Committer 2"
{
    trigger OnRun() var Rows: Codeunit "Rows"; begin NumberSequence.Insert('P9NG', 1, 1); NumberSequence.Next('P9NG'); Rows.Put('NG-B1'); Commit(); end;
}
table 50877 "P9 Trigger Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() begin Commit(); end;
}
codeunit 50878 "P9 Trigger Inserter" { trigger OnRun() var T: Record "P9 Trigger Row"; begin T.K := 'TT'; T.Insert(true); end; }
codeunit 50880 "P9 Doc Commit" { TableNo = "Row"; trigger OnRun() begin Commit(); end; }
"#;

/// One codeunit per shape beside the cells: a test runs `body`, a test writes and fails, the reader of `P9{cell}`.
fn beside_cell(id: u32, cell: &str, body: &str) -> String {
    format!(
        r#"
codeunit {id} "P9 Beside {cell}"
{{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_Runs() var R: Record "Row"; C: Codeunit "P9 Local Committer"; begin {body} end;
    [Test] procedure B_WritesFails() begin Rows.Put('{cell}-C1'); Error('B deliberate'); end;
    [Test] procedure C_{cell}Reads() begin Error('OBS %1', F.State('P9{cell}')); end;
}}"#
    )
}

#[test]
fn shapes_beside_the_called_commit_cells_keep_mains_refusal_on_every_major() {
    let insert = |cell: &str| {
        format!("NumberSequence.Insert('P9{cell}', 1, 1); NumberSequence.Next('P9{cell}'); Rows.Put('{cell}-B1');")
    };
    let cells = [
        (
            50887,
            "TR",
            format!("{} Codeunit.Run(Codeunit::\"P9 Runs Committer\");", insert("TR")),
        ),
        (
            50888,
            "NO",
            format!("{} Codeunit.Run(Codeunit::\"P9 No OnRun\"); Commit();", insert("NO")),
        ),
        (50889, "VR", format!("{} C.Run();", insert("VR"))),
        (
            50890,
            "RR",
            format!(
                "{} R.K := 'RR-RUN'; Codeunit.Run(Codeunit::\"P9 Doc Commit\", R);",
                insert("RR")
            ),
        ),
        (
            50891,
            "FG",
            "Commit(); if Codeunit.Run(Codeunit::\"P9 Commits Then Fails\") then;".into(),
        ),
        (
            50892,
            "NG",
            "Commit(); if Codeunit.Run(Codeunit::\"P9 Outer Guarded\") then;".into(),
        ),
        (
            50893,
            "TT",
            format!("{} Codeunit.Run(Codeunit::\"P9 Trigger Inserter\");", insert("TT")),
        ),
    ];
    let src = cells
        .iter()
        .map(|(id, cell, body)| beside_cell(*id, cell, body))
        .collect::<String>();
    for target in majors() {
        let o = cells_on(
            &format!("{CALLED_FIXTURE}\n{CALLED_NOT_MEASURED}\n{src}"),
            target.as_ref(),
        );
        // On BC 29 the arms of `sequence-after-failed-test` that corpus PR 1572 pins there answer some of them, as on main.
        let newest = target.as_ref().is_some_and(|t| t.bc.major == 29);
        let served: Vec<&Row> = (cells.iter())
            .map(|(_, cell, _)| row(&o, &format!("C_{cell}Reads")))
            .filter(|r| r.3.contains(&ID) || !(newest || not_run(&r.2, "number sequence")))
            .collect();
        assert!(served.is_empty(), "{target:?}: {served:?}");
    }
}

/// The pages of the TestPage cells (SqTestPageFixture.al page 79585, SqMixedAccessFixture.al page 79523): a card and a list
/// over one table, with no code of their own.
const PAGES: &str = r#"
table 50820 "P9 Desc" { fields { field(1; K; Code[30]) { } field(2; Description; Text[50]) { } } keys { key(PK; K) { Clustered = true; } } }
page 50820 "P9 Desc Card" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } } }
page 50821 "P9 Desc List" { PageType = List; SourceTable = "P9 Desc"; layout { area(Content) { repeater(R) { field(K; Rec.K) { } field(Description; Rec.Description) { } } } } }
codeunit 50822 "P9 Descs"
{
    procedure Put(K: Text) var D: Record "P9 Desc"; begin D.K := CopyStr(K, 1, 30); D.Insert(); end;
    procedure RunCard(K: Text) var D: Record "P9 Desc"; begin D.K := CopyStr(K, 1, 30); D.SetRecFilter(); Page.Run(Page::"P9 Desc Card", D); end;
}
"#;

// Corpus PR 1713 (open), commit f9d58561f (unpushed), SqTestPageAfterCommit.al: TestPages between the earlier test's
// Commit() and the failure keep the sequence. TA card OpenEdit, GoToKey, SetValue, Close; TD card OpenNew; TE card OpenView
// and Close; TF list OpenView, failure by TestField.AssertEquals; TI the pages in a passing test before the failed one;
// TK the failed test's own Commit(), a page edit, a number taken, then an AssertEquals failure; TL Trap and Page.Run;
// TM a card edit between the insert and the Commit().
const PAGE_CELLS: &str = r#"
codeunit 50830 "P9 TA"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPA', 1, 1); NumberSequence.Next('P9TPA'); D.Put('TA-B1'); F.Mixed('TA-X'); Commit(); D.Put('TA-B2'); end;
    [Test] procedure B_CardEditFails() var P: TestPage "P9 Desc Card"; begin D.Put('TA-C1'); P.OpenEdit(); P.GoToKey('TA-B1'); P.Description.SetValue('TAb'); P.Close(); D.Put('TA-C2'); Error('B deliberate'); end;
    [Test] procedure C_TAReads() begin Error('OBS %1', F.State('P9TPA')); end;
}
codeunit 50831 "P9 TD"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPD', 1, 1); NumberSequence.Next('P9TPD'); D.Put('TD-B1'); F.Mixed('TD-X'); Commit(); end;
    [Test] procedure B_CardNewFails() var P: TestPage "P9 Desc Card"; begin D.Put('TD-C1'); P.OpenNew(); P.K.SetValue('TD-P1'); P.Description.SetValue('TDb'); P.Close(); D.Put('TD-C2'); Error('B deliberate'); end;
    [Test] procedure C_TDReads() begin Error('OBS %1', F.State('P9TPD')); end;
}
codeunit 50832 "P9 TE"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPE', 1, 1); NumberSequence.Next('P9TPE'); D.Put('TE-B1'); F.Mixed('TE-X'); Commit(); end;
    [Test] procedure B_CardViewFails() var P: TestPage "P9 Desc Card"; begin D.Put('TE-C1'); P.OpenView(); P.GoToKey('TE-B1'); P.Close(); D.Put('TE-C2'); Error('B deliberate'); end;
    [Test] procedure C_TEReads() begin Error('OBS %1', F.State('P9TPE')); end;
}
codeunit 50833 "P9 TF"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPF', 1, 1); NumberSequence.Next('P9TPF'); D.Put('TF-B1'); F.Mixed('TF-X'); Commit(); end;
    [Test] procedure B_ListAssertFails() var P: TestPage "P9 Desc List"; begin D.Put('TF-C1'); P.OpenView(); P.GoToKey('TF-B1'); P.Description.AssertEquals('TFb'); end;
    [Test] procedure C_TFReads() begin Error('OBS %1', F.State('P9TPF')); end;
}
codeunit 50834 "P9 TI"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPI', 1, 1); NumberSequence.Next('P9TPI'); D.Put('TI-B1'); F.Mixed('TI-X'); Commit(); end;
    [Test] procedure B_PagesPass() var P: TestPage "P9 Desc Card"; L: TestPage "P9 Desc List"; begin D.Put('TI-C1'); P.OpenEdit(); P.GoToKey('TI-B1'); P.Description.SetValue('TIb'); P.Close(); L.OpenView(); L.Close(); end;
    [Test] procedure C_WritesFails() begin D.Put('TI-D1'); Error('C deliberate'); end;
    [Test] procedure D_TIReads() begin Error('OBS %1', F.State('P9TPI')); end;
}
codeunit 50835 "P9 TK"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPK', 1, 1); NumberSequence.Next('P9TPK'); D.Put('TK-B1'); F.Mixed('TK-X'); Commit(); end;
    [Test] procedure B_CommitsPagesTakesFails() var P: TestPage "P9 Desc Card"; L: TestPage "P9 Desc List"; begin D.Put('TK-C1'); Commit(); P.OpenEdit(); P.GoToKey('TK-B1'); P.Description.SetValue('TKb'); P.Close(); NumberSequence.Next('P9TPK'); D.Put('TK-E'); L.OpenView(); L.GoToKey('TK-B1'); L.Description.AssertEquals('TKx'); end;
    [Test] procedure C_TKReads() begin Error('OBS %1', F.State('P9TPK')); end;
}
codeunit 50836 "P9 TL"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9TPL', 1, 1); NumberSequence.Next('P9TPL'); D.Put('TL-B1'); F.Mixed('TL-X'); Commit(); end;
    [Test] procedure B_TrapRunFails() var P: TestPage "P9 Desc Card"; begin D.Put('TL-C1'); P.Trap(); D.RunCard('TL-B1'); P.Description.SetValue('TLb'); P.Close(); D.Put('TL-C2'); Error('B deliberate'); end;
    [Test] procedure C_TLReads() begin Error('OBS %1', F.State('P9TPL')); end;
}
codeunit 50837 "P9 TM"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsEditsCommits() var P: TestPage "P9 Desc Card"; begin NumberSequence.Insert('P9TPM', 1, 1); NumberSequence.Next('P9TPM'); D.Put('TM-B1'); P.OpenEdit(); P.GoToKey('TM-B1'); P.Description.SetValue('TMa'); P.Close(); Commit(); D.Put('TM-B2'); end;
    [Test] procedure B_WritesFails() begin D.Put('TM-C1'); Error('B deliberate'); end;
    [Test] procedure C_TMReads() begin Error('OBS %1', F.State('P9TPM')); end;
}
"#;

#[test]
fn the_testpages_of_the_cells_keep_the_sequence_on_every_major() {
    for target in majors() {
        let o = cells_on(&format!("{PAGES}\n{PAGE_CELLS}"), target.as_ref());
        for test in [
            "C_TAReads",
            "C_TDReads",
            "C_TEReads",
            "C_TFReads",
            "D_TIReads",
            "C_TLReads",
            "C_TMReads",
        ] {
            flagged(&o, test, "OBS cur=1 next=2");
        }
        flagged(&o, "C_TKReads", "OBS cur=2 next=3");
    }
}

// Page shapes no cell measures keep main's refusal: a ListPart opened as a TestPage (137140 opens a subform), an action
// invoked, a TestPage Next, Run of a Page variable (EG and TL name the page by id), a page trigger that writes, a page trigger that commits, a failure raised in a page trigger
// (OnValidate from SetValue), and between the insert and the Commit() a card OpenView or a list page edit (TM edits a
// card).
const PAGE_NOT_MEASURED: &str = r#"
page 50823 "P9 Desc Part" { PageType = ListPart; SourceTable = "P9 Desc"; layout { area(Content) { repeater(R) { field(K; Rec.K) { } } } } }
page 50824 "P9 Desc Act" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } } } actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } } }
page 50825 "P9 Desc Writes" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } } } trigger OnOpenPage() var R: Record "Row"; begin R.K := 'PAGE-W'; R.Insert(); end; }
page 50826 "P9 Desc Commits" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } } } trigger OnOpenPage() begin Commit(); end; }
page 50827 "P9 Desc Raises" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { trigger OnValidate() begin Error('page says no'); end; } } } }
codeunit 50840 "P9 Part"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NPA', 1, 1); NumberSequence.Next('P9NPA'); D.Put('NPA-B1'); F.Mixed('NPA-X'); Commit(); end;
    [Test] procedure B_PartFails() var P: TestPage "P9 Desc Part"; begin D.Put('NPA-C1'); P.OpenView(); P.Close(); D.Put('NPA-C2'); Error('B deliberate'); end;
    [Test] procedure C_NPAReads() begin Error('OBS %1', F.State('P9NPA')); end;
}
codeunit 50841 "P9 Action"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NAC', 1, 1); NumberSequence.Next('P9NAC'); D.Put('NAC-B1'); F.Mixed('NAC-X'); Commit(); end;
    [Test] procedure B_ActionFails() var P: TestPage "P9 Desc Act"; begin D.Put('NAC-C1'); P.OpenEdit(); P.Act.Invoke(); P.Close(); D.Put('NAC-C2'); Error('B deliberate'); end;
    [Test] procedure C_NACReads() begin Error('OBS %1', F.State('P9NAC')); end;
}
codeunit 50842 "P9 Next"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NNX', 1, 1); NumberSequence.Next('P9NNX'); D.Put('NNX-B1'); F.Mixed('NNX-X'); Commit(); end;
    [Test] procedure B_NextFails() var L: TestPage "P9 Desc List"; begin D.Put('NNX-C1'); L.OpenView(); if L.Next() then; L.Close(); D.Put('NNX-C2'); Error('B deliberate'); end;
    [Test] procedure C_NNXReads() begin Error('OBS %1', F.State('P9NNX')); end;
}
codeunit 50843 "P9 Trigger Writes"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NTW', 1, 1); NumberSequence.Next('P9NTW'); D.Put('NTW-B1'); F.Mixed('NTW-X'); Commit(); end;
    [Test] procedure B_WritingPageFails() var P: TestPage "P9 Desc Writes"; begin D.Put('NTW-C1'); P.OpenView(); P.Close(); D.Put('NTW-C2'); Error('B deliberate'); end;
    [Test] procedure C_NTWReads() begin Error('OBS %1', F.State('P9NTW')); end;
}
codeunit 50844 "P9 Trigger Commits"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NTC', 1, 1); NumberSequence.Next('P9NTC'); D.Put('NTC-B1'); F.Mixed('NTC-X'); Commit(); end;
    [Test] procedure B_CommittingPageFails() var P: TestPage "P9 Desc Commits"; begin D.Put('NTC-C1'); P.OpenView(); P.Close(); D.Put('NTC-C2'); Error('B deliberate'); end;
    [Test] procedure C_NTCReads() begin Error('OBS %1', F.State('P9NTC')); end;
}
codeunit 50845 "P9 Trigger Raises"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NTR', 1, 1); NumberSequence.Next('P9NTR'); D.Put('NTR-B1'); F.Mixed('NTR-X'); Commit(); end;
    [Test] procedure B_PageRaises() var P: TestPage "P9 Desc Raises"; begin D.Put('NTR-C1'); P.OpenEdit(); P.GoToKey('NTR-B1'); P.Description.SetValue('x'); end;
    [Test] procedure C_NTRReads() begin Error('OBS %1', F.State('P9NTR')); end;
}
codeunit 50848 "P9 Page Variable"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9NPV', 1, 1); NumberSequence.Next('P9NPV'); D.Put('NPV-B1'); F.Mixed('NPV-X'); Commit(); end;
    [Test] [HandlerFunctions('CardClose')] procedure B_PageVariableFails() var P: Page "P9 Desc Card"; begin D.Put('NPV-C1'); P.Run(); D.Put('NPV-C2'); Error('B deliberate'); end;
    [Test] procedure C_NPVReads() begin Error('OBS %1', F.State('P9NPV')); end;
    [PageHandler] procedure CardClose(var P: TestPage "P9 Desc Card") begin P.Close(); end;
}
codeunit 50846 "P9 Stretch View"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsViewsCommits() var P: TestPage "P9 Desc Card"; begin NumberSequence.Insert('P9NSV', 1, 1); NumberSequence.Next('P9NSV'); D.Put('NSV-B1'); P.OpenView(); P.Close(); Commit(); end;
    [Test] procedure B_WritesFails() begin D.Put('NSV-C1'); Error('B deliberate'); end;
    [Test] procedure C_NSVReads() begin Error('OBS %1', F.State('P9NSV')); end;
}
codeunit 50847 "P9 Stretch List"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsEditsCommits() var L: TestPage "P9 Desc List"; begin NumberSequence.Insert('P9NSL', 1, 1); NumberSequence.Next('P9NSL'); D.Put('NSL-B1'); L.OpenEdit(); L.GoToKey('NSL-B1'); L.Description.SetValue('x'); L.Close(); Commit(); end;
    [Test] procedure B_WritesFails() begin D.Put('NSL-C1'); Error('B deliberate'); end;
    [Test] procedure C_NSLReads() begin Error('OBS %1', F.State('P9NSL')); end;
}
"#;

#[test]
fn page_shapes_the_cells_do_not_measure_keep_mains_refusal() {
    let o = cells_on(&format!("{PAGES}\n{PAGE_NOT_MEASURED}"), None);
    let served = [
        "C_NPAReads",
        "C_NACReads",
        "C_NNXReads",
        "C_NPVReads",
        "C_NTWReads",
        "C_NTCReads",
        "C_NTRReads",
        "C_NSVReads",
        "C_NSLReads",
    ]
    .into_iter()
    .filter(|test| {
        let r = row(&o, test);
        !not_run(&r.2, "number sequence") || r.3.contains(&ID)
    })
    .collect::<Vec<_>>();
    assert!(served.is_empty(), "served: {served:?}\n{o:?}");
}

// Review round 2 (neighbor app 9473-seq-committed-before-failure-review-r2): code beside the test body's own procedures,
// which no cell has (al-vm `sequence_start/side_code.rs`), and page method and page type pairs no cell makes.
const SIDE_CODE: &str = r#"
table 50850 "P9 Commit Desc" { fields { field(1; K; Code[30]) { } field(2; Description; Text[50]) { trigger OnValidate() begin Commit(); end; } } keys { key(PK; K) { Clustered = true; } } }
page 50850 "P9 Commit Desc Card" { PageType = Card; SourceTable = "P9 Commit Desc"; layout { area(Content) { field(K; Rec.K) { } field(Description; Rec.Description) { } } } }
page 50851 "P9 Reading Card" { PageType = Card; SourceTable = "P9 Desc"; layout { area(Content) { field(K; Rec.K) { } } } trigger OnOpenPage() var R: Record "P9 Desc"; begin if R.FindFirst() then; end; }
codeunit 50850 "P9 Side Fx"
{
    procedure PutCommitDesc(K: Text) var D: Record "P9 Commit Desc"; begin D.K := CopyStr(K, 1, 30); D.Insert(); end;
    procedure Nothing() begin end;
    procedure RunList() begin Page.Run(Page::"P9 Desc List"); end;
}
codeunit 50851 "P9 Read Trigger"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9SRT', 1, 1); NumberSequence.Next('P9SRT'); D.Put('SRT-B1'); F.Mixed('SRT-X'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "P9 Reading Card"; begin D.Put('SRT-C1'); P.OpenView(); P.Close(); D.Put('SRT-C2'); Error('B deliberate'); end;
    [Test] procedure C_SRTReads() begin Error('OBS %1', F.State('P9SRT')); end;
}
codeunit 50852 "P9 Table Trigger"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read"; S: Codeunit "P9 Side Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9STT', 1, 1); NumberSequence.Next('P9STT'); D.Put('STT-B1'); F.Mixed('STT-X'); S.PutCommitDesc('STT-R'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "P9 Commit Desc Card"; begin D.Put('STT-C1'); P.OpenEdit(); P.GoToKey('STT-R'); P.Description.SetValue('x'); P.Close(); D.Put('STT-C2'); Error('B deliberate'); end;
    [Test] procedure C_STTReads() begin Error('OBS %1', F.State('P9STT')); end;
}
codeunit 50853 "P9 Message Handler"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9SMH', 1, 1); NumberSequence.Next('P9SMH'); D.Put('SMH-B1'); F.Mixed('SMH-X'); Commit(); end;
    [Test] [HandlerFunctions('OnMessage')] procedure B_Fails() begin D.Put('SMH-C1'); Message('m'); D.Put('SMH-C2'); Error('B deliberate'); end;
    [Test] procedure C_SMHReads() begin Error('OBS %1', F.State('P9SMH')); end;
    [MessageHandler] procedure OnMessage(Msg: Text[1024]) begin end;
}
codeunit 50854 "P9 Page Handler Calls"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read"; S: Codeunit "P9 Side Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9SPH', 1, 1); NumberSequence.Next('P9SPH'); D.Put('SPH-B1'); F.Mixed('SPH-X'); Commit(); end;
    [Test] [HandlerFunctions('CallClose')] procedure B_Fails() begin D.Put('SPH-C1'); D.RunCard('SPH-B1'); D.Put('SPH-C2'); Error('B deliberate'); end;
    [Test] procedure C_SPHReads() begin Error('OBS %1', F.State('P9SPH')); end;
    [PageHandler] procedure CallClose(var P: TestPage "P9 Desc Card") begin S.Nothing(); P.Close(); end;
}
codeunit 50855 "P9 List Trap"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read"; S: Codeunit "P9 Side Fx";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9SLT', 1, 1); NumberSequence.Next('P9SLT'); D.Put('SLT-B1'); F.Mixed('SLT-X'); Commit(); end;
    [Test] procedure B_Fails() var L: TestPage "P9 Desc List"; begin D.Put('SLT-C1'); L.Trap(); S.RunList(); L.Close(); D.Put('SLT-C2'); Error('B deliberate'); end;
    [Test] procedure C_SLTReads() begin Error('OBS %1', F.State('P9SLT')); end;
}
codeunit 50856 "P9 Card Assert"
{
    Subtype = Test;
    var D: Codeunit "P9 Descs"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9SCA', 1, 1); NumberSequence.Next('P9SCA'); D.Put('SCA-B1'); F.Mixed('SCA-X'); Commit(); end;
    [Test] procedure B_Fails() var P: TestPage "P9 Desc Card"; begin D.Put('SCA-C1'); P.OpenView(); P.GoToKey('SCA-B1'); P.Description.AssertEquals('nope'); end;
    [Test] procedure C_SCAReads() begin Error('OBS %1', F.State('P9SCA')); end;
}
"#;

#[test]
fn code_beside_the_bodys_procedures_and_unmeasured_page_pairs_keep_mains_refusal() {
    let o = cells_on(&format!("{PAGES}\n{SIDE_CODE}"), None);
    let served = [
        "C_SRTReads",
        "C_STTReads",
        "C_SMHReads",
        "C_SPHReads",
        "C_SLTReads",
        "C_SCAReads",
    ]
    .into_iter()
    .filter(|test| {
        let r = row(&o, test);
        !not_run(&r.2, "number sequence") || r.3.contains(&ID)
    })
    .collect::<Vec<_>>();
    assert!(served.is_empty(), "served: {served:?}\n{o:?}");
}

/// The cells' tests: an earlier test inserts, writes and commits, the next one writes and fails, the last one reads.
const BETWEEN_TESTS_CELL: &str = r#"
codeunit 50830 "P9 BT"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9BT', 1, 1); NumberSequence.Next('P9BT'); F.Mixed('BT-B1'); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('BT-C1'); Error('B deliberate'); end;
    [Test] procedure C_BTReads() begin Error('OBS %1', F.State('P9BT')); end;
}
"#;

// Review round 3 of al-runner PR 9722, H1: the runner runs codeunits 130301, 130302 and 132553 between the tests when they
// exist (runner_reset.rs). No cell has code of them: the cells load the probe's objects and, under the corpus apps,
// Permissions Mock. A stand-in that writes and commits (Y4), one that only reads (Y5) and one with an empty OnRun (Y6)
// keep main's refusal. Written from the runner's behavior (runner_reset.rs), not from Microsoft's source.
#[test]
fn code_the_runner_runs_between_the_tests_keeps_mains_refusal() {
    let stand_ins = [
        (
            "Y4",
            r#"codeunit 130301 "Reset State Before Test Run" { trigger OnRun() var C: Record "Counter"; begin C.Note := 'Y4'; C.Insert(); Commit(); end; }"#,
        ),
        (
            "Y5",
            r#"codeunit 130302 "Set State Test Run" { trigger OnRun() var R: Record "Row"; begin if R.Get('Y5') then; end; }"#,
        ),
        (
            "Y6",
            r#"codeunit 132553 "Block Changes to System Tables" { trigger OnRun() begin end; }"#,
        ),
    ];
    for major in [27, 28] {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(major, 5));
        flagged(
            &cells_on(BETWEEN_TESTS_CELL, Some(&target)),
            "C_BTReads",
            "OBS cur=1 next=2",
        );
    }
    for (shape, stand_in) in stand_ins {
        for major in [27, 28] {
            let target = al_version::Target::for_bc(al_version::BcVersion::new(major, 5));
            let o = cells_on(&format!("{BETWEEN_TESTS_CELL}\n{stand_in}"), Some(&target));
            let r = row(&o, "C_BTReads");
            assert!(
                not_run(&r.2, "number sequence") && !r.3.contains(&ID),
                "{shape} on BC {major}: {r:?}\n{o:?}"
            );
        }
    }
}

// Codeunit 131006 of Microsoft's Permissions Mock app, which the runner runs around each test when it is installed
// (runner_reset.rs; TestRunnerMgt.Codeunit.al:104-105). The cells TA-TM, UA-UD, EA-EG and CA-CR read the same with
// Permissions Mock installed on a local BC of each supported major under runners 130450 and 61301 (corpus PR 1713, probe
// re-run of 2026-11-30 at 73d16905c). Its frames do not count; the same codeunit in a dependency app of another id does.
#[test]
fn the_permissions_mock_app_between_the_tests_keeps_the_sequence_and_another_app_does_not() {
    let mock = |id: &str| {
        al_sema::workspace::AppSource {
        id: id.into(),
        name: "Permissions Mock".into(),
        dependencies: vec![],
        files: vec![(
            "mock.al".into(),
            r#"codeunit 131006 "Permissions Mock" { SingleInstance = true; trigger OnRun() var Started: Boolean; begin Started := not Started; end; }"#.into(),
        )],
    }
    };
    let src = format!("{FIXTURE}\n{BETWEEN_TESTS_CELL}");
    for major in [27, 28] {
        let target = al_version::Target::for_bc(al_version::BcVersion::new(major, 5));
        let run = |id: &str| {
            let deps = vec![(mock(id), al_sema::AppKind::Dependency)];
            results_with(&src, deps, TestIsolation::Codeunit, Some(&target))
        };
        flagged(
            &run(al_builtins::moduleinfo::PERMISSIONS_MOCK_APP_ID),
            "C_BTReads",
            "OBS cur=1 next=2",
        );
        let o = run("6d1f3c20-1a2b-4c3d-9e8f-947300000099");
        let r = row(&o, "C_BTReads");
        assert!(
            not_run(&r.2, "number sequence") && !r.3.contains(&ID),
            "BC {major}: {r:?}\n{o:?}"
        );
    }
}

/// Procedure chains and a `Codeunit.Run` into a chain, ending in the Commit() after the insert: `P9 Chain` calls itself
/// down `Levels` times, then commits.
const CHAINS: &str = r#"
codeunit 50894 "P9 Chain"
{
    procedure Down(Levels: Integer) begin if Levels = 0 then Commit() else Down(Levels - 1); end;
}
codeunit 50895 "P9 Chain Run" { trigger OnRun() var C: Codeunit "P9 Chain"; begin C.Down(2); end; }
codeunit 50896 "P9 Chain Run Deeper" { trigger OnRun() var C: Codeunit "P9 Chain"; begin C.Down(3); end; }
codeunit 50902 "P9 Run Commit" { trigger OnRun() begin Commit(); end; }
codeunit 50903 "P9 Run Down 0" { trigger OnRun() var C: Codeunit "P9 Chain"; begin C.Down(0); end; }
codeunit 50907 "P9 Run Down 1" { trigger OnRun() var C: Codeunit "P9 Chain"; begin C.Down(1); end; }
codeunit 50908 "P9 Run Down 4" { trigger OnRun() var C: Codeunit "P9 Chain"; begin C.Down(4); end; }
"#;

/// Frames that are no procedure and no codeunit OnRun, open at the Commit() and entered before the insert: a table's OnInsert
/// trigger (TG1) and a MessageHandler (HG1) each take the sequence, write a Record and commit.
const SIDE_FRAMES: &str = r#"
table 50911 "P9 Seq Trigger Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() var Rows: Codeunit "Rows"; begin NumberSequence.Insert('P9TG1', 1, 1); NumberSequence.Next('P9TG1'); Rows.Put('TG1-B1'); Commit(); end;
}
codeunit 50912 "P9 Depth TG1"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_Inserts() var T: Record "P9 Seq Trigger Row"; begin T.K := 'TG1'; T.Insert(true); Rows.Put('TG1-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('TG1-C1'); Error('B deliberate'); end;
    [Test] procedure C_TG1Reads() begin Error('OBS %1', F.State('P9TG1')); end;
}
codeunit 50913 "P9 Depth HG1"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] [HandlerFunctions('InsertAndCommit')] procedure A_Inserts() begin Message('go'); Rows.Put('HG1-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('HG1-C1'); Error('B deliberate'); end;
    [Test] procedure C_HG1Reads() begin Error('OBS %1', F.State('P9HG1')); end;
    [MessageHandler] procedure InsertAndCommit(Msg: Text[1024]) begin NumberSequence.Insert('P9HG1', 1, 1); NumberSequence.Next('P9HG1'); Rows.Put('HG1-B1'); Commit(); end;
}
"#;

/// A Card page whose OnOpenPage takes the sequence, writes a Record and commits (PG1), opened by a test.
const PAGE_FRAME: &str = r#"
page 50914 "P9 Seq Card"
{
    PageType = Card;
    SourceTable = "Row";
    layout { area(Content) { field(K; Rec.K) { } } }
    trigger OnOpenPage() var Rows: Codeunit "Rows"; begin NumberSequence.Insert('P9PG1', 1, 1); NumberSequence.Next('P9PG1'); Rows.Put('PG1-B1'); Commit(); end;
}
codeunit 50915 "P9 Depth PG1"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_Opens() var TP: TestPage "P9 Seq Card"; begin TP.OpenView(); TP.Close(); Rows.Put('PG1-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('PG1-C1'); Error('B deliberate'); end;
    [Test] procedure C_PG1Reads() begin Error('OBS %1', F.State('P9PG1')); end;
}
"#;

/// One codeunit per chain: a test inserts, writes and runs `call`, a test writes and fails, the reader of `P9{cell}`.
fn chain_cell(id: u32, cell: &str, call: &str) -> String {
    format!(
        r#"
codeunit {id} "P9 Depth {cell}"
{{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read"; C: Codeunit "P9 Chain";
    [Test] procedure A_Inserts() begin NumberSequence.Insert('P9{cell}', 1, 1); NumberSequence.Next('P9{cell}'); Rows.Put('{cell}-B1'); {call}; Rows.Put('{cell}-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('{cell}-C1'); Error('B deliberate'); end;
    [Test] procedure C_{cell}Reads() begin Error('OBS %1', F.State('P9{cell}')); end;
}}"#
    )
}

// The frames on the call stack at the Commit(), the test method's own first, each a procedure P or the OnRun of a
// Codeunit.Run R, are a whole sequence the cells measure (SqCalledCommit.al CC :174 PPPP, CD :248 PPPRPPP): three procedure
// calls below the body (as CC) keep the sequence. Four, five or six procedure calls below the body (D6: depth 7 with no run
// frame), a Codeunit.Run whose OnRun calls down to four or five frames below the body, a Codeunit.Run whose OnRun commits
// (U1: PR, as CA has PP), a Codeunit.Run into one procedure that commits (R2: PRP), a Codeunit.Run from the body into a
// chain of two (R3: PRPP, where CL is PPRP and CR is PPPR) and one into a chain of five (R7: PRPPPPP, where CD is PPPRPPP)
// are sequences no cell has: main's answer. So are a Commit() in a table OnInsert trigger (TG1) and in a MessageHandler (HG1)
// that took the sequence themselves, and in the OnOpenPage of a Card page (PG1): the body's frame and a trigger, handler or
// page frame, which the cells never have. (TG1 stays refused by the Record write count too: a write inside a table call
// counts when the outermost call ends.)
#[test]
fn a_commit_deeper_than_the_cells_measure_keeps_mains_refusal_on_every_major() {
    let cells = [
        (50897, "D3", "C.Down(2)"),
        (50898, "D4", "C.Down(3)"),
        (50899, "D5", "C.Down(4)"),
        (50900, "R4", "Codeunit.Run(Codeunit::\"P9 Chain Run\")"),
        (50901, "R5", "Codeunit.Run(Codeunit::\"P9 Chain Run Deeper\")"),
        (50904, "D6", "C.Down(5)"),
        (50905, "U1", "Codeunit.Run(Codeunit::\"P9 Run Commit\")"),
        (50906, "R2", "Codeunit.Run(Codeunit::\"P9 Run Down 0\")"),
        (50909, "R3", "Codeunit.Run(Codeunit::\"P9 Run Down 1\")"),
        (50910, "R7", "Codeunit.Run(Codeunit::\"P9 Run Down 4\")"),
    ];
    let src = cells
        .iter()
        .map(|(id, cell, call)| chain_cell(*id, cell, call))
        .collect::<String>();
    for target in majors() {
        let o = cells_on(
            &format!("{CHAINS}\n{SIDE_FRAMES}\n{PAGE_FRAME}\n{src}"),
            target.as_ref(),
        );
        kept(&o, "C_D3Reads", "OBS cur=1 next=2", target.as_ref());
        let newest = target.as_ref().is_some_and(|t| t.bc.major == 29);
        let served: Vec<&Row> = [
            "D4", "D5", "R4", "R5", "D6", "U1", "R2", "R3", "R7", "TG1", "HG1", "PG1",
        ]
        .iter()
        .map(|cell| row(&o, &format!("C_{cell}Reads")))
        .filter(|r| r.3.contains(&ID) || !(newest || not_run(&r.2, "number sequence")))
        .collect();
        assert!(served.is_empty(), "{target:?}: {served:?}");
    }
}

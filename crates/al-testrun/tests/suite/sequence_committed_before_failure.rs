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

// The code the cells run between the tests: codeunit 131006 of Microsoft's Permissions Mock app (a dependency of the corpus
// apps, tests/al-language/app.json:59-60), which the runner runs around each test (runner_reset.rs). Its frames do not
// count; the same codeunit in a dependency app of another id does.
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

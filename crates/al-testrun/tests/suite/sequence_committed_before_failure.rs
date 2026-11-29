//! A number sequence that an AL Commit() kept after a Record write that followed its insert, in the same test method body,
//! stays for the later tests of the codeunit after a failed test, under al-runner's own runner with TestIsolation =
//! Codeunit, whether the failure is trusted or not. The cells copy corpus PR 1647 (open), tests/al-language-isolation-
//! probe/src/SqMixedAccess.al MA, and the local corpus branch probe-numberseq-earlier-commit-9473, SqEarlierCommit.al EA-EF,
//! measured on BC 27.5, 28.5 and 29.0 under runners 130450 and 61301. Until a corpus bump pins them, a test that reads
//! such a sequence is a flagged pass; every other shape keeps main's answer.

use super::runner_isolation::{not_run, results_on};
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;

const ID: &str = "sequence-committed-before-failure";

type Row = (u32, String, Outcome, Vec<&'static str>);

/// The reading of a sequence, its current value and the next number; the stretch the cells make it in: a Record write,
/// a temporary Record (which no cell of `sequence-after-failed-test` measures), then the AL Commit().
const FIXTURE: &str = r#"
codeunit 50795 "P9 Read"
{
    procedure Of(Name: Text): Text
    begin
        if not NumberSequence.Exists(Name) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(Name), NumberSequence.Next(Name)));
    end;

    procedure Mixed(Row: Text)
    var
        Rows: Codeunit "Rows";
        T: Record "Row" temporary;
    begin
        Rows.Put(Row);
        T.K := 'TEMP';
        T.Insert();
    end;
}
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

// EC (SqEarlierCommit.al): an earlier test inserts, writes a Record, a temporary Record, Commit(); the next test writes
// and fails; the sequence stays and its number is not taken back. EA: a failed test before the insert does not change it.
// MA (SqMixedAccess.al): the insert, the stretch and the Commit() in the failed test itself.
const KEPT: &str = r#"
codeunit 50796 "P9 EC"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9EC', 1, 1); NumberSequence.Next('P9EC'); F.Mixed('EC-B1'); Commit(); Rows.Put('EC-B2'); end;
    [Test] procedure B_WritesFails() begin Rows.Put('EC-C1'); Error('B deliberate'); end;
    [Test] procedure C_ECReads() begin Error('OBS %1', F.Of('P9EC')); end;
}
codeunit 50797 "P9 EA"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_WritesFails() begin Rows.Put('EA-A1'); Error('A deliberate'); end;
    [Test] procedure B_InsertsCommits() begin NumberSequence.Insert('P9EA', 1, 1); NumberSequence.Next('P9EA'); F.Mixed('EA-B1'); Commit(); end;
    [Test] procedure C_CommitsTakesFails() begin Rows.Put('EA-C1'); Commit(); NumberSequence.Next('P9EA'); Rows.Put('EA-C2'); Error('C deliberate'); end;
    [Test] procedure D_EAReads() begin Error('OBS %1', F.Of('P9EA')); end;
}
codeunit 50798 "P9 MA"
{
    Subtype = Test;
    var F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommitsFails() begin NumberSequence.Insert('P9MA', 1, 1); NumberSequence.Next('P9MA'); F.Mixed('MA-B1'); Commit(); Error('A deliberate'); end;
    [Test] procedure B_MAReads() begin Error('OBS %1', F.Of('P9MA')); end;
}
"#;

#[test]
fn a_commit_after_a_record_write_in_the_body_of_the_insert_keeps_the_sequence_on_every_major() {
    for target in majors() {
        let o = cells_on(KEPT, target.as_ref());
        flagged(&o, "C_ECReads", "OBS cur=1 next=2");
        flagged(&o, "D_EAReads", "OBS cur=2 next=3");
        flagged(&o, "B_MAReads", "OBS cur=1 next=2");
    }
}

// EC with a failure that is not trusted: the test before it was refused while it ran and wrote the table it reads. Kept
// by a Commit() is BC's answer whether that test fails or passes there.
const UNTRUSTED: &str = r#"
codeunit 50799 "P9 Untrusted"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9UT', 1, 1); NumberSequence.Next('P9UT'); F.Mixed('UT-B1'); Commit(); end;
    [Test] procedure B_RefusedMidRun() begin Sleep(-1); Rows.Put('UT-X'); end;
    [Test] procedure C_ReadsFails() begin if Rows.Has('UT-X') then; Error('C deliberate'); end;
    [Test] procedure D_UTReads() begin Error('OBS %1', F.Of('P9UT')); end;
}
"#;

#[test]
fn an_untrusted_failure_keeps_a_sequence_a_commit_kept() {
    let o = cells_on(UNTRUSTED, None);
    assert!(not_run(&row(&o, "C_ReadsFails").2, "not trusted"), "{o:?}");
    flagged(&o, "D_UTReads", "OBS cur=1 next=2");
}

// Shapes the cells do not measure keep main's refusal: no Record write between the insert and the Commit() (only a
// temporary Record), and a Page call after the insert.
const NOT_MEASURED: &str = r#"
page 50795 "P9 Page" { PageType = Card; }
codeunit 50800 "P9 No Write"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() var T: Record "Row" temporary; begin Rows.Put('NW-B0'); NumberSequence.Insert('P9NW', 1, 1); T.K := 'TEMP'; T.Insert(); Commit(); end;
    [Test] procedure B_WritesFails() begin Rows.Put('NW-C1'); Error('B deliberate'); end;
    [Test] procedure C_NWReads() begin Error('OBS %1', F.Of('P9NW')); end;
}
codeunit 50801 "P9 Page After"
{
    Subtype = Test;
    var Rows: Codeunit "Rows"; F: Codeunit "P9 Read";
    [Test] procedure A_InsertsCommits() begin NumberSequence.Insert('P9PA', 1, 1); F.Mixed('PA-B1'); Commit(); end;
    [Test] procedure B_PageFails() var P: Page "P9 Page"; begin Rows.Put('PA-C1'); P.Run(); Error('B deliberate'); end;
    [Test] procedure C_PAReads() begin Error('OBS %1', F.Of('P9PA')); end;
}
"#;

#[test]
fn a_commit_without_a_record_write_after_the_insert_or_a_page_call_after_it_keeps_mains_refusal() {
    let o = cells_on(NOT_MEASURED, None);
    for test in ["C_NWReads", "C_PAReads"] {
        let r = row(&o, test);
        assert!(not_run(&r.2, "number sequence"), "{test}: {o:?}");
        assert!(!r.3.contains(&ID), "{test}: {r:?}");
    }
}

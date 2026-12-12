//! A step that needs the `Rec` of a page without a source table is refused naming the page, not a panic that takes the rest of the
//! test codeunit down (al-runner issue 6924). The text holds no Rust file or line, so it is the same on every build.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50900 "SR Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
page 50901 "SR Fact"
{
    PageType = CardPart; UsageCategory = None;
    layout { area(Content) { field(NoteCtl; Note) { ApplicationArea = All; } } }
    var Note: Text[30];
    procedure Bump() begin Note := 'x'; CurrPage.Update(false); end;
}
page 50902 "SR Host"
{
    PageType = Card; SourceTable = "SR Row"; UsageCategory = None;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } area(FactBoxes) { part(Fact; "SR Fact") { ApplicationArea = All; } } }
    actions { area(Processing) { action(CallPart) { ApplicationArea = All; trigger OnAction() begin CurrPage.Fact.Page.Bump(); end; } } }
}
codeunit 50903 T
{
    Subtype = Test;
    [Test]
    procedure PartUpdateInHostAction()
    var Host: TestPage "SR Host"; Row: Record "SR Row";
    begin
        Row.Id := 1; Row.Insert(); Host.OpenEdit(); Host.CallPart.Invoke();
    end;

    [Test]
    procedure AfterIt()
    begin
    end;
}
"#;

/// Main's own rule for a sourceless part's Update (`no_source_part_own_update`, al-runner issue 10340) answers this shape with
/// its own refusal text. The runner reports a panic as `NotRun` too ("runtime panic (bug)"), so the test pins that the refusal is
/// no panic, and that the test after it in the codeunit still runs and passes.
#[test]
fn part_update_of_a_sourceless_part_is_refused_not_a_panic() {
    let got: Vec<_> = outcomes_in(SRC, "T").into_iter().map(|(_, o)| o).collect();
    assert!(
        matches!(got.as_slice(), [Outcome::NotRun(r), Outcome::Pass] if !r.contains("runtime panic")),
        "{got:?}"
    );
}

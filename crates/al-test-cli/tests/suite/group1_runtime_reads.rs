//! Pages, reports and XmlPorts that read rows with a filter group 1 set another variable changed (al-vm
//! `pages/open/group1_open.rs`; assumption `group-one-filter-forms-other-variable`, corpus PR 2583).

use al_testkit::outcomes_alone_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 60000 "G1C Row" { fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } } keys { key(PK; Id) { } } }

page 60004 "G1C CardF"
{
    PageType = Card;
    SourceTable = "G1C Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

codeunit 60100 "G1C Tests"
{
    Subtype = Test;

    local procedure Seed()
    var R: Record "G1C Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I; R.Flag := I = 2; R.Insert();
        end;
        Commit();
    end;

    local procedure Flag()
    var R: Record "G1C Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag, true); R.FilterGroup(0);
    end;

    local procedure Unflag()
    var R: Record "G1C Row";
    begin
        R.FilterGroup(1); R.SetRange(Flag); R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('H')]
    procedure BlankAfterAnotherVariableTookItBack()
    var V: Page "G1C CardF";
    begin
        Seed(); Flag(); Unflag(); V.RunModal();
    end;

    [Test] [HandlerFunctions('H')]
    procedure BlankAfterTheSameVariableTookItBack()
    var V: Page "G1C CardF"; R: Record "G1C Row";
    begin
        Seed();
        R.FilterGroup(1); R.SetRange(Flag, true); R.SetRange(Flag); R.FilterGroup(0);
        V.RunModal();
    end;

    [Test] [HandlerFunctions('H')]
    procedure StoredRowAfterAnotherVariableTookItBack()
    var V: Page "G1C CardF"; R: Record "G1C Row";
    begin
        Seed(); Flag(); Unflag(); R.Get(2); V.SetRecord(R); V.RunModal();
    end;

    [ModalPageHandler]
    procedure H(var P: TestPage "G1C CardF")
    begin
    end;
}
"#;

#[test]
fn an_on_find_record_page_opened_blank_over_another_variable_s_set_is_not_served() {
    let outcomes = outcomes_alone_in(SRC, "G1C Tests");
    for (name, outcome) in &outcomes {
        match name.as_str() {
            "BlankAfterAnotherVariableTookItBack" => assert!(
                matches!(outcome, Outcome::NotRun(why) if why.contains("filter group 1")),
                "{name}: {outcome:?}"
            ),
            _ => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
    assert_eq!(outcomes.len(), 3);
}

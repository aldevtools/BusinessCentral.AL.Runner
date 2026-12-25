//! A Card given a record whose OnOpenPage moves Rec (al-runner issue 11561, assumption
//! `card-opens-on-handed-record`; BC 28.5, corpus PR 2701). Over a temporary source Run keeps OnOpenPage's row.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 61950 "HCR Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 61951 "HCR Temp" {
    PageType = Card; SourceTable = "HCR Row"; SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() var i: Integer; begin
        if Rec.IsEmpty() then for i := 1 to 3 do begin Rec.Id := i; Rec.Insert(); end;
    end;
}
page 61952 "HCR Stored" {
    PageType = Card; SourceTable = "HCR Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
}
page 61954 "HCR Moving" {
    PageType = Card; SourceTable = "HCR Row"; SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() var i: Integer; begin
        if Rec.IsEmpty() then for i := 1 to 3 do begin Rec.Id := i; Rec.Insert(); end;
        Rec.FindLast();
    end;
}
codeunit 61953 "HCR Tests" {
    Subtype = Test;
    var Expected: Text;
    local procedure Seed() var Row: Record "HCR Row"; i: Integer; begin
        for i := 1 to 3 do begin Row.Id := i; Row.Insert(); end;
    end;
    [Test] [HandlerFunctions('MT')] procedure TempRunModal()
    var P: Page "HCR Temp"; Row: Record "HCR Row";
    begin Expected := '1'; Row.Id := 1; P.SetRecord(Row); P.RunModal(); end;
    [Test] [HandlerFunctions('RT')] procedure TempRun()
    var P: Page "HCR Temp"; Row: Record "HCR Row";
    begin Expected := '3'; Row.Id := 1; P.SetRecord(Row); P.Run(); end;
    [Test] [HandlerFunctions('RS')] procedure StoredRun()
    var P: Page "HCR Stored"; Row: Record "HCR Row";
    begin Seed(); Expected := '1'; Row.Id := 1; P.SetRecord(Row); P.Run(); end;
    [ModalPageHandler] procedure MT(var P: TestPage "HCR Temp") begin Check(P.IdCtl.Value()); end;
    [PageHandler] procedure RT(var P: TestPage "HCR Temp") begin Check(P.IdCtl.Value()); end;
    [PageHandler] procedure RS(var P: TestPage "HCR Stored") begin Check(P.IdCtl.Value()); end;
    [Test] [HandlerFunctions('MM,RM')] procedure TempRunAfterRunModal()
    var P: Page "HCR Moving"; Row: Record "HCR Row";
    begin Expected := '1'; Row.Id := 1; P.SetRecord(Row); P.RunModal(); P.Run(); end;
    [ModalPageHandler] procedure MM(var P: TestPage "HCR Moving") begin Check(P.IdCtl.Value()); end;
    [PageHandler] procedure RM(var P: TestPage "HCR Moving") begin Check(P.IdCtl.Value()); end;
    local procedure Check(Shown: Text) begin
        if Shown <> Expected then Error('shows %1', Shown);
    end;
}
"#;

#[test]
fn a_card_given_a_record_opens_on_its_row_where_measured() {
    let all = al_testkit::outcomes_and_marks_alone_in(SRC, "HCR Tests");
    assert_eq!(all.len(), 4);
    for (name, outcome, marks) in &all {
        // Business Central opens that Run on the row the RunModal left (ST0N_v_mr, corpus PR 2701), which the runner does not
        // serve: it refuses, as before (al-runner issue @@ISSUE@@).
        if name == "TempRunAfterRunModal" {
            assert!(matches!(outcome, Outcome::NotRun(_)), "{outcome:?}");
            continue;
        }
        assert_eq!(outcome, &Outcome::Pass, "{name}");
        let flagged = marks.contains(&Assumption::CardOpensOnHandedRecord);
        assert_eq!(flagged, name != "TempRun", "{name}: {marks:?}");
    }
}

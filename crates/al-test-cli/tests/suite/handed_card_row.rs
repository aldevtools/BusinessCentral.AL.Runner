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
        // serve: it refuses, as before (al-runner issue 11749).
        if name == "TempRunAfterRunModal" {
            assert!(matches!(outcome, Outcome::NotRun(_)), "{outcome:?}");
            continue;
        }
        assert_eq!(outcome, &Outcome::Pass, "{name}");
        let flagged = marks.contains(&Assumption::CardOpensOnHandedRecord);
        assert_eq!(flagged, name != "TempRun", "{name}: {marks:?}");
    }
}

const VIEW_SRC: &str = r#"
table 61955 "HCV Row" {
    fields { field(1; Id; Integer) { } field(2; Grp; Integer) { } field(3; NoKey; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } key(G; Grp) { } }
}
page 61956 "HCV Card" {
    PageType = Card; SourceTable = "HCV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
}
page 61957 "HCV Counting" {
    PageType = Card; SourceTable = "HCV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } field(RowsCtl; Rows) { } } }
    trigger OnOpenPage() begin Rows := Rec.Count(); end;
    var Rows: Integer;
}
page 61958 "HCV Sorted" {
    PageType = Card; SourceTable = "HCV Row"; SourceTableView = sorting(Grp);
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
}
page 61960 "HCV Order" {
    PageType = Card; SourceTable = "HCV Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } field(OrderCtl; Order) { } } }
    trigger OnOpenPage() var Other: Record "HCV Row"; begin
        Other.Copy(Rec); Other.FindLast();
        Order := Other.CurrentKey() + ' ' + Format(Other.Ascending(), 0, 9) + ' ' + Format(Other.Id);
    end;
    var Order: Text;
}
codeunit 61959 "HCV Tests" {
    Subtype = Test;
    var Seen: Text;
    local procedure Handed(var Row: Record "HCV Row"; Id: Integer; FromId: Integer; ToId: Integer) var i: Integer; begin
        Seen := '';
        if Row.IsEmpty() then for i := 1 to 3 do begin Row.Id := i; Row.Grp := 4 - i; Row.NoKey := 4 - i; Row.Insert(); end;
        Row.Get(Id);
        Row.SetRange(Id, FromId, ToId);
    end;
    local procedure Is(Expected: Text) begin
        if Seen <> Expected then Error('seen %1', Seen);
    end;
    [Test] [HandlerFunctions('Shows')] procedure Clean_NothingReadsTheView()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2;'); end;
    [Test] [HandlerFunctions('ReadsFilter')] procedure Marked_TheTestPageReadsTheFilter()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 [];'); end;
    [Test] [HandlerFunctions('Counts')] procedure Marked_ThePageCountsItsRows()
    var P: Page "HCV Counting"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 of 3;'); end;
    [Test] [HandlerFunctions('Shows')] procedure Marked_TheRowIsOutsideItsFilter()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin Handed(Row, 1, 2, 3); P.SetRecord(Row); P.RunModal(); Is('1;'); end;
    [Test] [HandlerFunctions('Counts')] procedure Clean_ARecordWithoutAView()
    var P: Page "HCV Counting"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2 of 3;'); end;
    [Test] [HandlerFunctions('ShowsThenReads')] procedure Clean_ARecordWithoutAViewAfterOneWithAView()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin
        Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal();
        Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2;2 [];');
    end;
    [Test] [HandlerFunctions('Looks')] procedure Clean_TheRowALookupClosedOn()
    var P: Page "HCV Sorted"; Row: Record "HCV Row";
    begin
        Handed(Row, 2, 2, 2); P.LookupMode(true); P.RunModal(); P.RunModal(); Is('3 Grp;3 Grp;');
    end;
    [Test] [HandlerFunctions('Orders')] procedure Marked_ADeclaredKeyGoes()
    var P: Page "HCV Order"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); P.SetRecord(Row); P.RunModal(); Is('2 Id true 3;'); end;
    [Test] [HandlerFunctions('Orders')] procedure Clean_AnOrderWithoutAKeyStays()
    var P: Page "HCV Order"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(NoKey); P.SetRecord(Row); P.RunModal(); Is('2 NoKey true 1;'); end;
    [Test] [HandlerFunctions('Orders')] procedure Clean_ADescendingKeyStays()
    var P: Page "HCV Order"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); Row.Ascending(false); P.SetRecord(Row); P.RunModal(); Is('2 Grp false 3;'); end;
    [Test] [HandlerFunctions('Orders')] procedure Clean_ADescendingFieldStays()
    var P: Page "HCV Order"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); Row.SetAscending(Grp, false); P.SetRecord(Row); P.RunModal(); Is('2 Grp true 1;'); end;
    [Test] [HandlerFunctions('Adds')] procedure Marked_TheNewRowTakesNoFilterValue()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 0;'); end;
    [Test] [HandlerFunctions('Adds')] procedure Clean_TheNewRowWithoutAView()
    var P: Page "HCV Card"; Row: Record "HCV Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2 0;'); end;
    [ModalPageHandler] procedure Shows(var P: TestPage "HCV Card") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure ReadsFilter(var P: TestPage "HCV Card")
    begin Seen += P.IdCtl.Value() + ' [' + P.Filter.GetFilter(Id) + '];'; end;
    [ModalPageHandler] procedure ShowsThenReads(var P: TestPage "HCV Card")
    begin if Seen = '' then Shows(P) else ReadsFilter(P); end;
    [ModalPageHandler] procedure Counts(var P: TestPage "HCV Counting")
    begin Seen += P.IdCtl.Value() + ' of ' + P.RowsCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Orders(var P: TestPage "HCV Order")
    begin Seen += P.IdCtl.Value() + ' ' + P.OrderCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Adds(var P: TestPage "HCV Card")
    begin Seen += P.IdCtl.Value(); P.New(); Seen += ' ' + P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Looks(var P: TestPage "HCV Sorted")
    begin Seen += P.IdCtl.Value() + ' ' + P.Filter.CurrentKey() + ';'; P.OK().Invoke(); end;
}
"#;

/// SetRecord hands a Card neither the filters of its record nor its SetCurrentKey on a declared key (cells {S,ST,TT}*_rf1_* and
/// *_rk2_* of corpus PR 2701). The pass is flagged only where the test sees that: a read of the view, the values
/// a new row takes from it, or a row the record's own filter hides. Another sorting is not measured and stays.
#[test]
fn a_card_given_a_filtered_record_is_flagged_only_when_its_view_shows() {
    let all = al_testkit::outcomes_and_marks_alone_in(VIEW_SRC, "HCV Tests");
    assert_eq!(all.len(), 13);
    let mut wrong = Vec::new();
    for (name, outcome, marks) in &all {
        let flagged = marks.contains(&Assumption::CardOpensOnHandedRecord);
        if outcome != &Outcome::Pass || flagged != name.starts_with("Marked_") {
            wrong.push(format!("{name}: {outcome:?} {marks:?}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

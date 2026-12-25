// What a Card shows of the view of the record SetRecord hands it (al-runner 10549, 10550): the filters and a SetCurrentKey on a
// declared key stay behind, another sorting is kept as on main. The shapes of `handed_card_row.rs` and the selection of a Card.
table 65920 "NRF HC View Row" {
    fields { field(1; Id; Integer) { } field(2; Grp; Integer) { } field(3; NoKey; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } key(G; Grp) { } }
}
page 65921 "NRF HC View Card" {
    PageType = Card; SourceTable = "NRF HC View Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
}
page 65922 "NRF HC View Counting" {
    PageType = Card; SourceTable = "NRF HC View Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } field(RowsCtl; Rows) { } } }
    trigger OnOpenPage() begin Rows := Rec.Count(); end;
    var Rows: Integer;
}
page 65923 "NRF HC View Sorted" {
    PageType = Card; SourceTable = "NRF HC View Row"; SourceTableView = sorting(Grp);
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
}
page 65924 "NRF HC View Order" {
    PageType = Card; SourceTable = "NRF HC View Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } field(OrderCtl; Order) { } } }
    trigger OnOpenPage() var Other: Record "NRF HC View Row"; begin
        Other.Copy(Rec); Other.FindLast();
        Order := Other.CurrentKey() + ' ' + Format(Other.Ascending(), 0, 9) + ' ' + Format(Other.Id);
    end;
    var Order: Text;
}
page 65926 "NRF HC View Selecting" {
    PageType = Card; SourceTable = "NRF HC View Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } field(SelCtl; Selected) { } } }
    actions { area(Processing) { action(Take) { ApplicationArea = All; trigger OnAction() var Sel: Record "NRF HC View Row"; begin
        CurrPage.SetSelectionFilter(Sel); Selected := Sel.GetFilters() + ' of ' + Format(Sel.Count());
    end; } } }
    var Selected: Text;
}
codeunit 65925 "NRF HC View Tests" {
    Subtype = Test;
    var Seen: Text;
    local procedure Handed(var Row: Record "NRF HC View Row"; Id: Integer; FromId: Integer; ToId: Integer) var i: Integer; begin
        Seen := '';
        if Row.IsEmpty() then for i := 1 to 3 do begin Row.Id := i; Row.Grp := 4 - i; Row.NoKey := 4 - i; Row.Insert(); end;
        Row.Get(Id);
        Row.SetRange(Id, FromId, ToId);
    end;
    local procedure Is(Expected: Text) begin
        if Seen <> Expected then Error('seen %1', Seen);
    end;
    [Test] [HandlerFunctions('Shows')] procedure NothingReadsTheView()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2;'); end;
    [Test] [HandlerFunctions('ReadsFilter')] procedure TheTestPageReadsTheFilter()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 [];'); end;
    [Test] [HandlerFunctions('Counts')] procedure ThePageCountsItsRows()
    var P: Page "NRF HC View Counting"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 of 3;'); end;
    [Test] [HandlerFunctions('Shows')] procedure TheRowIsOutsideItsFilter()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin Handed(Row, 1, 2, 3); P.SetRecord(Row); P.RunModal(); Is('1;'); end;
    [Test] [HandlerFunctions('Counts')] procedure ARecordWithoutAView()
    var P: Page "NRF HC View Counting"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2 of 3;'); end;
    [Test] [HandlerFunctions('ShowsThenReads')] procedure ARecordWithoutAViewAfterOneWithAView()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin
        Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal();
        Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2;2 [];');
    end;
    [Test] [HandlerFunctions('Looks')] procedure TheRowALookupClosedOn()
    var P: Page "NRF HC View Sorted"; Row: Record "NRF HC View Row";
    begin
        Handed(Row, 2, 2, 2); P.LookupMode(true); P.RunModal(); P.RunModal(); Is('3 Grp;3 Grp;');
    end;
    [Test] [HandlerFunctions('Orders')] procedure ADeclaredKeyGoes()
    var P: Page "NRF HC View Order"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); P.SetRecord(Row); P.RunModal(); Is('2 Id true 3;'); end;
    [Test] [HandlerFunctions('Orders')] procedure AnOrderWithoutAKeyStays()
    var P: Page "NRF HC View Order"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(NoKey); P.SetRecord(Row); P.RunModal(); Is('2 NoKey true 1;'); end;
    [Test] [HandlerFunctions('Orders')] procedure ADescendingKeyStays()
    var P: Page "NRF HC View Order"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); Row.Ascending(false); P.SetRecord(Row); P.RunModal(); Is('2 Grp false 3;'); end;
    [Test] [HandlerFunctions('Orders')] procedure ADescendingFieldStays()
    var P: Page "NRF HC View Order"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); Row.SetCurrentKey(Grp); Row.SetAscending(Grp, false); P.SetRecord(Row); P.RunModal(); Is('2 Grp true 1;'); end;
    [Test] [HandlerFunctions('Adds')] procedure TheNewRowTakesNoFilterValue()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 0;'); end;
    [Test] [HandlerFunctions('Adds')] procedure TheNewRowWithoutAView()
    var P: Page "NRF HC View Card"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.Reset(); P.SetRecord(Row); P.RunModal(); Is('2 0;'); end;
    [Test] [HandlerFunctions('Orders')] procedure TheFilterGoesAndTheOrderWithoutAKeyStays()
    var P: Page "NRF HC View Order"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); Row.SetCurrentKey(NoKey); P.SetRecord(Row); P.RunModal(); Is('2 NoKey true 1;'); end;
    [Test] [HandlerFunctions('Selects')] procedure SelectionOnTheRow()
    var P: Page "NRF HC View Selecting"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('2 Id: 2 of 1;'); end;
    [Test] [HandlerFunctions('SelectsOnANewRow')] procedure SelectionOnANewRow()
    var P: Page "NRF HC View Selecting"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 2, 2); P.SetRecord(Row); P.RunModal(); Is('0 Id: 0 of 0;'); end;
    [Test] [HandlerFunctions('Selects')] procedure SelectionOnARowThatIsNotThere()
    var P: Page "NRF HC View Selecting"; Row: Record "NRF HC View Row";
    begin Handed(Row, 2, 9, 9); Row.Id := 9; P.SetRecord(Row); P.RunModal(); Is('3 Id: 3 of 1;'); end;
    [ModalPageHandler] procedure Shows(var P: TestPage "NRF HC View Card") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure ReadsFilter(var P: TestPage "NRF HC View Card")
    begin Seen += P.IdCtl.Value() + ' [' + P.Filter.GetFilter(Id) + '];'; end;
    [ModalPageHandler] procedure ShowsThenReads(var P: TestPage "NRF HC View Card")
    begin if Seen = '' then Shows(P) else ReadsFilter(P); end;
    [ModalPageHandler] procedure Counts(var P: TestPage "NRF HC View Counting")
    begin Seen += P.IdCtl.Value() + ' of ' + P.RowsCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Orders(var P: TestPage "NRF HC View Order")
    begin Seen += P.IdCtl.Value() + ' ' + P.OrderCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Adds(var P: TestPage "NRF HC View Card")
    begin Seen += P.IdCtl.Value(); P.New(); Seen += ' ' + P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Selects(var P: TestPage "NRF HC View Selecting")
    begin P.Take.Invoke(); Seen += P.IdCtl.Value() + ' ' + P.SelCtl.Value() + ';'; end;
    [ModalPageHandler] procedure SelectsOnANewRow(var P: TestPage "NRF HC View Selecting")
    begin P.New(); Selects(P); end;
    [ModalPageHandler] procedure Looks(var P: TestPage "NRF HC View Sorted")
    begin Seen += P.IdCtl.Value() + ' ' + P.Filter.CurrentKey() + ';'; P.OK().Invoke(); end;
}

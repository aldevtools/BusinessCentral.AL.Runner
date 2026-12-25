// A Card whose OnOpenPage filters the handed row away and reads another one (corpus codeunit 67351 runs the first shape). Where
// `=><` from the handed row lands on the row OnOpenPage left Rec on, main's open shows it and no assumption is named. Where it
// lands on another row, the Card opens there under `card-opens-on-handed-record`.
table 65930 "NRF HC Land Row" {
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 65931 "NRF HC Land First" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.SetRange(Id, 2, 3); Rec.FindFirst(); end;
}
page 65932 "NRF HC Land Last" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.SetRange(Id, 2, 3); Rec.FindLast(); end;
}
codeunit 65933 "NRF HC Land Tests" {
    Subtype = Test;
    var Seen: Text;
    local procedure Handed(var Row: Record "NRF HC Land Row")
    var I: Integer;
    begin
        Seen := ''; Row.DeleteAll();
        for I := 1 to 3 do begin Row.Id := I; Row.Insert(); end;
        Row.Get(1);
    end;
    local procedure Is(Expected: Text) begin if Seen <> Expected then Error('seen %1', Seen); end;
    [Test] [HandlerFunctions('First')] procedure TheSearchLandsOnTheRowOnOpenPageLeft()
    var Row: Record "NRF HC Land Row";
    begin Handed(Row); Page.RunModal(Page::"NRF HC Land First", Row); Is('2;'); end;
    [Test] [HandlerFunctions('Last')] procedure TheSearchLandsOnAnotherRow()
    var Row: Record "NRF HC Land Row";
    begin Handed(Row); Page.RunModal(Page::"NRF HC Land Last", Row); Is('2;'); end;
    [ModalPageHandler] procedure First(var P: TestPage "NRF HC Land First") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Last(var P: TestPage "NRF HC Land Last") begin Seen += P.IdCtl.Value() + ';'; end;
}

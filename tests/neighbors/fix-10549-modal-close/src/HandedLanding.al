// A Card whose OnOpenPage filters the handed row away and reads another one (corpus codeunit 67351 runs the first shape). Where
// `=><` from the handed row lands on the row OnOpenPage left Rec on, main's open shows it and no assumption is named. Where it
// lands on another row, the Card opens there under `card-opens-on-handed-record`. Without a record and without a row with the
// blank key, the row OnOpenPage left stays, with OnNextRecord too. A Card whose own OnFindRecord answers no to `=` for a row its
// view shows is not measured, and neither is a Card that a field's TableRelation opens: without a record both show main's row.
table 65930 "NRF HC Land Row" {
    LookupPageId = "NRF HC Land Lookup";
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
page 65934 "NRF HC Land Next" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
page 65935 "NRF HC Land Declines" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnFindRecord(Which: Text): Boolean begin if Which = '=' then exit(false); exit(Rec.Find(Which)); end;
}
page 65936 "NRF HC Land Skips" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
    trigger OnFindRecord(Which: Text): Boolean begin if Which = '=' then exit(false); exit(Rec.Find(Which)); end;
}
page 65937 "NRF HC Land Narrows" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which <> '=' then exit(Rec.Find(Which));
        Rec.SetRange(Id, 0, 1); Rec.Id := 1; Rec.Ascending(false);
        exit(false);
    end;
}
page 65938 "NRF HC Land Lookup" {
    PageType = Card; SourceTable = "NRF HC Land Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
}
table 65939 "NRF HC Land Host" {
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { TableRelation = "NRF HC Land Row"; } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 65929 "NRF HC Land Host" {
    PageType = Card; SourceTable = "NRF HC Land Host";
    layout { area(Content) { field(RefCtl; Rec.Ref) { } } }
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
    [Test] [HandlerFunctions('Next')] procedure NoRecordAndNoBlankRowWithOnNextRecord()
    var Row: Record "NRF HC Land Row";
    begin Handed(Row); Page.RunModal(Page::"NRF HC Land Next"); Is('3;'); end;
    [Test] [HandlerFunctions('Declines')] procedure TheTriggerDeclinesAShownRow()
    var Row: Record "NRF HC Land Row";
    begin Handed(Row); Page.RunModal(Page::"NRF HC Land Declines", Row); Is('1;'); end;
    [ModalPageHandler] procedure Next(var P: TestPage "NRF HC Land Next") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Declines(var P: TestPage "NRF HC Land Declines") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure First(var P: TestPage "NRF HC Land First") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Last(var P: TestPage "NRF HC Land Last") begin Seen += P.IdCtl.Value() + ';'; end;
}
// Rows 0 to 3, and main's row 3 everywhere. In a codeunit of their own: main refuses a case above, and what runs after a refused
// step in the same codeunit is flagged.
codeunit 65928 "NRF HC Keep Tests" {
    Subtype = Test;
    var Seen: Text;
    local procedure Seed()
    var Row: Record "NRF HC Land Row"; I: Integer;
    begin
        Seen := ''; Row.DeleteAll();
        for I := 0 to 3 do begin Row.Id := I; Row.Insert(); end;
    end;
    local procedure Is(Expected: Text) begin if Seen <> Expected then Error('seen %1', Seen); end;
    // BC opens on row 0 where the trigger finds it (S_FM_L_0). Where it answers no, main's row 3 stays.
    [Test] [HandlerFunctions('Skips')] procedure NoRecordAndTheTriggerDeclinesTheBlankRow()
    begin Seed(); Page.RunModal(Page::"NRF HC Land Skips"); Is('3;'); end;
    // The same, and what the trigger did to Rec before its no is undone.
    [Test] [HandlerFunctions('Narrows')] procedure NoRecordAndTheTriggerNarrowsAndDeclines()
    begin Seed(); Page.RunModal(Page::"NRF HC Land Narrows"); Is('3;'); end;
    [Test] [HandlerFunctions('LooksUp')] procedure TheLookupOfABlankFieldWithATableRelation()
    var Host: Record "NRF HC Land Host"; P: TestPage "NRF HC Land Host";
    begin
        Seed(); Host.DeleteAll(); Host.Id := 1; Host.Insert();
        P.OpenEdit(); P.RefCtl.Lookup(); Is('3;');
    end;
    [ModalPageHandler] procedure Skips(var P: TestPage "NRF HC Land Skips") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure Narrows(var P: TestPage "NRF HC Land Narrows") begin Seen += P.IdCtl.Value() + ';'; end;
    [ModalPageHandler] procedure LooksUp(var P: TestPage "NRF HC Land Lookup") begin Seen += P.IdCtl.Value() + ';'; P.OK().Invoke(); end;
}

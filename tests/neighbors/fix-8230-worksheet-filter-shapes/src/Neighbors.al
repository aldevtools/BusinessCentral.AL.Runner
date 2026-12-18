// Neighbors of the TestPage filter text drop on a temporary Worksheet opened with OpenEdit (al-runner issue 8230, corpus PR 1946):
// one test per feature the drop does not read (page properties, a computed Editable, a subscriber, parts, calls before the filter,
// enum size and member place), and one per shape that stays refused (a record-read trigger in the tree, a cursor off the first row,
// the enum and text shapes no cell measures).
enum 82300 "NB Doc" { Extensible = false; value(0; Quote) { Caption = 'Quote'; } value(1; "Order") { Caption = 'Order'; } value(2; Invoice) { Caption = 'Invoice'; } value(3; "Credit Memo") { Caption = 'Credit Memo'; } }
enum 82301 "NB Ten"
{
    Extensible = false;
    value(0; Quote) { } value(1; Blanket) { } value(2; Invoice) { } value(3; Memo) { } value(4; "Order") { } value(5; Ret) { }
    value(6; Receipt) { } value(7; Shipment) { } value(8; Transfer) { } value(9; Archive) { }
}
enum 82302 "NB Shown" { Extensible = false; value(0; Quote) { Caption = 'Offer'; } value(1; "Order") { Caption = 'Order'; } value(2; Invoice) { Caption = 'Invoice'; } }
enum 82303 "NB Gap" { Extensible = false; value(0; Quote) { } value(10; "Order") { } value(20; Invoice) { } }
table 82304 "NB Other" { fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 82305 "NB Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Doc; Enum "NB Doc") { }
        field(3; IsHist; Boolean) { }
        field(4; Name; Text[30]) { }
        field(5; Ten; Enum "NB Ten") { }
        field(6; Shown; Enum "NB Shown") { }
        field(7; Gap; Enum "NB Gap") { }
        field(8; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnInsert() begin end;
    procedure Rows()
    var I: Integer;
    begin
        Rec.Reset(); Rec.DeleteAll();
        for I := 1 to 4 do begin
            Rec.Init(); Rec.Id := I; Rec.IsHist := I > 2; Rec.Name := 'R' + Format(I); Rec.Amount := I;
            Rec.Doc := "NB Doc".FromInteger(I mod 3); Rec.Ten := "NB Ten".FromInteger(I mod 3 * 2); Rec.Shown := "NB Shown".FromInteger(I mod 3); Rec.Gap := "NB Gap".FromInteger(I mod 3 * 10);
            Rec.Insert();
        end;
    end;
}
page 82306 "NB Other Part" { PageType = CardPart; SourceTable = "NB Other"; layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } } }
page 82307 "NB Same Part" { PageType = CardPart; SourceTable = "NB Line"; layout { area(Content) { field(NameP; Rec.Name) { ApplicationArea = All; } } } }
page 82308 "NB Reading Part" { PageType = CardPart; SourceTable = "NB Line"; layout { area(Content) { field(NameP; Rec.Name) { ApplicationArea = All; } } } trigger OnAfterGetRecord() begin end; }
page 82309 "NB Base"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } field(TenCtl; Rec.Ten) { ApplicationArea = All; } field(ShownCtl; Rec.Shown) { ApplicationArea = All; } field(GapCtl; Rec.Gap) { ApplicationArea = All; } field(AmountCtl; Rec.Amount) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82310 "NB Props"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = Tasks; Editable = false;
    InsertAllowed = false; ModifyAllowed = true; DeleteAllowed = false; SaveValues = true;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82311 "NB Rich"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(Filters) { field(CustFld; CustFilter) { ApplicationArea = All; Caption = 'Customer'; trigger OnLookup(var Text: Text): Boolean begin exit(false); end; } field(RefFld; RefFilter) { ApplicationArea = All; Caption = 'Reference'; } }
            repeater(Rows) { Editable = false; field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; trigger OnDrillDown() begin end; } }
        }
        area(FactBoxes)
        {
            part(OtherPart; "NB Other Part") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            part(SamePart; "NB Same Part") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            systempart(LinksPart; Links) { ApplicationArea = All; }
            systempart(NotesPart; Notes) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; }
            action(Second) { ApplicationArea = All; trigger OnAction() begin RefFilter := 'x'; end; }
        }
    }
    var CustFilter: Code[20]; RefFilter: Text;
    trigger OnOpenPage() begin CurrPage.Editable := ReadWrite(); OnClearFilters(Rec); end;
    local procedure ReadWrite(): Boolean begin exit(Rec.Count() = 0); end;
    [IntegrationEvent(true, false)]
    local procedure OnClearFilters(var Line: Record "NB Line") begin end;
}
page 82312 "NB Reading Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    trigger OnAfterGetCurrRecord() begin end;
}
page 82313 "NB Part Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "NB Reading Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82314 "NB List"
{
    PageType = List; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82315 "NB Database"
{
    PageType = Worksheet; SourceTable = "NB Line"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocCtl; Rec.Doc) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Rec.Rows(); end;
}
codeunit 82316 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Rich", 'OnClearFilters', '', false, false)]
    local procedure OnClear(var Line: Record "NB Line") begin end;
}
codeunit 82317 "NB Neighbors"
{
    Subtype = Test;
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then Error('got [%1] want [%2]', Got, Want);
    end;

    // Features the drop does not read: each runs and keeps every row.
    [Test] procedure PageProperties() var P: TestPage "NB Props"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); P.First(); P.Next(); P.Next(); P.Next(); Check(P.IdCtl.Value(), '4'); end;
    [Test] procedure ComputedEditableSubscriberPartsManyCalls() var P: TestPage "NB Rich"; begin P.OpenEdit(); P.CustFld.SetValue('A'); P.CustFld.SetValue('B'); P.RefFld.SetValue('C'); P.RefFld.SetValue('D'); P.CustFld.SetValue('E'); P.Fill.Invoke(); P.Second.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=0'); Check(P.Filter.GetFilter(IsHist), ''); P.First(); P.Next(); P.Next(); P.Next(); Check(P.IdCtl.Value(), '4'); end;
    [Test] procedure BooleanWithNoControl() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); end;
    [Test] procedure EnumNameTenMembersPlaceFour() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Ten, '=Order'); Check(P.Filter.GetFilter(Ten), ''); P.Filter.SetFilter(Ten, '<>Order'); Check(P.Filter.GetFilter(Ten), '<>4'); end;
    [Test] procedure EnumNameFourMembers() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), ''); P.Filter.SetFilter(Doc, '<>Order'); Check(P.Filter.GetFilter(Doc), '<>1'); end;
    [Test] procedure OtherFieldFilterBefore() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Name, 'R1'); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); end;
    [Test] procedure OpenViewEnumFourMembers() var P: TestPage "NB Base"; begin P.OpenView(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure CaptionEqualsNameOpenView() var P: TestPage "NB Base"; begin P.OpenView(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Invoice'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure EmptyViewAtTheDrop() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); P.Fill.Invoke(); P.First(); Check(P.IdCtl.Value(), '1'); end;

    // Shapes that stay refused.
    [Test] procedure HostWithOnAfterGetCurrRecord() var P: TestPage "NB Reading Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure PartWithOnAfterGetRecord() var P: TestPage "NB Part Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure CursorOnRowThree() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure TypedRowNotSaved() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.NameCtl.SetValue('X'); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure NewLineCursor() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.New(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure EnumMemberOfTwoWords() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Credit Memo'); end;
    [Test] procedure EnumCaptionDiffersFromName() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Shown, '=Quote'); end;
    [Test] procedure EnumOrdinalsNotPlaces() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Gap, '=Order'); end;
    [Test] procedure EnumOrdinalTextOpenEdit() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=1'); end;
    [Test] procedure EqTextOnAnIntegerField() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Amount, '=2'); Check(P.Filter.GetFilter(Amount), '2'); end;
    [Test] procedure BlankBeforeTheEquals() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, ' =1'); end;
    [Test] procedure EarlierFilterOnTheField() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, 'Quote'); P.Filter.SetFilter(Doc, '=Order'); end;
    [Test] procedure ListOpenedWithOpenEdit() var P: TestPage "NB List"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure DatabaseWorksheetOpenEdit() var P: TestPage "NB Database"; begin P.OpenEdit(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
}

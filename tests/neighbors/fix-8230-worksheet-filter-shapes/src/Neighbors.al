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
        field(9; Opt; Option) { OptionMembers = A,B,C; }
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
page 82318 "NB Find Part"
{
    PageType = CardPart; SourceTable = "NB Other";
    layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}
codeunit 82320 "NB Task" { trigger OnRun() var R: Dictionary of [Text, Text]; begin R.Add('k', 'v'); Page.SetBackgroundTaskResult(R); end; }
page 82319 "NB Task Part"
{
    PageType = CardPart; SourceTable = "NB Other";
    layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } }
    var TaskId: Integer;
    trigger OnAfterGetCurrRecord() begin CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"NB Task"); end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text]) begin end;
}
page 82321 "NB Find Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "NB Find Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82322 "NB Task Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "NB Task Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82323 "NB Two Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(OtherPart; "NB Other Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } part(SamePart; "NB Same Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 82324 "NB Two Find Host"
{
    PageType = Worksheet; SourceTable = "NB Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(FirstPart; "NB Find Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } part(SecondPart; "NB Find Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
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
    [Test] procedure EmptyViewAtTheDrop() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); P.Fill.Invoke(); P.First(); Check(P.IdCtl.Value(), '1'); end;

    // Shapes that stay refused.
    [Test] procedure HostWithOnAfterGetCurrRecord() var P: TestPage "NB Reading Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure PartWithOnAfterGetRecord() var P: TestPage "NB Part Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure CursorOnRowThree() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure TypedRowNotSaved() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.NameCtl.SetValue('X'); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure EnumMemberOfTwoWords() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Credit Memo'); end;
    [Test] procedure EnumCaptionDiffersFromName() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Shown, '=Quote'); end;
    [Test] procedure EnumOrdinalsNotPlaces() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Gap, '=Order'); end;
    [Test] procedure EnumOrdinalTextOpenEdit() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=1'); end;
    [Test] procedure EarlierFilterOnTheField() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, 'Quote'); P.Filter.SetFilter(Doc, '=Order'); end;

    // The landing after a dropped text (probe 8230 cells L and M): parts with OnFindRecord and a page background task, a filter the
    // test typed that stays, the Enum texts of a Worksheet over a temporary table.
    [Test] procedure FactBoxWithOnFindRecord() var P: TestPage "NB Find Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); Check(P.IdCtl.Value(), '1'); end;
    [Test] procedure FactBoxWithBackgroundTask() var P: TestPage "NB Task Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); Check(P.IdCtl.Value(), '1'); end;
    [Test] procedure TwoFactBoxesOnOneHost() var P: TestPage "NB Two Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); Check(P.IdCtl.Value(), '1'); end;
    [Test] procedure TwoFactBoxesWithOnFindRecord() var P: TestPage "NB Two Find Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, '=1'); Check(P.IdCtl.Value(), '1'); end;
    [Test] procedure BooleanFilterStays() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(IsHist, 'Yes'); P.Filter.SetFilter(IsHist, '=No'); Check(P.Filter.GetFilter(IsHist), 'Yes'); end;
    [Test] procedure EnumFilterStays() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '<>Order'); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), '<>1'); end;
    [Test] procedure EnumNameOfSeveralWordsAndWordOfIt() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '=Credit Memo'); P.Filter.SetFilter(Doc, '=Credit'); P.Filter.SetFilter(Doc, '="Credit Memo"'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure EnumTextsJoinedByBar() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '=Order|=Quote'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure EnumTextOnTheDatabaseWorksheet() var P: TestPage "NB Database"; begin P.OpenView(); P.Filter.SetFilter(Doc, '=Order'); end;
    [Test] procedure BooleanTextOnTheDatabaseWorksheet() var P: TestPage "NB Database"; begin P.OpenView(); P.Filter.SetFilter(IsHist, '=0'); Check(P.Filter.GetFilter(IsHist), ''); end;
    [Test] procedure PageVariableWrittenWithAFactBox() var P: TestPage "NB Rich"; begin P.OpenEdit(); P.CustFld.SetValue('A'); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); Check(P.Filter.GetFilter(IsHist), ''); end;

    // Refused at head (declared last: a test after a refused step is flagged).
    [Test] procedure OpenViewEnumFourMembers() var P: TestPage "NB Base"; begin P.OpenView(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Order'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure CaptionEqualsNameOpenView() var P: TestPage "NB Base"; begin P.OpenView(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Doc, '=Invoice'); Check(P.Filter.GetFilter(Doc), ''); end;
    [Test] procedure NewLineCursor() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.New(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure BlankBeforeTheEquals() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, ' =1'); end;
    [Test] procedure ListOpenedWithOpenEdit() var P: TestPage "NB List"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure EnumNameOfAnUnknownWord() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Doc, '=Foo'); end;
    [Test] procedure OptionFieldOnTheWorksheet() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Opt, '=B'); end;
    [Test] procedure RowFieldWrittenWithAFactBox() var P: TestPage "NB Find Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.NameCtl.SetValue('X3'); P.Filter.SetFilter(IsHist, '=1'); end;
    [Test] procedure EnumCreditMemoOnTheDatabaseWorksheet() var P: TestPage "NB Database"; begin P.OpenView(); P.Filter.SetFilter(Doc, '=Credit Memo'); end;
    [Test] procedure DatabaseWorksheetOpenEdit() var P: TestPage "NB Database"; begin P.OpenEdit(); P.First(); P.Filter.SetFilter(IsHist, '=1'); end;
}
codeunit 82325 "NB Neighbors Stay"
{
    Subtype = Test;
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then Error('got [%1] want [%2]', Got, Want);
    end;

    [Test] procedure EqTextOnAnIntegerField() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Filter.SetFilter(Amount, '=2'); Check(P.Filter.GetFilter(Amount), '2'); end;
    [Test] procedure PlainEnumNameWithoutTheEquals() var P: TestPage "NB Base"; begin P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(Shown, 'Quote'); Check(P.Filter.GetFilter(Shown), ''); end;
    [Test] procedure RealFilterOnTheWorksheetWithAFactBox() var P: TestPage "NB Find Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, 'Yes'); end;
    [Test] procedure EmptyTextOnTheWorksheetWithAFactBox() var P: TestPage "NB Find Host"; begin P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); P.Filter.SetFilter(IsHist, ''); end;
}

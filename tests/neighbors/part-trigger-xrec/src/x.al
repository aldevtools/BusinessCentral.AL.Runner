table 79700 "NB Head" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 79701 "NB Line"
{
    fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Qty; Integer) { } field(4; Qty2; Integer) { } field(5; Seen; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
    trigger OnModify() begin Seen := xRec.Qty; end;
}
page 79702 "NB Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) {
        field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.SaveRecord(); end; }
        field(Qty2; Rec.Qty2) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Update(false); CurrPage.SaveRecord(); end; }
    } } }
    trigger OnAfterGetRecord() begin end;
}
pageextension 79703 "NB Lines Ext" extends "NB Lines"
{
    layout
    {
        modify(Qty) { trigger OnAfterValidate() begin Error('after qty=%1 xrec=%2', Rec.Qty, xRec.Qty); end; }
        modify(Qty2) { trigger OnAfterValidate() begin Error('after qty2=%1 xrec=%2', Rec.Qty2, xRec.Qty2); end; }
    }
}
page 79704 "NB Close Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.SaveRecord(); end; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}
pageextension 79705 "NB Close Lines Ext" extends "NB Close Lines"
{
    layout { modify(Qty) { trigger OnAfterValidate() begin Error('after qty=%1 xrec=%2', Rec.Qty, xRec.Qty); end; } }
}
page 79706 "NB Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79707 "NB Refresh Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All; RefreshOnActivate = true;
    layout { area(Content) { part(Lines; "NB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79708 "NB Both Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); UpdatePropagation = Both; } } }
}
page 79709 "NB Card"
{
    PageType = Card; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79710 "NB Close Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Close Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 79711 "NB Tests"
{
    Subtype = Test; TestPermissions = Disabled;

    local procedure Init(var Head: Record "NB Head")
    var Line: Record "NB Line";
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10000; Line.Qty := 1; Line.Qty2 := 1; Line.Insert();
    end;

    [Test] procedure Document_SaveRecord_TableHasOnModify()
    var Head: Record "NB Head"; P: TestPage "NB Doc";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;

    [Test] procedure Document_UpdateFalse_ThenSave()
    var Head: Record "NB Head"; P: TestPage "NB Doc";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty2.SetValue(5);
    end;

    [Test] procedure RefreshOnActivateDocument()
    var Head: Record "NB Head"; P: TestPage "NB Refresh Doc";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;

    [Test] procedure UpdatePropagationBoth()
    var Head: Record "NB Head"; P: TestPage "NB Both Doc";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;

    [Test] procedure CardHost()
    var Head: Record "NB Head"; P: TestPage "NB Card";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;

    [Test] procedure PartOpenedAlone()
    var Head: Record "NB Head"; P: TestPage "NB Lines";
    begin
        Init(Head); P.OpenEdit(); P.First();
        P.Qty.SetValue(5);
    end;

    [Test] procedure TriggerMeasuredOnTheDocumentOnly()
    var Head: Record "NB Head"; P: TestPage "NB Close Doc";
    begin
        Init(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}

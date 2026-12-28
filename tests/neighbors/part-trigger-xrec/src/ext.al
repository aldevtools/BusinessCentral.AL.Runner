// Part triggers declared by a page extension, outside the eight-trigger cells: main's result.
page 79740 "NB Ext Three Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.SaveRecord(); end; } } } }
    trigger OnAfterGetRecord() begin end;
    trigger OnNewRecord(BelowxRec: Boolean) begin end;
}
pageextension 79741 "NB Ext Three Lines Ext" extends "NB Ext Three Lines"
{
    layout { modify(Qty) { trigger OnAfterValidate() begin Error('after qty=%1 xrec=%2', Rec.Qty, xRec.Qty); end; } }
    trigger OnAfterGetCurrRecord() begin end;
}
page 79742 "NB Ext Three Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Ext Three Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79743 "NB Ext One Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.SaveRecord(); end; } } } }
}
pageextension 79744 "NB Ext One Lines Ext" extends "NB Ext One Lines"
{
    layout { modify(Qty) { trigger OnAfterValidate() begin Error('after qty=%1 xrec=%2', Rec.Qty, xRec.Qty); end; } }
    trigger OnAfterGetRecord() begin end;
}
page 79745 "NB Ext One Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Ext One Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
// The re-read: OnOpenPage from a page extension, which no cell has.
page 79746 "NB Ext Open Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('find ' + Which); exit(Rec.Find(Which)); end;
}
pageextension 79747 "NB Ext Open Lines Ext" extends "NB Ext Open Lines"
{
    trigger OnOpenPage() begin end;
}
page 79748 "NB Ext Open Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Ext Open Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
// The re-read without DelayedInsert.
page 79749 "NB No Delay Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin end;
    trigger OnOpenPage() begin end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('find ' + Which); exit(Rec.Find(Which)); end;
}
page 79750 "NB No Delay Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB No Delay Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 79751 "NB Ext Three"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionTriggerInThreeTriggerPair()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Ext Three Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79752 "NB Ext One"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionTriggerInOneTriggerPair()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Ext One Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79753 "NB Ext Open"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionOnOpenPage_FirstRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Ext Open Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}
codeunit 79754 "NB No Delay"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure NoDelayedInsert_FirstRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB No Delay Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}

// A part that declares OnInit, OnOpenPage and OnFindRecord itself, and row triggers only in a page extension (28 series,
// corpus PR 2999 round 3 cells). BC runs them like the part's own. On the last row the runner serves an extension's
// OnAfterGetCurrRecord (ASSUMED) and keeps main's refusal when the extension declares OnAfterGetRecord too.
page 79780 "NB Ext Curr Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(R) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin Log.Add('i'); end;
    trigger OnOpenPage() begin Log.Add('o'); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('f' + Which); exit(Rec.Find(Which)); end;
}

pageextension 79781 "NB Ext Curr Lines Ext" extends "NB Ext Curr Lines"
{
    var Log: Codeunit "NB Log";
    trigger OnAfterGetCurrRecord() begin Log.Add('c' + Format(Rec.Qty)); end;
}

page 79782 "NB Ext Row Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(R) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin Log.Add('i'); end;
    trigger OnOpenPage() begin Log.Add('o'); end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('f' + Which); exit(Rec.Find(Which)); end;
}

pageextension 79783 "NB Ext Row Lines Ext" extends "NB Ext Row Lines"
{
    var Log: Codeunit "NB Log";
    trigger OnAfterGetRecord() begin Log.Add('g' + Format(Rec.Qty) + '<' + Format(xRec.Qty)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('c' + Format(Rec.Qty)); end;
}

page 79784 "NB Ext Curr Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Ext Curr Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}

page 79785 "NB Ext Row Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Ext Row Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}

codeunit 79786 "NB Ext Curr Last"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionCurrRecord_LastRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Ext Curr Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.Last();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}

codeunit 79787 "NB Ext Row Last"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionRowTriggers_LastRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Ext Row Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.Last();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}

codeunit 79788 "NB Ext Row First"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure ExtensionRowTriggers_FirstRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Ext Row Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}

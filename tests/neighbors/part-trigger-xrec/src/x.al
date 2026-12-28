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
page 79712 "NB Order Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
    trigger OnInit() begin end;
    trigger OnDeleteRecord(): Boolean begin CurrPage.SaveRecord(); exit(true); end;
}
page 79713 "NB Refresh Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All; RefreshOnActivate = true;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin CurrPage.SaveRecord(); end; } } } }
}
pageextension 79714 "NB Refresh Lines Ext" extends "NB Refresh Lines"
{
    layout { modify(Qty) { trigger OnAfterValidate() begin Error('after qty=%1 xrec=%2', Rec.Qty, xRec.Qty); end; } }
}
page 79715 "NB Refresh Lines Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Refresh Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 79716 "NB Log"
{
    SingleInstance = true;
    var Calls: Text;
    procedure Add(Entry: Text) begin Calls += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Calls; Calls := ''; end;
}
page 79717 "NB Find Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) {
        field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin Log.Take(); CurrPage.Update(true); end; }
        field(Qty2; Rec.Qty2) { ApplicationArea = All; trigger OnValidate() begin Log.Take(); CurrPage.Update(false); end; }
    } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin end;
    trigger OnOpenPage() begin end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('find ' + Which); exit(Rec.Find(Which)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('agcr ' + Format(Rec."Line No.")); end;
}
page 79718 "NB Plain Find Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin Log.Take(); CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('find ' + Which); exit(Rec.Find(Which)); end;
}
page 79719 "NB Find Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Find Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79720 "NB Find Both Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Find Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); UpdatePropagation = Both; } } }
}
page 79721 "NB Find Card"
{
    PageType = Card; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Find Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
page 79722 "NB Plain Find Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Plain Find Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 79724 "NB Init"
{
    var Log: Codeunit "NB Log";

    // One line at 10000.
    procedure OneLine(var Head: Record "NB Head")
    var Line: Record "NB Line";
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10000; Line.Qty := 1; Line.Qty2 := 1; Line.Insert();
    end;

    // Three lines, and an empty call log.
    procedure ThreeLines(var Head: Record "NB Head")
    var Line: Record "NB Line"; i: Integer;
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        for i := 1 to 3 do begin
            Line."Doc No." := 'H1'; Line."Line No." := i * 10000; Line.Qty := i; Line.Qty2 := i; Line.Insert();
        end;
        Log.Take();
    end;
}
// Tests that one side or both refuse stand alone, so that no other test runs after a refused one.
codeunit 79723 "NB Which Tests"
{
    Subtype = Test; TestPermissions = Disabled;

    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log";

    [Test] procedure Document_FirstRow()
    var Head: Record "NB Head"; P: TestPage "NB Find Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;

    [Test] procedure Document_FirstRow_UpdateFalse()
    var Head: Record "NB Head"; P: TestPage "NB Find Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty2.SetValue(5);
        Error(Log.Take());
    end;

    [Test] procedure BothDocument_FirstRow()
    var Head: Record "NB Head"; P: TestPage "NB Find Both Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;

    [Test] procedure CardHost_FirstRow()
    var Head: Record "NB Head"; P: TestPage "NB Find Card";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;

    [Test] procedure PartWithoutAutoSplitKey()
    var Head: Record "NB Head"; P: TestPage "NB Plain Find Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}
codeunit 79725 "NB Middle Row"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure Document_MiddleRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Find Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First(); P.Lines.Next();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}
codeunit 79726 "NB Last Row"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure Document_LastRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Find Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.Last();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}
codeunit 79727 "NB On Modify"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure Document_SaveRecord_TableHasOnModify()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79728 "NB Update False Save"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure Document_UpdateFalse_ThenSave()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty2.SetValue(5);
    end;
}
codeunit 79729 "NB Refresh Host"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure RefreshOnActivateDocument()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Refresh Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79730 "NB Both Host"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure UpdatePropagationBoth()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Both Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79731 "NB Order Host"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure OrderPageTriggersDocument()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Order Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79732 "NB Refresh Part"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure RefreshOnActivatePart()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Refresh Lines Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79733 "NB Both Update False"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure UpdatePropagationBoth_UpdateFalse()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Both Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty2.SetValue(5);
    end;
}
codeunit 79734 "NB Card Host"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure CardHost()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Card";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
codeunit 79735 "NB Alone"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure PartOpenedAlone()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Lines";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.First();
        P.Qty.SetValue(5);
    end;
}
codeunit 79736 "NB Document Only"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure TriggerMeasuredOnTheDocumentOnly()
    var Init: Codeunit "NB Init"; Head: Record "NB Head"; P: TestPage "NB Close Doc";
    begin
        Init.OneLine(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
    end;
}
// A part view with MarkedOnly: the part keeps main's answer after its own update.
page 79737 "NB Marked Lines"
{
    PageType = ListPart; SourceTable = "NB Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; trigger OnValidate() begin Log.Take(); CurrPage.Update(true); end; } } } }
    var Log: Codeunit "NB Log";
    trigger OnInit() begin end;
    trigger OnOpenPage()
    var Line: Record "NB Line";
    begin
        if Line.FindSet() then
            repeat
                if Line."Line No." <> 20000 then begin
                    Rec.Get(Line."Doc No.", Line."Line No.");
                    Rec.Mark(true);
                end;
            until Line.Next() = 0;
        Rec.MarkedOnly(true);
    end;
    trigger OnFindRecord(Which: Text): Boolean begin Log.Add('find ' + Which); exit(Rec.Find(Which)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('agcr ' + Format(Rec."Line No.")); end;
}
page 79738 "NB Marked Doc"
{
    PageType = Document; SourceTable = "NB Head"; ApplicationArea = All;
    layout { area(Content) { part(Lines; "NB Marked Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 79739 "NB Marked View"
{
    Subtype = Test; TestPermissions = Disabled;

    [Test] procedure MarkedView_FirstRow()
    var Init: Codeunit "NB Init"; Log: Codeunit "NB Log"; Head: Record "NB Head"; P: TestPage "NB Marked Doc";
    begin
        Init.ThreeLines(Head); P.OpenEdit(); P.GoToRecord(Head); P.Lines.First();
        P.Lines.Qty.SetValue(5);
        Error(Log.Take());
    end;
}

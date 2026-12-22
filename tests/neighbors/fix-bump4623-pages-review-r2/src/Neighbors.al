// Neighbors of the round-2 rules of the OpenNew rule for pages whose OnOpenPage inserted rows (runner PR 10327, corpus
// PR 1970): each page changes one fact a new condition reads, or reads the new mark of a Card whose insert at SetValue
// failed.

table 74800 "N2 Numbered"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; No; Integer) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; No) { Clustered = true; } key(ByLabel; Label) { } }
}

table 74801 "N2 Coded"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 74802 "N2 Edit Field"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; No; Integer) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; Editable = true; }
    }
    keys { key(PK; No) { Clustered = true; } }
}

codeunit 74803 "N2 Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries := Entries + Entry + ' ';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

page 74804 "N2 Target"
{
    PageType = Card;
    SourceTable = "N2 Numbered";
    layout { area(Content) { field(LabelCtl; Rec.Label) { ApplicationArea = All; } } }
}

page 74810 "N2 Nav Temp Seven"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Insert();
        Rec.Init();
        Rec.No := 3;
        Rec.Insert();
        Rec.Init();
        Rec.No := 4;
        Rec.Insert();
        Rec.Init();
        Rec.No := 5;
        Rec.Insert();
        Rec.Init();
        Rec.No := 6;
        Rec.Insert();
        Rec.Init();
        Rec.No := 7;
        Rec.Insert();
    end;
}

page 74811 "N2 StdDialog Db"
{
    PageType = StandardDialog;
    SourceTable = "N2 Numbered";
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74812 "N2 Nav Db FindFirst"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Insert();
        Rec.FindFirst();
    end;
}

page 74813 "N2 Nav Temp View Where"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    SourceTableView = where(No = filter(1 .. 9));
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74814 "N2 Nav Temp View Label"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    SourceTableView = sorting(Label) order(descending);
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74815 "N2 Card Temp Delayed"
{
    PageType = Card;
    SourceTable = "N2 Coded";
    SourceTableTemporary = true;
    DelayedInsert = true;
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
}

page 74816 "N2 Nav Temp Action Writes Rec"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NextAction)
            {
                ApplicationArea = All;
                InFooterBar = true;
                trigger OnAction()
                begin
                    Rec.Label := 'X';
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74817 "N2 Nav Temp Action RunObject"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OpenTarget)
            {
                ApplicationArea = All;
                RunObject = page "N2 Target";
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74818 "N2 Nav Temp Usage Lists"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    UsageCategory = Lists;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74819 "N2 Nav Temp Field Editable"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; Editable = true; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74820 "N2 Nav Temp Tbl Fld Editable"
{
    PageType = NavigatePage;
    SourceTable = "N2 Edit Field";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74821 "N2 Card Db Code"
{
    PageType = Card;
    SourceTable = "N2 Coded";
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
}

page 74822 "N2 Document Temp Code"
{
    PageType = Document;
    SourceTable = "N2 Coded";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
}

page 74823 "N2 Card Temp Code"
{
    PageType = Card;
    SourceTable = "N2 Coded";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(KeyCtl; Rec.Code) { ApplicationArea = All; }
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;
    trigger OnClosePage()
    begin
        Log.Add('X');
    end;
    var
        Log: Codeunit "N2 Log";
}

page 74824 "N2 Nav Temp Get Var"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Insert();
        Wanted := 1;
        Rec.Get(Wanted);
    end;
    var
        Wanted: Integer;
}

page 74825 "N2 List Temp Repeater Prop"
{
    PageType = List;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(LabelCtl; Rec.Label) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

page 74826 "N2 Nav Temp Group Visible"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General)
            {
                Visible = true;
                field(LabelCtl; Rec.Label) { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

page 74827 "N2 Nav Db No Modify"
{
    PageType = NavigatePage;
    SourceTable = "N2 Numbered";
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            field(LabelCtl; Rec.Label) { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
    end;
}

codeunit 74840 "N2 OpenNew Tests"
{
    Subtype = Test;
    var
        Log: Codeunit "N2 Log";

    local procedure Initialize()
    var
        N: Record "N2 Numbered";
        C: Record "N2 Coded";
    begin
        N.DeleteAll();
        C.DeleteAll();
        Log.Take();
    end;

    local procedure Rows(): Text
    var
        N: Record "N2 Numbered";
        C: Record "N2 Coded";
    begin
        exit(Format(N.Count()) + '/' + Format(C.Count()));
    end;

    [TryFunction]
    local procedure TrySetNavTempSeven(var P: TestPage "N2 Nav Temp Seven")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempSeven(var P: TestPage "N2 Nav Temp Seven")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempSeven_OpenNew()
    var
        P: TestPage "N2 Nav Temp Seven";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempSeven(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempSeven(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetStdDialogDb(var P: TestPage "N2 StdDialog Db")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseStdDialogDb(var P: TestPage "N2 StdDialog Db")
    begin
        P.Close();
    end;

    [Test]
    procedure StdDialogDb_OpenNew()
    var
        P: TestPage "N2 StdDialog Db";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetStdDialogDb(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseStdDialogDb(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavDbFindFirst(var P: TestPage "N2 Nav Db FindFirst")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavDbFindFirst(var P: TestPage "N2 Nav Db FindFirst")
    begin
        P.Close();
    end;

    [Test]
    procedure NavDbFindFirst_OpenNew()
    var
        P: TestPage "N2 Nav Db FindFirst";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavDbFindFirst(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavDbFindFirst(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempViewWhere(var P: TestPage "N2 Nav Temp View Where")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempViewWhere(var P: TestPage "N2 Nav Temp View Where")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempViewWhere_OpenNew()
    var
        P: TestPage "N2 Nav Temp View Where";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempViewWhere(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempViewWhere(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempViewLabel(var P: TestPage "N2 Nav Temp View Label")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempViewLabel(var P: TestPage "N2 Nav Temp View Label")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempViewLabel_OpenNew()
    var
        P: TestPage "N2 Nav Temp View Label";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempViewLabel(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempViewLabel(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardTempDelayed(var P: TestPage "N2 Card Temp Delayed")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardTempDelayed(var P: TestPage "N2 Card Temp Delayed")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryKeyCardTempDelayed(var P: TestPage "N2 Card Temp Delayed")
    begin
        P.KeyCtl.SetValue('A');
    end;

    [Test]
    procedure CardTempDelayed_OpenNew()
    var
        P: TestPage "N2 Card Temp Delayed";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TryKeyCardTempDelayed(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardTempDelayed(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseCardTempDelayed(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempActionWritesRec(var P: TestPage "N2 Nav Temp Action Writes Rec")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempActionWritesRec(var P: TestPage "N2 Nav Temp Action Writes Rec")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempActionWritesRec_OpenNew()
    var
        P: TestPage "N2 Nav Temp Action Writes Rec";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempActionWritesRec(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempActionWritesRec(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempActionRunObject(var P: TestPage "N2 Nav Temp Action RunObject")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempActionRunObject(var P: TestPage "N2 Nav Temp Action RunObject")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempActionRunObject_OpenNew()
    var
        P: TestPage "N2 Nav Temp Action RunObject";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempActionRunObject(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempActionRunObject(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempUsageLists(var P: TestPage "N2 Nav Temp Usage Lists")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempUsageLists(var P: TestPage "N2 Nav Temp Usage Lists")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempUsageLists_OpenNew()
    var
        P: TestPage "N2 Nav Temp Usage Lists";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempUsageLists(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempUsageLists(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempFieldEditable(var P: TestPage "N2 Nav Temp Field Editable")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempFieldEditable(var P: TestPage "N2 Nav Temp Field Editable")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempFieldEditable_OpenNew()
    var
        P: TestPage "N2 Nav Temp Field Editable";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempFieldEditable(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempFieldEditable(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTblFldEditable(var P: TestPage "N2 Nav Temp Tbl Fld Editable")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTblFldEditable(var P: TestPage "N2 Nav Temp Tbl Fld Editable")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempTblFldEditable_OpenNew()
    var
        P: TestPage "N2 Nav Temp Tbl Fld Editable";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempTblFldEditable(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempTblFldEditable(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardDbCode(var P: TestPage "N2 Card Db Code")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardDbCode(var P: TestPage "N2 Card Db Code")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryKeyCardDbCode(var P: TestPage "N2 Card Db Code")
    begin
        P.KeyCtl.SetValue('A');
    end;

    [Test]
    procedure CardDbCode_OpenNew()
    var
        P: TestPage "N2 Card Db Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TryKeyCardDbCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardDbCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseCardDbCode(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetDocumentTempCode(var P: TestPage "N2 Document Temp Code")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseDocumentTempCode(var P: TestPage "N2 Document Temp Code")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryKeyDocumentTempCode(var P: TestPage "N2 Document Temp Code")
    begin
        P.KeyCtl.SetValue('A');
    end;

    [Test]
    procedure DocumentTempCode_OpenNew()
    var
        P: TestPage "N2 Document Temp Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TryKeyDocumentTempCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetDocumentTempCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseDocumentTempCode(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardTempCode(var P: TestPage "N2 Card Temp Code")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardTempCode(var P: TestPage "N2 Card Temp Code")
    begin
        P.Close();
    end;

    [TryFunction]
    local procedure TryKeyCardTempCode(var P: TestPage "N2 Card Temp Code")
    begin
        P.KeyCtl.SetValue('A');
    end;

    [Test]
    procedure CardTempCode_OpenNew()
    var
        P: TestPage "N2 Card Temp Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TryKeyCardTempCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardTempCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseCardTempCode(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempGetVar(var P: TestPage "N2 Nav Temp Get Var")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempGetVar(var P: TestPage "N2 Nav Temp Get Var")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempGetVar_OpenNew()
    var
        P: TestPage "N2 Nav Temp Get Var";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempGetVar(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempGetVar(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetListTempRepeaterProp(var P: TestPage "N2 List Temp Repeater Prop")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseListTempRepeaterProp(var P: TestPage "N2 List Temp Repeater Prop")
    begin
        P.Close();
    end;

    [Test]
    procedure ListTempRepeaterProp_OpenNew()
    var
        P: TestPage "N2 List Temp Repeater Prop";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetListTempRepeaterProp(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseListTempRepeaterProp(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempGroupVisible(var P: TestPage "N2 Nav Temp Group Visible")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempGroupVisible(var P: TestPage "N2 Nav Temp Group Visible")
    begin
        P.Close();
    end;

    [Test]
    procedure NavTempGroupVisible_OpenNew()
    var
        P: TestPage "N2 Nav Temp Group Visible";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavTempGroupVisible(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavTempGroupVisible(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavDbNoModify(var P: TestPage "N2 Nav Db No Modify")
    begin
        P.LabelCtl.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavDbNoModify(var P: TestPage "N2 Nav Db No Modify")
    begin
        P.Close();
    end;

    [Test]
    procedure NavDbNoModify_OpenNew()
    var
        P: TestPage "N2 Nav Db No Modify";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.LabelCtl.Value();
        if TrySetNavDbNoModify(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode() + ':' + GetLastErrorText();
        R += ' shown=' + P.LabelCtl.Value();
        if TryCloseNavDbNoModify(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [Test]
    procedure CardTempCode_ReadKeyThenClose()
    var
        P: TestPage "N2 Card Temp Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        if TryKeyCardTempCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardTempCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode();
        R += ' key=' + P.KeyCtl.Value() + ' label=' + P.LabelCtl.Value();
        if TryCloseCardTempCode(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode();
        Error('%1 log=%2', R, Log.Take());
    end;

    [Test]
    procedure CardTempCode_SetValueAgain()
    var
        P: TestPage "N2 Card Temp Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        if TryKeyCardTempCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardTempCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode();
        P.LabelCtl.SetValue('Again');
        Error('%1 shown=%2', R, P.LabelCtl.Value());
    end;

    [Test]
    procedure CardTempCode_ActionAfterFailedInsert()
    var
        P: TestPage "N2 Card Temp Code";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        if TryKeyCardTempCode(P) then R += ' key=ok' else R += ' key=' + GetLastErrorText();
        if TrySetCardTempCode(P) then R += ' set=ok' else R += ' set=' + GetLastErrorCode();
        P.Next();
        Error('%1 label=%2', R, P.LabelCtl.Value());
    end;
}

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-openedit-method
// Scope: in-scope (Cloud)
// Fixtures used: Assert
// local object: the pages under test (their properties and extensions are what each row measures) and their table.
// Probe (al-runner issue 10776): a StandardDialog or NavigatePage over an empty view and with ModifyAllowed = false, a Page
// variable with Editable(false) run modally twice, Editable on a page extension by page type, and page captions. Each test
// collects what it sees into one text and asserts it once. Measured on BC 28.5.

table 76100 "PAG OMx Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 76101 "PAG OMx Dlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76102 "PAG OMx InsOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76103 "PAG OMx ModOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76104 "PAG OMx RoDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76105 "PAG OMx Nav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76106 "PAG OMx InsOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76107 "PAG OMx ModOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76108 "PAG OMx RoNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76109 "PAG OMx NavExpr"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    DataCaptionExpression = Rec.Name;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76110 "PAG OMx NavFld"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    DataCaptionFields = Name;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
page 76111 "PAG OMx XDoc"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76101 "PAG OMx XDoc E" extends "PAG OMx XDoc" { Editable = false; }
page 76112 "PAG OMx XPlus"
{
    PageType = ListPlus;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76102 "PAG OMx XPlus E" extends "PAG OMx XPlus" { Editable = false; }
page 76113 "PAG OMx XDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76103 "PAG OMx XDlg E" extends "PAG OMx XDlg" { Editable = false; }
page 76114 "PAG OMx XNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76104 "PAG OMx XNav E" extends "PAG OMx XNav" { Editable = false; }
page 76115 "PAG OMx XFDoc"
{
    PageType = Document;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76105 "PAG OMx XFDoc E" extends "PAG OMx XFDoc" { Editable = true; }
page 76116 "PAG OMx XFPlus"
{
    PageType = ListPlus;
    ApplicationArea = All;
    SourceTable = "PAG OMx Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; end;
    var Note: Text[30];
}
pageextension 76106 "PAG OMx XFPlus E" extends "PAG OMx XFPlus" { Editable = true; }
page 76150 "PAG OMx Launch"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { group(G) { field(X; X) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(AXDoc) { ApplicationArea = All; RunObject = page "PAG OMx XDoc"; RunPageMode = Create; } } }
    var X: Integer;
}
codeunit 76100 "PAG OMx DialogViewReuse"
{
    Subtype = Test;
    var
        Assert: Codeunit Assert;
        Saw: Text;
    local procedure Init()
    var Row: Record "PAG OMx Row";
    begin
        Saw := ''; Row.DeleteAll(); Row."No." := 'R1'; Row.Name := 'First'; Row.Insert(); Row."No." := 'R2'; Row.Name := 'Second'; Row.Insert(); Commit();
    end;
    local procedure S(What: Text; Value: Variant) begin Saw += What + '=' + Format(Value) + ';'; end;
    local procedure E(What: Text) begin Saw += What + '=ERR[' + GetLastErrorText() + '];'; end;
    [Test]
    procedure Pre_Dlg_None_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); P.Trap(); if not TryRun_Dlg(Pg) then E('run') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_None_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Dlg')]
    procedure Pre_Dlg_None_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); if not TryRun_Dlg(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_None_Handler');
    end;
    [Test]
    procedure Pre_Dlg_F_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); Pg.Editable(false); P.Trap(); if not TryRun_Dlg(Pg) then E('run') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_F_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Dlg')]
    procedure Pre_Dlg_F_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); Pg.Editable(false); if not TryRun_Dlg(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_F_Handler');
    end;
    [Test]
    procedure Pre_Dlg_T_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); Pg.Editable(true); P.Trap(); if not TryRun_Dlg(Pg) then E('run') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_T_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Dlg')]
    procedure Pre_Dlg_T_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); Pg.Editable(true); if not TryRun_Dlg(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Dlg_T_Handler');
    end;
    [Test]
    [HandlerFunctions('HM_Dlg')]
    procedure Seq_Dlg_ModalFalseThenReuse()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Dlg"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); Pg.Editable(false); Pg.RunModal(); Saw += '|'; Pg.RunModal(); Saw += '|'; P.OpenEdit(); R_Dlg(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=No;set=ok;|pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=No;set=ok;|pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;', Saw, 'Seq_Dlg_ModalFalseThenReuse');
    end;
    [Test]
    procedure Pre_Nav_None_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); P.Trap(); if not TryRun_Nav(Pg) then E('run') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_None_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Nav')]
    procedure Pre_Nav_None_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav";
    begin
        Saw := '';
        Init(); if not TryRun_Nav(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_None_Handler');
    end;
    [Test]
    procedure Pre_Nav_F_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); Pg.Editable(false); P.Trap(); if not TryRun_Nav(Pg) then E('run') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_F_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Nav')]
    procedure Pre_Nav_F_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav";
    begin
        Saw := '';
        Init(); Pg.Editable(false); if not TryRun_Nav(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_F_Handler');
    end;
    [Test]
    procedure Pre_Nav_T_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); Pg.Editable(true); P.Trap(); if not TryRun_Nav(Pg) then E('run') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_T_Trap');
    end;
    [Test]
    [HandlerFunctions('H_Nav')]
    procedure Pre_Nav_T_Handler()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav";
    begin
        Saw := '';
        Init(); Pg.Editable(true); if not TryRun_Nav(Pg) then E('run');
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Pre_Nav_T_Handler');
    end;
    [Test]
    [HandlerFunctions('HM_Nav')]
    procedure Seq_Nav_ModalFalseThenReuse()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx Nav"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); Pg.Editable(false); Pg.RunModal(); Saw += '|'; Pg.RunModal(); Saw += '|'; P.OpenEdit(); R_Nav(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=No;set=ok;|pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=No;set=ok;|pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;', Saw, 'Seq_Nav_ModalFalseThenReuse');
    end;
    [Test]
    procedure Cr_XDoc()
    var Row: Record "PAG OMx Row"; L: TestPage "PAG OMx Launch"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Init(); L.OpenEdit(); P.Trap(); if not TryAct_XDoc(L) then E('act') else begin R_XDoc(P); W_XDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc;no=;note=NEW;nameE=No;set=ok;rows=3;r1=First;blank=Typed;', Saw, 'Cr_XDoc');
    end;
    [Test]
    procedure Cr_XDoc_Empty()
    var Row: Record "PAG OMx Row"; L: TestPage "PAG OMx Launch"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); L.OpenEdit(); P.Trap(); if not TryAct_XDoc(L) then E('act') else begin R_XDoc(P); W_XDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc;no=;note=NEW;nameE=No;set=ok;rows=1;blank=Typed;', Saw, 'Cr_XDoc_Empty');
    end;
    [Test]
    procedure Empty_OpenNew_Dlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_Dlg(P) then E('open') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_Dlg');
    end;
    [Test]
    procedure Rows_OpenNew_Dlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); if not TOpenNew_Dlg(P) then E('open') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_Dlg');
    end;
    [Test]
    procedure Empty_OpenEdit_Dlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_Dlg(P) then E('open') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_Dlg');
    end;
    [Test]
    procedure Rows_OpenEdit_Dlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Dlg";
    begin
        Saw := '';
        Init(); if not TOpenEdit_Dlg(P) then E('open') else begin R_Dlg(P); W_Dlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Dlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_Dlg');
    end;
    [Test]
    procedure Empty_OpenNew_Nav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_Nav(P) then E('open') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_Nav');
    end;
    [Test]
    procedure Rows_OpenNew_Nav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); if not TOpenNew_Nav(P) then E('open') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_Nav');
    end;
    [Test]
    procedure Empty_OpenEdit_Nav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_Nav(P) then E('open') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_Nav');
    end;
    [Test]
    procedure Rows_OpenEdit_Nav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx Nav";
    begin
        Saw := '';
        Init(); if not TOpenEdit_Nav(P) then E('open') else begin R_Nav(P); W_Nav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx Nav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_Nav');
    end;
    [Test]
    procedure Empty_OpenNew_InsOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_InsOffDlg(P) then E('open') else begin R_InsOffDlg(P); W_InsOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_InsOffDlg');
    end;
    [Test]
    procedure Rows_OpenNew_InsOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffDlg";
    begin
        Saw := '';
        Init(); if not TOpenNew_InsOffDlg(P) then E('open') else begin R_InsOffDlg(P); W_InsOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_InsOffDlg');
    end;
    [Test]
    procedure Empty_OpenEdit_InsOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_InsOffDlg(P) then E('open') else begin R_InsOffDlg(P); W_InsOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_InsOffDlg');
    end;
    [Test]
    procedure Rows_OpenEdit_InsOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffDlg";
    begin
        Saw := '';
        Init(); if not TOpenEdit_InsOffDlg(P) then E('open') else begin R_InsOffDlg(P); W_InsOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_InsOffDlg');
    end;
    [Test]
    procedure Empty_OpenNew_ModOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_ModOffDlg(P) then E('open') else begin R_ModOffDlg(P); W_ModOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_ModOffDlg');
    end;
    [Test]
    procedure Rows_OpenNew_ModOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffDlg";
    begin
        Saw := '';
        Init(); if not TOpenNew_ModOffDlg(P) then E('open') else begin R_ModOffDlg(P); W_ModOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffDlg - R1;no=R1;note=;nameE=No;set=ok;close=ERR[Page cannot be saved.];rows=2;r1=First;', Saw, 'Rows_OpenNew_ModOffDlg');
    end;
    [Test]
    procedure Empty_OpenEdit_ModOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_ModOffDlg(P) then E('open') else begin R_ModOffDlg(P); W_ModOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_ModOffDlg');
    end;
    [Test]
    procedure Rows_OpenEdit_ModOffDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffDlg";
    begin
        Saw := '';
        Init(); if not TOpenEdit_ModOffDlg(P) then E('open') else begin R_ModOffDlg(P); W_ModOffDlg(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffDlg - R1;no=R1;note=;nameE=No;set=ok;close=ERR[Page cannot be saved.];rows=2;r1=First;', Saw, 'Rows_OpenEdit_ModOffDlg');
    end;
    [Test]
    procedure Empty_OpenNew_RoDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_RoDlg(P) then E('open') else begin R_RoDlg(P); W_RoDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_RoDlg');
    end;
    [Test]
    procedure Rows_OpenNew_RoDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoDlg";
    begin
        Saw := '';
        Init(); if not TOpenNew_RoDlg(P) then E('open') else begin R_RoDlg(P); W_RoDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoDlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_RoDlg');
    end;
    [Test]
    procedure Empty_OpenEdit_RoDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoDlg";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_RoDlg(P) then E('open') else begin R_RoDlg(P); W_RoDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_RoDlg');
    end;
    [Test]
    procedure Rows_OpenEdit_RoDlg()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoDlg";
    begin
        Saw := '';
        Init(); if not TOpenEdit_RoDlg(P) then E('open') else begin R_RoDlg(P); W_RoDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoDlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_RoDlg');
    end;
    [Test]
    procedure Empty_OpenNew_InsOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_InsOffNav(P) then E('open') else begin R_InsOffNav(P); W_InsOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_InsOffNav');
    end;
    [Test]
    procedure Rows_OpenNew_InsOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffNav";
    begin
        Saw := '';
        Init(); if not TOpenNew_InsOffNav(P) then E('open') else begin R_InsOffNav(P); W_InsOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_InsOffNav');
    end;
    [Test]
    procedure Empty_OpenEdit_InsOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_InsOffNav(P) then E('open') else begin R_InsOffNav(P); W_InsOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_InsOffNav');
    end;
    [Test]
    procedure Rows_OpenEdit_InsOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx InsOffNav";
    begin
        Saw := '';
        Init(); if not TOpenEdit_InsOffNav(P) then E('open') else begin R_InsOffNav(P); W_InsOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx InsOffNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_InsOffNav');
    end;
    [Test]
    procedure Empty_OpenNew_ModOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_ModOffNav(P) then E('open') else begin R_ModOffNav(P); W_ModOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_ModOffNav');
    end;
    [Test]
    procedure Rows_OpenNew_ModOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffNav";
    begin
        Saw := '';
        Init(); if not TOpenNew_ModOffNav(P) then E('open') else begin R_ModOffNav(P); W_ModOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffNav;no=R1;note=;nameE=No;set=ok;close=ERR[Page cannot be saved.];rows=2;r1=First;', Saw, 'Rows_OpenNew_ModOffNav');
    end;
    [Test]
    procedure Empty_OpenEdit_ModOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_ModOffNav(P) then E('open') else begin R_ModOffNav(P); W_ModOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_ModOffNav');
    end;
    [Test]
    procedure Rows_OpenEdit_ModOffNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx ModOffNav";
    begin
        Saw := '';
        Init(); if not TOpenEdit_ModOffNav(P) then E('open') else begin R_ModOffNav(P); W_ModOffNav(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx ModOffNav;no=R1;note=;nameE=No;set=ok;close=ERR[Page cannot be saved.];rows=2;r1=First;', Saw, 'Rows_OpenEdit_ModOffNav');
    end;
    [Test]
    procedure Empty_OpenNew_RoNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_RoNav(P) then E('open') else begin R_RoNav(P); W_RoNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_RoNav');
    end;
    [Test]
    procedure Rows_OpenNew_RoNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoNav";
    begin
        Saw := '';
        Init(); if not TOpenNew_RoNav(P) then E('open') else begin R_RoNav(P); W_RoNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoNav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_RoNav');
    end;
    [Test]
    procedure Empty_OpenEdit_RoNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoNav";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_RoNav(P) then E('open') else begin R_RoNav(P); W_RoNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_RoNav');
    end;
    [Test]
    procedure Rows_OpenEdit_RoNav()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx RoNav";
    begin
        Saw := '';
        Init(); if not TOpenEdit_RoNav(P) then E('open') else begin R_RoNav(P); W_RoNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx RoNav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_RoNav');
    end;
    [Test]
    procedure Empty_OpenNew_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_NavExpr(P) then E('open') else begin R_NavExpr(P); W_NavExpr(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_NavExpr');
    end;
    [Test]
    procedure Rows_OpenNew_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); if not TOpenNew_NavExpr(P) then E('open') else begin R_NavExpr(P); W_NavExpr(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_NavExpr');
    end;
    [Test]
    procedure Empty_OpenEdit_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_NavExpr(P) then E('open') else begin R_NavExpr(P); W_NavExpr(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_NavExpr');
    end;
    [Test]
    procedure Rows_OpenEdit_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); if not TOpenEdit_NavExpr(P) then E('open') else begin R_NavExpr(P); W_NavExpr(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_NavExpr');
    end;
    [Test]
    procedure Empty_OpenNew_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenNew_NavFld(P) then E('open') else begin R_NavFld(P); W_NavFld(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenNew_NavFld');
    end;
    [Test]
    procedure Rows_OpenNew_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); if not TOpenNew_NavFld(P) then E('open') else begin R_NavFld(P); W_NavFld(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenNew_NavFld');
    end;
    [Test]
    procedure Empty_OpenEdit_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Row.DeleteAll(); Commit(); if not TOpenEdit_NavFld(P) then E('open') else begin R_NavFld(P); W_NavFld(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;', Saw, 'Empty_OpenEdit_NavFld');
    end;
    [Test]
    procedure Rows_OpenEdit_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); if not TOpenEdit_NavFld(P) then E('open') else begin R_NavFld(P); W_NavFld(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Rows_OpenEdit_NavFld');
    end;
    [Test]
    procedure Run_NavExpr()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx NavExpr"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_NavExpr(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=R1;note=;nameE=Yes;', Saw, 'Run_NavExpr');
    end;
    [Test]
    [HandlerFunctions('HM_NavExpr')]
    procedure Modal_NavExpr()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); Pg.RunModal();
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=R1;note=;nameE=Yes;set=ok;', Saw, 'Modal_NavExpr');
    end;
    [Test]
    procedure EditNew_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); P.OpenEdit(); if not TNew_NavExpr(P) then E('new'); R_NavExpr(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=;note=NEW;nameE=Yes;', Saw, 'EditNew_NavExpr');
    end;
    [Test]
    procedure EditSecond_NavExpr()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavExpr";
    begin
        Saw := '';
        Init(); P.OpenEdit(); P.GoToKey('R2'); R_NavExpr(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavExpr;no=R2;note=;nameE=Yes;', Saw, 'EditSecond_NavExpr');
    end;
    [Test]
    procedure Run_NavFld()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx NavFld"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_NavFld(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=R1;note=;nameE=Yes;', Saw, 'Run_NavFld');
    end;
    [Test]
    [HandlerFunctions('HM_NavFld')]
    procedure Modal_NavFld()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); Pg.RunModal();
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=R1;note=;nameE=Yes;set=ok;', Saw, 'Modal_NavFld');
    end;
    [Test]
    procedure EditNew_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); P.OpenEdit(); if not TNew_NavFld(P) then E('new'); R_NavFld(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=;note=NEW;nameE=Yes;', Saw, 'EditNew_NavFld');
    end;
    [Test]
    procedure EditSecond_NavFld()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx NavFld";
    begin
        Saw := '';
        Init(); P.OpenEdit(); P.GoToKey('R2'); R_NavFld(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx NavFld;no=R2;note=;nameE=Yes;', Saw, 'EditSecond_NavFld');
    end;
    [Test]
    procedure Xt_XDoc_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Init(); if not TOpenNew_XDoc(P) then E('open') else begin R_XDoc(P); W_XDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDoc_OpenNew');
    end;
    [Test]
    procedure Xt_XDoc_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XDoc(P) then E('open') else begin R_XDoc(P); W_XDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDoc_OpenEdit');
    end;
    [Test]
    procedure Xt_XDoc_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Init(); if not TOpenView_XDoc(P) then E('open') else begin R_XDoc(P); W_XDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDoc_OpenView');
    end;
    [Test]
    procedure Xt_XDoc_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx XDoc"; P: TestPage "PAG OMx XDoc";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_XDoc(P); W_XDoc(P);
        Assert.AreEqual('pe=No;cap=PAG OMx XDoc - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDoc_Trap');
    end;
    [Test]
    procedure Xt_XPlus_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XPlus";
    begin
        Saw := '';
        Init(); if not TOpenNew_XPlus(P) then E('open') else begin R_XPlus(P); W_XPlus(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XPlus - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XPlus_OpenNew');
    end;
    [Test]
    procedure Xt_XPlus_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XPlus";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XPlus(P) then E('open') else begin R_XPlus(P); W_XPlus(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XPlus - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XPlus_OpenEdit');
    end;
    [Test]
    procedure Xt_XPlus_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XPlus";
    begin
        Saw := '';
        Init(); if not TOpenView_XPlus(P) then E('open') else begin R_XPlus(P); W_XPlus(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XPlus - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XPlus_OpenView');
    end;
    [Test]
    procedure Xt_XPlus_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx XPlus"; P: TestPage "PAG OMx XPlus";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_XPlus(P); W_XPlus(P);
        Assert.AreEqual('pe=No;cap=PAG OMx XPlus - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XPlus_Trap');
    end;
    [Test]
    procedure Xt_XDlg_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDlg";
    begin
        Saw := '';
        Init(); if not TOpenNew_XDlg(P) then E('open') else begin R_XDlg(P); W_XDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDlg_OpenNew');
    end;
    [Test]
    procedure Xt_XDlg_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDlg";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XDlg(P) then E('open') else begin R_XDlg(P); W_XDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDlg_OpenEdit');
    end;
    [Test]
    procedure Xt_XDlg_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XDlg";
    begin
        Saw := '';
        Init(); if not TOpenView_XDlg(P) then E('open') else begin R_XDlg(P); W_XDlg(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XDlg - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XDlg_OpenView');
    end;
    [Test]
    procedure Xt_XNav_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XNav";
    begin
        Saw := '';
        Init(); if not TOpenNew_XNav(P) then E('open') else begin R_XNav(P); W_XNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XNav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XNav_OpenNew');
    end;
    [Test]
    procedure Xt_XNav_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XNav";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XNav(P) then E('open') else begin R_XNav(P); W_XNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XNav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XNav_OpenEdit');
    end;
    [Test]
    procedure Xt_XNav_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XNav";
    begin
        Saw := '';
        Init(); if not TOpenView_XNav(P) then E('open') else begin R_XNav(P); W_XNav(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XNav;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XNav_OpenView');
    end;
    [Test]
    procedure Xt_XFDoc_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFDoc";
    begin
        Saw := '';
        Init(); if not TOpenNew_XFDoc(P) then E('open') else begin R_XFDoc(P); W_XFDoc(P); end;
        Assert.AreEqual('pe=Yes;cap=New - PAG OMx XFDoc;no=;note=NEW;nameE=Yes;set=ok;rows=3;r1=First;blank=Typed;', Saw, 'Xt_XFDoc_OpenNew');
    end;
    [Test]
    procedure Xt_XFDoc_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFDoc";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XFDoc(P) then E('open') else begin R_XFDoc(P); W_XFDoc(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx XFDoc - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFDoc_OpenEdit');
    end;
    [Test]
    procedure Xt_XFDoc_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFDoc";
    begin
        Saw := '';
        Init(); if not TOpenView_XFDoc(P) then E('open') else begin R_XFDoc(P); W_XFDoc(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XFDoc - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFDoc_OpenView');
    end;
    [Test]
    procedure Xt_XFDoc_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx XFDoc"; P: TestPage "PAG OMx XFDoc";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_XFDoc(P); W_XFDoc(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx XFDoc - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFDoc_Trap');
    end;
    [Test]
    procedure Xt_XFPlus_OpenNew()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFPlus";
    begin
        Saw := '';
        Init(); if not TOpenNew_XFPlus(P) then E('open') else begin R_XFPlus(P); W_XFPlus(P); end;
        Assert.AreEqual('pe=Yes;cap=New - PAG OMx XFPlus;no=;note=NEW;nameE=Yes;set=ok;rows=3;r1=First;blank=Typed;', Saw, 'Xt_XFPlus_OpenNew');
    end;
    [Test]
    procedure Xt_XFPlus_OpenEdit()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFPlus";
    begin
        Saw := '';
        Init(); if not TOpenEdit_XFPlus(P) then E('open') else begin R_XFPlus(P); W_XFPlus(P); end;
        Assert.AreEqual('pe=Yes;cap=PAG OMx XFPlus - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFPlus_OpenEdit');
    end;
    [Test]
    procedure Xt_XFPlus_OpenView()
    var Row: Record "PAG OMx Row"; P: TestPage "PAG OMx XFPlus";
    begin
        Saw := '';
        Init(); if not TOpenView_XFPlus(P) then E('open') else begin R_XFPlus(P); W_XFPlus(P); end;
        Assert.AreEqual('pe=No;cap=PAG OMx XFPlus - R1;no=R1;note=;nameE=No;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFPlus_OpenView');
    end;
    [Test]
    procedure Xt_XFPlus_Trap()
    var Row: Record "PAG OMx Row"; Pg: Page "PAG OMx XFPlus"; P: TestPage "PAG OMx XFPlus";
    begin
        Saw := '';
        Init(); P.Trap(); Pg.Run(); R_XFPlus(P); W_XFPlus(P);
        Assert.AreEqual('pe=Yes;cap=PAG OMx XFPlus - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;', Saw, 'Xt_XFPlus_Trap');
    end;
    [TryFunction] local procedure TPe_Dlg(var P: TestPage "PAG OMx Dlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_Dlg(var P: TestPage "PAG OMx Dlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_Dlg(var P: TestPage "PAG OMx Dlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_Dlg(var P: TestPage "PAG OMx Dlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_Dlg(var P: TestPage "PAG OMx Dlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_Dlg(var P: TestPage "PAG OMx Dlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_Dlg(var P: TestPage "PAG OMx Dlg") begin P.Close(); end;
    [TryFunction] local procedure TNew_Dlg(var P: TestPage "PAG OMx Dlg") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_Dlg(var P: TestPage "PAG OMx Dlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_Dlg(var P: TestPage "PAG OMx Dlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_Dlg(var P: TestPage "PAG OMx Dlg") begin P.OpenView(); end;
    local procedure R_Dlg(var P: TestPage "PAG OMx Dlg")
    begin
        if not TPe_Dlg(P) then E('pe'); if not TCap_Dlg(P) then E('cap'); if not TNo_Dlg(P) then E('no'); if not TNote_Dlg(P) then E('note'); if not TNameE_Dlg(P) then E('nameE');
    end;
    local procedure W_Dlg(var P: TestPage "PAG OMx Dlg")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_Dlg(P) then E('set') else S('set', 'ok'); if not TClose_Dlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_Dlg(var P: TestPage "PAG OMx Dlg") begin R_Dlg(P); W_Dlg(P); end;
    [ModalPageHandler] procedure HM_Dlg(var P: TestPage "PAG OMx Dlg") begin R_Dlg(P); if not TSet_Dlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_Dlg(var Pg: Page "PAG OMx Dlg") begin Pg.Run(); end;
    [TryFunction] local procedure TPe_Nav(var P: TestPage "PAG OMx Nav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_Nav(var P: TestPage "PAG OMx Nav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_Nav(var P: TestPage "PAG OMx Nav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_Nav(var P: TestPage "PAG OMx Nav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_Nav(var P: TestPage "PAG OMx Nav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_Nav(var P: TestPage "PAG OMx Nav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_Nav(var P: TestPage "PAG OMx Nav") begin P.Close(); end;
    [TryFunction] local procedure TNew_Nav(var P: TestPage "PAG OMx Nav") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_Nav(var P: TestPage "PAG OMx Nav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_Nav(var P: TestPage "PAG OMx Nav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_Nav(var P: TestPage "PAG OMx Nav") begin P.OpenView(); end;
    local procedure R_Nav(var P: TestPage "PAG OMx Nav")
    begin
        if not TPe_Nav(P) then E('pe'); if not TCap_Nav(P) then E('cap'); if not TNo_Nav(P) then E('no'); if not TNote_Nav(P) then E('note'); if not TNameE_Nav(P) then E('nameE');
    end;
    local procedure W_Nav(var P: TestPage "PAG OMx Nav")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_Nav(P) then E('set') else S('set', 'ok'); if not TClose_Nav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_Nav(var P: TestPage "PAG OMx Nav") begin R_Nav(P); W_Nav(P); end;
    [ModalPageHandler] procedure HM_Nav(var P: TestPage "PAG OMx Nav") begin R_Nav(P); if not TSet_Nav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_Nav(var Pg: Page "PAG OMx Nav") begin Pg.Run(); end;
    [TryFunction] local procedure TPe_XDoc(var P: TestPage "PAG OMx XDoc") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XDoc(var P: TestPage "PAG OMx XDoc") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XDoc(var P: TestPage "PAG OMx XDoc") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XDoc(var P: TestPage "PAG OMx XDoc") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XDoc(var P: TestPage "PAG OMx XDoc") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XDoc(var P: TestPage "PAG OMx XDoc") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XDoc(var P: TestPage "PAG OMx XDoc") begin P.Close(); end;
    [TryFunction] local procedure TNew_XDoc(var P: TestPage "PAG OMx XDoc") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XDoc(var P: TestPage "PAG OMx XDoc") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XDoc(var P: TestPage "PAG OMx XDoc") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XDoc(var P: TestPage "PAG OMx XDoc") begin P.OpenView(); end;
    local procedure R_XDoc(var P: TestPage "PAG OMx XDoc")
    begin
        if not TPe_XDoc(P) then E('pe'); if not TCap_XDoc(P) then E('cap'); if not TNo_XDoc(P) then E('no'); if not TNote_XDoc(P) then E('note'); if not TNameE_XDoc(P) then E('nameE');
    end;
    local procedure W_XDoc(var P: TestPage "PAG OMx XDoc")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XDoc(P) then E('set') else S('set', 'ok'); if not TClose_XDoc(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XDoc(var P: TestPage "PAG OMx XDoc") begin R_XDoc(P); W_XDoc(P); end;
    [ModalPageHandler] procedure HM_XDoc(var P: TestPage "PAG OMx XDoc") begin R_XDoc(P); if not TSet_XDoc(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryAct_XDoc(var L: TestPage "PAG OMx Launch") begin L.AXDoc.Invoke(); end;
    [TryFunction] local procedure TPe_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TNew_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin P.OpenView(); end;
    local procedure R_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg")
    begin
        if not TPe_InsOffDlg(P) then E('pe'); if not TCap_InsOffDlg(P) then E('cap'); if not TNo_InsOffDlg(P) then E('no'); if not TNote_InsOffDlg(P) then E('note'); if not TNameE_InsOffDlg(P) then E('nameE');
    end;
    local procedure W_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_InsOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_InsOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin R_InsOffDlg(P); W_InsOffDlg(P); end;
    [ModalPageHandler] procedure HM_InsOffDlg(var P: TestPage "PAG OMx InsOffDlg") begin R_InsOffDlg(P); if not TSet_InsOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TNew_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin P.OpenView(); end;
    local procedure R_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg")
    begin
        if not TPe_ModOffDlg(P) then E('pe'); if not TCap_ModOffDlg(P) then E('cap'); if not TNo_ModOffDlg(P) then E('no'); if not TNote_ModOffDlg(P) then E('note'); if not TNameE_ModOffDlg(P) then E('nameE');
    end;
    local procedure W_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_ModOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_ModOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin R_ModOffDlg(P); W_ModOffDlg(P); end;
    [ModalPageHandler] procedure HM_ModOffDlg(var P: TestPage "PAG OMx ModOffDlg") begin R_ModOffDlg(P); if not TSet_ModOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_RoDlg(var P: TestPage "PAG OMx RoDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RoDlg(var P: TestPage "PAG OMx RoDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RoDlg(var P: TestPage "PAG OMx RoDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RoDlg(var P: TestPage "PAG OMx RoDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RoDlg(var P: TestPage "PAG OMx RoDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.Close(); end;
    [TryFunction] local procedure TNew_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RoDlg(var P: TestPage "PAG OMx RoDlg") begin P.OpenView(); end;
    local procedure R_RoDlg(var P: TestPage "PAG OMx RoDlg")
    begin
        if not TPe_RoDlg(P) then E('pe'); if not TCap_RoDlg(P) then E('cap'); if not TNo_RoDlg(P) then E('no'); if not TNote_RoDlg(P) then E('note'); if not TNameE_RoDlg(P) then E('nameE');
    end;
    local procedure W_RoDlg(var P: TestPage "PAG OMx RoDlg")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_RoDlg(P) then E('set') else S('set', 'ok'); if not TClose_RoDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_RoDlg(var P: TestPage "PAG OMx RoDlg") begin R_RoDlg(P); W_RoDlg(P); end;
    [ModalPageHandler] procedure HM_RoDlg(var P: TestPage "PAG OMx RoDlg") begin R_RoDlg(P); if not TSet_RoDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.Close(); end;
    [TryFunction] local procedure TNew_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin P.OpenView(); end;
    local procedure R_InsOffNav(var P: TestPage "PAG OMx InsOffNav")
    begin
        if not TPe_InsOffNav(P) then E('pe'); if not TCap_InsOffNav(P) then E('cap'); if not TNo_InsOffNav(P) then E('no'); if not TNote_InsOffNav(P) then E('note'); if not TNameE_InsOffNav(P) then E('nameE');
    end;
    local procedure W_InsOffNav(var P: TestPage "PAG OMx InsOffNav")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_InsOffNav(P) then E('set') else S('set', 'ok'); if not TClose_InsOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin R_InsOffNav(P); W_InsOffNav(P); end;
    [ModalPageHandler] procedure HM_InsOffNav(var P: TestPage "PAG OMx InsOffNav") begin R_InsOffNav(P); if not TSet_InsOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.Close(); end;
    [TryFunction] local procedure TNew_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin P.OpenView(); end;
    local procedure R_ModOffNav(var P: TestPage "PAG OMx ModOffNav")
    begin
        if not TPe_ModOffNav(P) then E('pe'); if not TCap_ModOffNav(P) then E('cap'); if not TNo_ModOffNav(P) then E('no'); if not TNote_ModOffNav(P) then E('note'); if not TNameE_ModOffNav(P) then E('nameE');
    end;
    local procedure W_ModOffNav(var P: TestPage "PAG OMx ModOffNav")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_ModOffNav(P) then E('set') else S('set', 'ok'); if not TClose_ModOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin R_ModOffNav(P); W_ModOffNav(P); end;
    [ModalPageHandler] procedure HM_ModOffNav(var P: TestPage "PAG OMx ModOffNav") begin R_ModOffNav(P); if not TSet_ModOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_RoNav(var P: TestPage "PAG OMx RoNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RoNav(var P: TestPage "PAG OMx RoNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RoNav(var P: TestPage "PAG OMx RoNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RoNav(var P: TestPage "PAG OMx RoNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RoNav(var P: TestPage "PAG OMx RoNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RoNav(var P: TestPage "PAG OMx RoNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RoNav(var P: TestPage "PAG OMx RoNav") begin P.Close(); end;
    [TryFunction] local procedure TNew_RoNav(var P: TestPage "PAG OMx RoNav") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_RoNav(var P: TestPage "PAG OMx RoNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RoNav(var P: TestPage "PAG OMx RoNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RoNav(var P: TestPage "PAG OMx RoNav") begin P.OpenView(); end;
    local procedure R_RoNav(var P: TestPage "PAG OMx RoNav")
    begin
        if not TPe_RoNav(P) then E('pe'); if not TCap_RoNav(P) then E('cap'); if not TNo_RoNav(P) then E('no'); if not TNote_RoNav(P) then E('note'); if not TNameE_RoNav(P) then E('nameE');
    end;
    local procedure W_RoNav(var P: TestPage "PAG OMx RoNav")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_RoNav(P) then E('set') else S('set', 'ok'); if not TClose_RoNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_RoNav(var P: TestPage "PAG OMx RoNav") begin R_RoNav(P); W_RoNav(P); end;
    [ModalPageHandler] procedure HM_RoNav(var P: TestPage "PAG OMx RoNav") begin R_RoNav(P); if not TSet_RoNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_NavExpr(var P: TestPage "PAG OMx NavExpr") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_NavExpr(var P: TestPage "PAG OMx NavExpr") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_NavExpr(var P: TestPage "PAG OMx NavExpr") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_NavExpr(var P: TestPage "PAG OMx NavExpr") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_NavExpr(var P: TestPage "PAG OMx NavExpr") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.Close(); end;
    [TryFunction] local procedure TNew_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavExpr(var P: TestPage "PAG OMx NavExpr") begin P.OpenView(); end;
    local procedure R_NavExpr(var P: TestPage "PAG OMx NavExpr")
    begin
        if not TPe_NavExpr(P) then E('pe'); if not TCap_NavExpr(P) then E('cap'); if not TNo_NavExpr(P) then E('no'); if not TNote_NavExpr(P) then E('note'); if not TNameE_NavExpr(P) then E('nameE');
    end;
    local procedure W_NavExpr(var P: TestPage "PAG OMx NavExpr")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_NavExpr(P) then E('set') else S('set', 'ok'); if not TClose_NavExpr(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_NavExpr(var P: TestPage "PAG OMx NavExpr") begin R_NavExpr(P); W_NavExpr(P); end;
    [ModalPageHandler] procedure HM_NavExpr(var P: TestPage "PAG OMx NavExpr") begin R_NavExpr(P); if not TSet_NavExpr(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_NavFld(var P: TestPage "PAG OMx NavFld") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_NavFld(var P: TestPage "PAG OMx NavFld") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_NavFld(var P: TestPage "PAG OMx NavFld") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_NavFld(var P: TestPage "PAG OMx NavFld") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_NavFld(var P: TestPage "PAG OMx NavFld") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavFld(var P: TestPage "PAG OMx NavFld") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavFld(var P: TestPage "PAG OMx NavFld") begin P.Close(); end;
    [TryFunction] local procedure TNew_NavFld(var P: TestPage "PAG OMx NavFld") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_NavFld(var P: TestPage "PAG OMx NavFld") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavFld(var P: TestPage "PAG OMx NavFld") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavFld(var P: TestPage "PAG OMx NavFld") begin P.OpenView(); end;
    local procedure R_NavFld(var P: TestPage "PAG OMx NavFld")
    begin
        if not TPe_NavFld(P) then E('pe'); if not TCap_NavFld(P) then E('cap'); if not TNo_NavFld(P) then E('no'); if not TNote_NavFld(P) then E('note'); if not TNameE_NavFld(P) then E('nameE');
    end;
    local procedure W_NavFld(var P: TestPage "PAG OMx NavFld")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_NavFld(P) then E('set') else S('set', 'ok'); if not TClose_NavFld(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_NavFld(var P: TestPage "PAG OMx NavFld") begin R_NavFld(P); W_NavFld(P); end;
    [ModalPageHandler] procedure HM_NavFld(var P: TestPage "PAG OMx NavFld") begin R_NavFld(P); if not TSet_NavFld(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_XPlus(var P: TestPage "PAG OMx XPlus") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XPlus(var P: TestPage "PAG OMx XPlus") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XPlus(var P: TestPage "PAG OMx XPlus") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XPlus(var P: TestPage "PAG OMx XPlus") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XPlus(var P: TestPage "PAG OMx XPlus") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XPlus(var P: TestPage "PAG OMx XPlus") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XPlus(var P: TestPage "PAG OMx XPlus") begin P.Close(); end;
    [TryFunction] local procedure TNew_XPlus(var P: TestPage "PAG OMx XPlus") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XPlus(var P: TestPage "PAG OMx XPlus") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XPlus(var P: TestPage "PAG OMx XPlus") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XPlus(var P: TestPage "PAG OMx XPlus") begin P.OpenView(); end;
    local procedure R_XPlus(var P: TestPage "PAG OMx XPlus")
    begin
        if not TPe_XPlus(P) then E('pe'); if not TCap_XPlus(P) then E('cap'); if not TNo_XPlus(P) then E('no'); if not TNote_XPlus(P) then E('note'); if not TNameE_XPlus(P) then E('nameE');
    end;
    local procedure W_XPlus(var P: TestPage "PAG OMx XPlus")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XPlus(P) then E('set') else S('set', 'ok'); if not TClose_XPlus(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XPlus(var P: TestPage "PAG OMx XPlus") begin R_XPlus(P); W_XPlus(P); end;
    [ModalPageHandler] procedure HM_XPlus(var P: TestPage "PAG OMx XPlus") begin R_XPlus(P); if not TSet_XPlus(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_XDlg(var P: TestPage "PAG OMx XDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XDlg(var P: TestPage "PAG OMx XDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XDlg(var P: TestPage "PAG OMx XDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XDlg(var P: TestPage "PAG OMx XDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XDlg(var P: TestPage "PAG OMx XDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XDlg(var P: TestPage "PAG OMx XDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XDlg(var P: TestPage "PAG OMx XDlg") begin P.Close(); end;
    [TryFunction] local procedure TNew_XDlg(var P: TestPage "PAG OMx XDlg") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XDlg(var P: TestPage "PAG OMx XDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XDlg(var P: TestPage "PAG OMx XDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XDlg(var P: TestPage "PAG OMx XDlg") begin P.OpenView(); end;
    local procedure R_XDlg(var P: TestPage "PAG OMx XDlg")
    begin
        if not TPe_XDlg(P) then E('pe'); if not TCap_XDlg(P) then E('cap'); if not TNo_XDlg(P) then E('no'); if not TNote_XDlg(P) then E('note'); if not TNameE_XDlg(P) then E('nameE');
    end;
    local procedure W_XDlg(var P: TestPage "PAG OMx XDlg")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XDlg(P) then E('set') else S('set', 'ok'); if not TClose_XDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XDlg(var P: TestPage "PAG OMx XDlg") begin R_XDlg(P); W_XDlg(P); end;
    [ModalPageHandler] procedure HM_XDlg(var P: TestPage "PAG OMx XDlg") begin R_XDlg(P); if not TSet_XDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_XNav(var P: TestPage "PAG OMx XNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XNav(var P: TestPage "PAG OMx XNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XNav(var P: TestPage "PAG OMx XNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XNav(var P: TestPage "PAG OMx XNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XNav(var P: TestPage "PAG OMx XNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XNav(var P: TestPage "PAG OMx XNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XNav(var P: TestPage "PAG OMx XNav") begin P.Close(); end;
    [TryFunction] local procedure TNew_XNav(var P: TestPage "PAG OMx XNav") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XNav(var P: TestPage "PAG OMx XNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XNav(var P: TestPage "PAG OMx XNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XNav(var P: TestPage "PAG OMx XNav") begin P.OpenView(); end;
    local procedure R_XNav(var P: TestPage "PAG OMx XNav")
    begin
        if not TPe_XNav(P) then E('pe'); if not TCap_XNav(P) then E('cap'); if not TNo_XNav(P) then E('no'); if not TNote_XNav(P) then E('note'); if not TNameE_XNav(P) then E('nameE');
    end;
    local procedure W_XNav(var P: TestPage "PAG OMx XNav")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XNav(P) then E('set') else S('set', 'ok'); if not TClose_XNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XNav(var P: TestPage "PAG OMx XNav") begin R_XNav(P); W_XNav(P); end;
    [ModalPageHandler] procedure HM_XNav(var P: TestPage "PAG OMx XNav") begin R_XNav(P); if not TSet_XNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_XFDoc(var P: TestPage "PAG OMx XFDoc") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XFDoc(var P: TestPage "PAG OMx XFDoc") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XFDoc(var P: TestPage "PAG OMx XFDoc") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XFDoc(var P: TestPage "PAG OMx XFDoc") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XFDoc(var P: TestPage "PAG OMx XFDoc") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.Close(); end;
    [TryFunction] local procedure TNew_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XFDoc(var P: TestPage "PAG OMx XFDoc") begin P.OpenView(); end;
    local procedure R_XFDoc(var P: TestPage "PAG OMx XFDoc")
    begin
        if not TPe_XFDoc(P) then E('pe'); if not TCap_XFDoc(P) then E('cap'); if not TNo_XFDoc(P) then E('no'); if not TNote_XFDoc(P) then E('note'); if not TNameE_XFDoc(P) then E('nameE');
    end;
    local procedure W_XFDoc(var P: TestPage "PAG OMx XFDoc")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XFDoc(P) then E('set') else S('set', 'ok'); if not TClose_XFDoc(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XFDoc(var P: TestPage "PAG OMx XFDoc") begin R_XFDoc(P); W_XFDoc(P); end;
    [ModalPageHandler] procedure HM_XFDoc(var P: TestPage "PAG OMx XFDoc") begin R_XFDoc(P); if not TSet_XFDoc(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TPe_XFPlus(var P: TestPage "PAG OMx XFPlus") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XFPlus(var P: TestPage "PAG OMx XFPlus") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XFPlus(var P: TestPage "PAG OMx XFPlus") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XFPlus(var P: TestPage "PAG OMx XFPlus") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XFPlus(var P: TestPage "PAG OMx XFPlus") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.Close(); end;
    [TryFunction] local procedure TNew_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.New(); end;
    [TryFunction] local procedure TOpenNew_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XFPlus(var P: TestPage "PAG OMx XFPlus") begin P.OpenView(); end;
    local procedure R_XFPlus(var P: TestPage "PAG OMx XFPlus")
    begin
        if not TPe_XFPlus(P) then E('pe'); if not TCap_XFPlus(P) then E('cap'); if not TNo_XFPlus(P) then E('no'); if not TNote_XFPlus(P) then E('note'); if not TNameE_XFPlus(P) then E('nameE');
    end;
    local procedure W_XFPlus(var P: TestPage "PAG OMx XFPlus")
    var Row: Record "PAG OMx Row";
    begin
        if not TSet_XFPlus(P) then E('set') else S('set', 'ok'); if not TClose_XFPlus(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [PageHandler] procedure H_XFPlus(var P: TestPage "PAG OMx XFPlus") begin R_XFPlus(P); W_XFPlus(P); end;
    [ModalPageHandler] procedure HM_XFPlus(var P: TestPage "PAG OMx XFPlus") begin R_XFPlus(P); if not TSet_XFPlus(P) then E('set') else S('set', 'ok'); end;
}

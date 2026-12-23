table 70500 "CR Row" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }

codeunit 70500 "CR State"
{
    SingleInstance = true;

    var
        M: Code[1];
        Inits: Integer;
        SeenExt: Integer;

    procedure Reset() begin M := 'K'; Inits := 0; SeenExt := -1; end;
    procedure SetMode(C: Code[1]) begin M := C; end;
    procedure Mode(): Code[1] begin exit(M); end;
    procedure Hit(C: Code[1]) begin if C = 'I' then Inits += 1; if M = C then Error('E-%1', C); end;
    procedure InitCount(): Integer begin exit(Inits); end;
    procedure SawExt(V: Integer) begin SeenExt := V; end;
    procedure ExtSeen(): Integer begin exit(SeenExt); end;
}

codeunit 70501 "CR Assert"
{
    procedure AreEqual(E: Variant; A: Variant; M: Text)
    begin
        if Format(E) <> Format(A) then
            Error('%1: %2 <> %3', M, E, A);
    end;
}

page 70500 "CR Card"
{
    PageType = Card;
    SourceTable = "CR Row";
    Caption = 'CR Card';
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    var
        S: Codeunit "CR State";
        G: Integer;

    trigger OnInit() begin S.Hit('I'); end;
    trigger OnOpenPage() begin S.Hit('O'); end;
    trigger OnFindRecord(Which: Text): Boolean begin S.Hit('F'); exit(Rec.Find(Which)); end;
    trigger OnAfterGetRecord() begin S.Hit('G'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin S.Hit('Q'); exit(true); end;
    trigger OnClosePage() begin S.Hit('C'); end;
    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
}

pageextension 70500 "CR Card Ext" extends "CR Card"
{
    var
        SE: Codeunit "CR State";
        EG: Integer;

    trigger OnOpenPage() begin SE.SawExt(EG); end;
    procedure SetEG(V: Integer) begin EG := V; end;
}

page 70501 "CR Plain"
{
    PageType = Card;
    SourceTable = "CR Row";
    Caption = 'CR Plain';
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }
}

page 70502 "CR Dialog"
{
    PageType = StandardDialog;
    SourceTable = "CR Row";
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    var
        G: Integer;

    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
}

page 70503 "CR Navigate"
{
    PageType = NavigatePage;
    SourceTable = "CR Row";
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    var
        G: Integer;

    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
}

page 70504 "CR Confirm"
{
    PageType = ConfirmationDialog;
    SourceTable = "CR Row";
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    var
        G: Integer;

    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
}

codeunit 70502 "CR Tests"
{
    Subtype = Test;

    var
        S: Codeunit "CR State";
        Assert: Codeunit "CR Assert";

    local procedure Seed()
    var
        R: Record "CR Row";
    begin
        S.Reset();
        if R.IsEmpty() then begin
            R."No." := 1;
            R.Insert();
        end;
        Commit();
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Editable_Only()
    var
        P: Page "CR Plain";
    begin
        Seed();
        P.Editable(false);
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual(true, P.Editable(), 'Editable');
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Editable_Same()
    var
        P: Page "CR Plain";
    begin
        Seed();
        P.Editable(true);
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual(true, P.Editable(), 'Editable');
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Caption_Only()
    var
        P: Page "CR Plain";
    begin
        Seed();
        P.Caption('Mine');
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual('CR Plain', P.Caption(), 'Caption');
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Caption_Same()
    var
        P: Page "CR Plain";
    begin
        Seed();
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual('CR Plain', P.Caption(), 'Caption');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure ExtGlobal_SecondRun()
    var
        P: Page "CR Card";
    begin
        Seed();
        P.SetEG(6);
        S.Reset();
        S.SetMode('H');
        asserterror P.RunModal();
        S.SetMode('K');
        P.RunModal();
        Assert.AreEqual(0, S.ExtSeen(), 'extension global in the second run');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure OnInit_SecondRun()
    var
        P: Page "CR Card";
    begin
        Seed();
        S.SetMode('H');
        asserterror P.RunModal();
        S.SetMode('K');
        P.RunModal();
        Assert.AreEqual(2, S.InitCount(), 'OnInit runs');
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Run_Then_GetRecord()
    var
        P: Page "CR Plain";
        R: Record "CR Row";
    begin
        Seed();
        S.SetMode('H');
        asserterror P.RunModal();
        S.SetMode('K');
        P.RunModal();
        P.GetRecord(R);
        Assert.AreEqual(1, R."No.", 'GetRecord after the second run');
    end;

    [Test]
    [HandlerFunctions('PlainH')]
    procedure Two_Failed_Runs_Then_LookupMode()
    var
        P: Page "CR Plain";
    begin
        Seed();
        P.LookupMode(true);
        S.SetMode('H');
        asserterror P.RunModal();
        asserterror P.RunModal();
        Assert.AreEqual(false, P.LookupMode(), 'LookupMode');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure OnInit_Does_Not_Run_Again()
    var
        P: Page "CR Card";
    begin
        Seed();
        P.SetG(5);
        S.SetMode('I');
        P.RunModal();
        Assert.AreEqual(5, P.GetG(), 'global');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure Source_OnOpenPage()
    begin
        SourceClears('O');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure Source_OnFindRecord()
    begin
        SourceClears('F');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure Source_OnAfterGetRecord()
    begin
        SourceClears('G');
    end;

    [Test]
    [HandlerFunctions('CardH')]
    procedure Source_OnQueryClosePage()
    begin
        SourceClears('Q');
    end;

    [Test]
    procedure Source_NoHandler()
    var
        P: Page "CR Plain";
    begin
        Seed();
        P.LookupMode(true);
        asserterror P.RunModal();
        Assert.AreEqual(false, P.LookupMode(), 'LookupMode');
    end;

    local procedure SourceClears(Src: Code[1])
    var
        P: Page "CR Card";
        P2: Page "CR Card";
    begin
        Seed();
        P.SetG(5);
        S.SetMode(Src);
        asserterror P.RunModal();
        S.SetMode('K');
        Assert.AreEqual(0, P.GetG(), 'global');
        P2.RunModal();
    end;

    [Test]
    [HandlerFunctions('DialogH')]
    procedure Type_StandardDialog()
    var
        P: Page "CR Dialog";
    begin
        Seed();
        P.SetG(5);
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual(0, P.GetG(), 'global');
    end;

    [Test]
    [HandlerFunctions('NavigateH')]
    procedure Type_NavigatePage()
    var
        P: Page "CR Navigate";
    begin
        Seed();
        P.SetG(5);
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual(0, P.GetG(), 'global');
    end;

    [Test]
    [HandlerFunctions('ConfirmH')]
    procedure Type_ConfirmationDialog()
    var
        P: Page "CR Confirm";
    begin
        Seed();
        P.SetG(5);
        S.SetMode('H');
        asserterror P.RunModal();
        Assert.AreEqual(0, P.GetG(), 'global');
    end;

    [ModalPageHandler]
    procedure ConfirmH(var TP: TestPage "CR Confirm")
    begin
        if S.Mode() = 'H' then
            Error('E-H');
        TP.Yes().Invoke();
    end;

    // Refused on main already: the refusal marks later tests, so this one runs last.
    [Test]
    [HandlerFunctions('CardH')]
    procedure Source_OnClosePage()
    begin
        SourceClears('C');
    end;

    [ModalPageHandler]
    procedure PlainH(var TP: TestPage "CR Plain")
    begin
        if S.Mode() = 'H' then
            Error('E-H');
        TP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardH(var TP: TestPage "CR Card")
    begin
        if S.Mode() = 'H' then
            Error('E-H');
        TP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure DialogH(var TP: TestPage "CR Dialog")
    begin
        if S.Mode() = 'H' then
            Error('E-H');
        TP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NavigateH(var TP: TestPage "CR Navigate")
    begin
        if S.Mode() = 'H' then
            Error('E-H');
        TP.OK().Invoke();
    end;
}

// The page of the mark's narrowing: a handler's TestPage.Close() blanks Rec, and a procedure that reads only Rec passes clean.
page 70505 "CR Reader"
{
    PageType = Card;
    SourceTable = "CR Row";
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    var
        G: Integer;

    procedure RecNo(): Integer begin exit(Rec."No."); end;
    procedure RecAndG(): Integer begin exit(Rec."No." + G); end;
    procedure RecCount(): Integer begin exit(Rec.Count()); end;
    procedure RecKey(): Text begin exit(Rec.CurrentKey()); end;
    procedure RecAsc(): Boolean begin exit(Rec.Ascending()); end;
    procedure RecMark(): Boolean begin exit(Rec.Mark()); end;
    procedure RecWritten(): Integer begin Rec."No." := 3; exit(Rec."No."); end;
    procedure RecFilters(): Text begin exit('[' + Format(Rec."No.") + '] [' + Rec.GetFilters() + ']'); end;
    procedure RecPassed(): Integer var R: Record "CR Row"; begin R := Rec; exit(R."No."); end;
}

page 70506 "CR Init"
{
    PageType = Card;
    SourceTable = "CR Row";
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    trigger OnInit() begin CurrPage.LookupMode(true); end;
}

table 70501 "CR Temp Row"
{
    fields { field(1; "No."; Integer) { } field(2; V; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } key(K2; V) { } }
}

page 70507 "CR Temp"
{
    PageType = Card;
    SourceTable = "CR Temp Row";
    SourceTableTemporary = true;
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    procedure Load()
    begin
        Rec."No." := 1; Rec.V := 20; Rec.Insert();
        Rec."No." := 2; Rec.V := 10; Rec.Insert();
        Rec.SetCurrentKey(V);
        Rec.Ascending(false);
        Rec.Get(1);
        Rec.Mark(true);
    end;

    procedure Cnt(): Integer begin exit(Rec.Count()); end;
    procedure First(): Integer begin if Rec.FindFirst() then exit(Rec."No."); exit(-1); end;
    procedure CurKey(): Text begin exit(Rec.CurrentKey()); end;
    procedure Asc(): Boolean begin exit(Rec.Ascending()); end;
    procedure Marked(): Integer begin Rec.MarkedOnly(true); exit(Rec.Count()); end;
    procedure No(): Integer begin exit(Rec."No."); end;
}

page 70508 "CR Viewed"
{
    PageType = Card;
    SourceTable = "CR Row";
    SourceTableView = where("No." = filter(0 ..));
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }

    procedure RecFilters(): Text begin exit('[' + Format(Rec."No.") + '] [' + Rec.GetFilters() + ']'); end;
}

codeunit 70503 "CR Close Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "CR Assert";
        Fails: Boolean;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Only()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(0, P.RecNo(), 'Rec');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_And_Global()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(0, P.RecAndG(), 'Rec and global');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Then_SetRecord()
    var
        P: Page "CR Reader";
        R: Record "CR Row";
    begin
        asserterror P.RunModal();
        R."No." := 1;
        P.SetRecord(R);
        Assert.AreEqual(1, P.RecNo(), 'Rec after SetRecord');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Then_LookupMode()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(false, P.LookupMode(), 'LookupMode');
    end;

    [Test]
    [HandlerFunctions('InitH')]
    procedure Setting_Wins_Over_OnInit()
    var
        P: Page "CR Init";
    begin
        Fails := true;
        asserterror P.RunModal();
        P.LookupMode(false);
        Fails := false;
        P.RunModal();
        Assert.AreEqual(false, P.LookupMode(), 'LookupMode after the run');
    end;

    [Test]
    [HandlerFunctions('InitH')]
    procedure SelectionFilter_With_OnInit()
    var
        P: Page "CR Init";
        R: Record "CR Row";
    begin
        Fails := true;
        asserterror P.RunModal();
        P.SetSelectionFilter(R);
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_Count()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual(0, P.Cnt(), 'Temp_Count');
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_FindFirst()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual(-1, P.First(), 'Temp_FindFirst');
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_CurrentKey()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual('No.', P.CurKey(), 'Temp_CurrentKey');
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_Ascending()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual(true, P.Asc(), 'Temp_Ascending');
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_Mark()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual(0, P.Marked(), 'Temp_Mark');
    end;

    [Test]
    [HandlerFunctions('TempH')]
    procedure Temp_Field_Only()
    var
        P: Page "CR Temp";
    begin
        P.Load();
        asserterror P.RunModal();
        Assert.AreEqual(0, P.No(), 'Temp_Field_Only');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Count()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(0, P.RecCount(), 'Closed_Rec_Count');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_CurrentKey()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual('No.', P.RecKey(), 'Closed_Rec_CurrentKey');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Ascending()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(true, P.RecAsc(), 'Closed_Rec_Ascending');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Mark()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(false, P.RecMark(), 'Closed_Rec_Mark');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Written()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(3, P.RecWritten(), 'Closed_Rec_Written');
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Passed()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual(0, P.RecPassed(), 'Closed_Rec_Passed');
    end;

    [ModalPageHandler]
    procedure TempH(var TP: TestPage "CR Temp")
    begin
        TP.Close();
    end;

    [Test]
    [HandlerFunctions('CloseH')]
    procedure Closed_Rec_Filters()
    var
        P: Page "CR Reader";
    begin
        asserterror P.RunModal();
        Assert.AreEqual('[0] []', P.RecFilters(), 'Closed_Rec_Filters');
    end;

    [Test]
    [HandlerFunctions('ViewedH')]
    procedure Viewed_Rec_Filters()
    var
        P: Page "CR Viewed";
    begin
        asserterror P.RunModal();
        Assert.AreEqual('[0] []', P.RecFilters(), 'Viewed_Rec_Filters');
    end;

    [ModalPageHandler]
    procedure ViewedH(var TP: TestPage "CR Viewed")
    begin
        TP.Close();
    end;

    [ModalPageHandler]
    procedure CloseH(var TP: TestPage "CR Reader")
    begin
        TP.Close();
    end;

    [ModalPageHandler]
    procedure InitH(var TP: TestPage "CR Init")
    begin
        if Fails then
            Error('E-H');
    end;
}

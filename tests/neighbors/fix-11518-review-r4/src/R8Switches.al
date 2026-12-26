page 62903 "R8 Card_InsertOff"
{
    PageType = Card;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}
page 62904 "R8 Card_DeleteOff"
{
    PageType = Card;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}
page 62905 "R8 Card_CurrPageNotEditable"
{
    PageType = Card;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}
page 62906 "R8 Card_VarNotEditable"
{
    PageType = Card;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}
page 62907 "R8 Doc_EditableOff"
{
    PageType = Document;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}
page 62908 "R8 Doc_ModifyOff"
{
    PageType = Document;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
}
codeunit 62903 "R8 Switch Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Card_InsertOff')]
    procedure Card_InsertOff()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card_InsertOff";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Card_DeleteOff')]
    procedure Card_DeleteOff()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card_DeleteOff";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Card_CurrPageNotEditable')]
    procedure Card_CurrPageNotEditable()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card_CurrPageNotEditable";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Card_VarNotEditable')]
    procedure Card_VarNotEditable()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card_VarNotEditable";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        Pg.Editable(false);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Doc_EditableOff')]
    procedure Doc_EditableOff()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Doc_EditableOff";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Doc_ModifyOff')]
    procedure Doc_ModifyOff()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Doc_ModifyOff";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Card_InsertOff(var P: TestPage "R8 Card_InsertOff")
    begin
        if TryInvoke_Card_InsertOff(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Card_InsertOff(var P: TestPage "R8 Card_InsertOff")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Card_DeleteOff(var P: TestPage "R8 Card_DeleteOff")
    begin
        if TryInvoke_Card_DeleteOff(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Card_DeleteOff(var P: TestPage "R8 Card_DeleteOff")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Card_CurrPageNotEditable(var P: TestPage "R8 Card_CurrPageNotEditable")
    begin
        if TryInvoke_Card_CurrPageNotEditable(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Card_CurrPageNotEditable(var P: TestPage "R8 Card_CurrPageNotEditable")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Card_VarNotEditable(var P: TestPage "R8 Card_VarNotEditable")
    begin
        if TryInvoke_Card_VarNotEditable(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Card_VarNotEditable(var P: TestPage "R8 Card_VarNotEditable")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Doc_EditableOff(var P: TestPage "R8 Doc_EditableOff")
    begin
        if TryInvoke_Doc_EditableOff(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Doc_EditableOff(var P: TestPage "R8 Doc_EditableOff")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Doc_ModifyOff(var P: TestPage "R8 Doc_ModifyOff")
    begin
        if TryInvoke_Doc_ModifyOff(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryInvoke_Doc_ModifyOff(var P: TestPage "R8 Doc_ModifyOff")
    begin
        P.OK().Invoke();
    end;
}

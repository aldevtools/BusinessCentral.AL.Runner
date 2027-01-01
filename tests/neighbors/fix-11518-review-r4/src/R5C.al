table 62001 "R5 C Md Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R5 C Md";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62001 "R5 C Md"
{
    PageType = Card;
    SourceTable = "R5 C Md Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
}

codeunit 62001 "R5 C Tests"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_MdGMod')]
    procedure MdGMod_S_1()
    var
        Row: Record "R5 C Md Row";
        Pg: Page "R5 C Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        Row.SetRange(Name, '');
        A := Page.RunModal(Page::"R5 C Md", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGMod')]
    procedure MdGMod_VL_1()
    var
        Row: Record "R5 C Md Row";
        Pg: Page "R5 C Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.SetRange(Name, '');
        Pg.SetTableView(Row);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGFil')]
    procedure MdGFil_S_1()
    var
        Row: Record "R5 C Md Row";
        Pg: Page "R5 C Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        Row.SetRange(Name, '');
        A := Page.RunModal(Page::"R5 C Md", Row);
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_MdGFil')]
    procedure MdGFil_VL_1()
    var
        Row: Record "R5 C Md Row";
        Pg: Page "R5 C Md";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.SetRange(Name, '');
        Pg.SetTableView(Row);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_MdGFil(var P: TestPage "R5 C Md")
    var
        Other: Record "R5 C Md Row";
        B: Boolean;
    begin
        P.Filter.SetFilter(Name, 'z');
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_MdGMod(var P: TestPage "R5 C Md")
    var
        Other: Record "R5 C Md Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Name := 'z';
        Other.Modify();
        if TryEnabled_Md(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Md(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Md(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Md(var P: TestPage "R5 C Md"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Md(var P: TestPage "R5 C Md"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Md(var P: TestPage "R5 C Md")
    begin
        P.OK().Invoke();
    end;

}

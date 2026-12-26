table 61016 "R4 N Find Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R4 N Find";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61016 "R4 N Find"
{
    SourceTable = "R4 N Find Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(false);
    end;
}

table 61017 "R4 N Plain Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R4 N Plain";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61017 "R4 N Plain"
{
    SourceTable = "R4 N Plain Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

table 61018 "R4 N Sup Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R4 N Sup";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61018 "R4 N Sup"
{
    SourceTable = "R4 N Sup Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Rec.Find(Which) then
            exit(true);
        if not Rec.IsEmpty() then
            exit(false);
        Rec.Init();
        Rec."Code" := 'SUP';
        exit(true);
    end;
}

table 61019 "R4 N G Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R4 N G";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61019 "R4 N G"
{
    SourceTable = "R4 N G Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

codeunit 61005 "R4 N Tests"
{
    Subtype = Test;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_VL_2()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_VL_0()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_VE_2()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.Editable(false);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_VE_0()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.Editable(false);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_S_0()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R4 N Find", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z0_2()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Clear(Row);
        Row.Code := 'NOPE';
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Find')]
    procedure Find_Z0_0()
    var
        Row: Record "R4 N Find Row";
        Pg: Page "R4 N Find";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_VL_2()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_VL_0()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_VE_2()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.Editable(false);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_VE_0()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.Editable(false);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=!TestActionNotFound;V=!TestActionNotFound;I=!TestActionNotFound;A=LookupCancel' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_S_2()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 N Plain", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_S_0()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R4 N Plain", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_Z1_2()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_Z0_2()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Clear(Row);
        Row.Code := 'NOPE';
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Plain')]
    procedure Plain_Z0_0()
    var
        Row: Record "R4 N Plain Row";
        Pg: Page "R4 N Plain";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Sup')]
    procedure Sup_VL_0()
    var
        Row: Record "R4 N Sup Row";
        Pg: Page "R4 N Sup";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Sup')]
    procedure Sup_S_0()
    var
        Row: Record "R4 N Sup Row";
        Pg: Page "R4 N Sup";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R4 N Sup", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Sup')]
    procedure Sup_VE_0()
    var
        Row: Record "R4 N Sup Row";
        Pg: Page "R4 N Sup";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Pg.Editable(false);
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Sup')]
    procedure Sup_Z0_0()
    var
        Row: Record "R4 N Sup Row";
        Pg: Page "R4 N Sup";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GDel')]
    procedure GDel_VL_1()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GNewFlt')]
    procedure GNewFlt_VL_2()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GNewMove')]
    procedure GNewMove_VL_2()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GDel')]
    procedure GDel_S_1()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 N G", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GNewFlt')]
    procedure GNewFlt_S_2()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 N G", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_GNewMove')]
    procedure GNewMove_S_2()
    var
        Row: Record "R4 N G Row";
        Pg: Page "R4 N G";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R4 N G", Row);
        if Out + 'A=' + Format(A) <> 'E=Yes;V=Yes;I=ok;A=LookupOK' then
            Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Find(var P: TestPage "R4 N Find")
    var
        Other: Record "R4 N Find Row";
        B: Boolean;
    begin
        if TryEnabled_Find(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Find(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Find(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Find(var P: TestPage "R4 N Find"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Find(var P: TestPage "R4 N Find"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Find(var P: TestPage "R4 N Find")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Plain(var P: TestPage "R4 N Plain")
    var
        Other: Record "R4 N Plain Row";
        B: Boolean;
    begin
        if TryEnabled_Plain(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Plain(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Plain(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Plain(var P: TestPage "R4 N Plain"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Plain(var P: TestPage "R4 N Plain"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Plain(var P: TestPage "R4 N Plain")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sup(var P: TestPage "R4 N Sup")
    var
        Other: Record "R4 N Sup Row";
        B: Boolean;
    begin
        if TryEnabled_Sup(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_Sup(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_Sup(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_Sup(var P: TestPage "R4 N Sup"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_Sup(var P: TestPage "R4 N Sup"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_Sup(var P: TestPage "R4 N Sup")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_GDel(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        Other.Get('A');
        Other.Delete();
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewFlt(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        P.New();
        P.Filter.SetFilter("Code", 'NOPE');
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [ModalPageHandler]
    procedure H_GNewMove(var P: TestPage "R4 N G")
    var
        Other: Record "R4 N G Row";
        B: Boolean;
    begin
        P.New();
        if P.First() then;
        if TryEnabled_G(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible_G(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke_G(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled_G(var P: TestPage "R4 N G"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible_G(var P: TestPage "R4 N G"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke_G(var P: TestPage "R4 N G")
    begin
        P.OK().Invoke();
    end;

}

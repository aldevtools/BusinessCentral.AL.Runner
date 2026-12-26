table 62901 "R8 Card Rep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R8 Card Rep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62901 "R8 Card Rep"
{
    PageType = Card;
    SourceTable = "R8 Card Rep Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

codeunit 62901 "R8 Card Rep Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_2()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R8 Card Rep", Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_0()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R8 Card Rep", Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_2()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_0()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card Rep";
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
    [HandlerFunctions('H_Rep')]
    procedure Rep_Z0_0()
    var
        Row: Record "R8 Card Rep Row";
        Pg: Page "R8 Card Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R8 Card Rep")
    var
        B: Boolean;
    begin
        if TryEnabled(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled(var P: TestPage "R8 Card Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible(var P: TestPage "R8 Card Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke(var P: TestPage "R8 Card Rep")
    begin
        P.OK().Invoke();
    end;
}

table 62902 "R8 Doc Rep Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "R8 Doc Rep";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 62902 "R8 Doc Rep"
{
    PageType = Document;
    SourceTable = "R8 Doc Rep Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

codeunit 62902 "R8 Doc Rep Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Out: Text;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_2()
    var
        Row: Record "R8 Doc Rep Row";
        Pg: Page "R8 Doc Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Row.Get('A');
        A := Page.RunModal(Page::"R8 Doc Rep", Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_S_0()
    var
        Row: Record "R8 Doc Rep Row";
        Pg: Page "R8 Doc Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(Page::"R8 Doc Rep", Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_2()
    var
        Row: Record "R8 Doc Rep Row";
        Pg: Page "R8 Doc Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Row.Code := 'A'; Row.Insert();
        Row.Code := 'B'; Row.Insert();
        Commit();
        Out := '';
        Pg.LookupMode(true);
        A := Pg.RunModal();
        Error('OBS %1A=%2', Out, A);
    end;

    [Test]
    [HandlerFunctions('H_Rep')]
    procedure Rep_VL_0()
    var
        Row: Record "R8 Doc Rep Row";
        Pg: Page "R8 Doc Rep";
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
    [HandlerFunctions('H_Rep')]
    procedure Rep_Z0_0()
    var
        Row: Record "R8 Doc Rep Row";
        Pg: Page "R8 Doc Rep";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Out := '';
        Clear(Row);
        A := Page.RunModal(0, Row);
        Error('OBS %1A=%2', Out, A);
    end;

    [ModalPageHandler]
    procedure H_Rep(var P: TestPage "R8 Doc Rep")
    var
        B: Boolean;
    begin
        if TryEnabled(P, B) then Out += 'E=' + Format(B) + ';' else Out += 'E=!' + GetLastErrorCode() + ';';
        if TryVisible(P, B) then Out += 'V=' + Format(B) + ';' else Out += 'V=!' + GetLastErrorCode() + ';';
        if TryInvoke(P) then Out += 'I=ok;' else Out += 'I=!' + GetLastErrorCode() + ';';
    end;

    [TryFunction]
    local procedure TryEnabled(var P: TestPage "R8 Doc Rep"; var B: Boolean)
    begin
        B := P.OK().Enabled();
    end;

    [TryFunction]
    local procedure TryVisible(var P: TestPage "R8 Doc Rep"; var B: Boolean)
    begin
        B := P.OK().Visible();
    end;

    [TryFunction]
    local procedure TryInvoke(var P: TestPage "R8 Doc Rep")
    begin
        P.OK().Invoke();
    end;
}


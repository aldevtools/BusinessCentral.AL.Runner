codeunit 98229 "LT WR Install"
{
    Subtype = Install;

    // Install code writes a line of the page's table, and a write before it moves the install session's clock past the
    // test session's: the install session's rows reach each test session through the install baseline (al-vm
    // `Session::capture_baseline`, `restore_baseline`).
    trigger OnInstallAppPerCompany()
    var
        Line: Record "LT WR Line";
        Detail: Record "LT WR Detail";
        i: Integer;
    begin
        for i := 1 to 10 do begin
            Detail.Init();
            Detail."Entry No." := 0;
            Detail.Text := StrSubstNo('I%1', i);
            Detail.Insert();
        end;
        Detail.DeleteAll();
        Line.Init();
        Line."Group Code" := 'G1';
        Line."Entry No." := 0;
        Line.Name := 'B';
        Line.Insert();
    end;
}

codeunit 98230 "LT WR A Earlier"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    // Fills the SingleInstance codeunit's temporary rows; the codeunit moves to the next test codeunit's session.
    [Test]
    procedure Carried_Fill()
    var
        Keeper: Codeunit "LT WR Keeper";
    begin
        Keeper.Fill();
        Commit();
    end;
}

codeunit 98231 "LT WR B Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    // Shape 2: the action writes nothing; the client holds the rows the earlier codeunit wrote (main's reads: 6).
    [Test]
    procedure Carried_SingleInstanceTempRefill()
    var
        Keeper: Codeunit "LT WR Keeper";
        TP: TestPage "LT WR Temp Rows";
        Before: Integer;
    begin
        Check('rows the earlier codeunit left', Format(Keeper.RowCount()), '3');
        TP.OpenView();
        TP.First();
        TP.Next();
        Before := Keeper.ReadCount();
        TP.Nothing.Invoke();
        Check('reads after the action', Format(Keeper.ReadCount() - Before), '6');
        Check('row after the action', TP.Name.Value, 'R2');
        Check('next row after the action', NextName(TP), 'R3');
        TP.Close();
    end;

    local procedure NextName(var TP: TestPage "LT WR Temp Rows"): Text
    begin
        if not TP.Next() then
            exit('<none>');
        exit(TP.Name.Value);
    end;

    local procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: got %2, expected %3', What, Actual, Expected);
    end;
}

codeunit 98232 "LT WR C Install Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        ShownAfterName: Text;
        ShownAfterValue: Text;

    // Shape 1: the lines of the page's table install code wrote stand before the new line.
    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure Carried_RowsOfPageTableFromInstallCode()
    var
        Opener: Codeunit "LT WR Opener";
    begin
        Opener.Open('G1');
        Check('shown after the Name SetValue', ShownAfterName, 'A/');
        Check('shown after the Value SetValue', ShownAfterValue, 'A/V');
        Check('rows', Rows(), 'B/;A/V;');
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT WR Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        ShownAfterName := Lines.Name.Value() + '/' + Lines.Value.Value();
        Lines.Value.SetValue('V');
        ShownAfterValue := Lines.Name.Value() + '/' + Lines.Value.Value();
        Lines.OK().Invoke();
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT WR Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Value + ';';
            until Line.Next() = 0;
    end;

    local procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: got %2, expected %3', What, Actual, Expected);
    end;
}

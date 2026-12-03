codeunit 98206 "LT WC Tests"
{
    Subtype = Test;

    [Test]
    procedure Validate_RefillTempSameValues()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.Next();
        TP.GroupFilter.SetValue('x');
        Check('validate refill', TP.Name.Value, 'R2');
        Check('validate refill next', NextName(TP), 'R3');
    end;

    [Test]
    procedure Action_RefillTempSameValues()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.Last();
        TP.Recalculate.Invoke();
        Check('action refill', TP.Name.Value, 'R2');
        Check('action refill previous', PreviousName(TP), 'R1');
    end;

    [Test]
    procedure Action_ModifyThatChangesNothing()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.First();
        TP.TouchCurrent.Invoke();
        Check('touch', TP.Name.Value, 'R1');
        Check('touch next', NextName(TP), 'R2');
    end;

    [Test]
    procedure Action_RenameHeldRow()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.First();
        TP.RenameCurrent.Invoke();
        Check('rename', TP.Name.Value, 'R1');
        Check('rename first', FirstName(TP), 'R2');
    end;

    [Test]
    procedure Action_DeleteOtherRow()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.First();
        TP.DeleteLast.Invoke();
        Check('delete', TP.Name.Value, 'R1');
        Check('delete last', LastName(TP), 'R2');
    end;

    [Test]
    procedure Action_WriteOtherTableOnly()
    var
        TP: TestPage "LT WC Temp Rows";
    begin
        TP.OpenEdit();
        TP.First();
        TP.WriteOther.Invoke();
        Check('other table', TP.Name.Value, 'R1');
        Check('other table next', NextName(TP), 'R2');
    end;

    [Test]
    procedure Validate_RefillTempSqlTimestampSource()
    var
        TP: TestPage "LT WC Stamped Rows";
    begin
        TP.OpenEdit();
        TP.Next();
        TP.GroupFilter.SetValue('x');
        Check('stamped refill', TP.Name.Value, 'S2');
        TP.Next();
        Check('stamped refill next', TP.Name.Value, 'S3');
    end;

    [Test]
    procedure DbSource_ModifyThroughOtherRecord()
    var
        TP: TestPage "LT WC Db Rows";
    begin
        FillDb();
        TP.OpenView();
        TP.First();
        TP.TouchThroughOther.Invoke();
        Check('db touch', TP.Name.Value, 'R1');
        Check('db touch next', NextName(TP), 'R2');
    end;

    [Test]
    procedure DbSource_RenameOtherRowThroughOtherRecord()
    var
        TP: TestPage "LT WC Db Rows";
    begin
        FillDb();
        TP.OpenView();
        TP.First();
        TP.RenameThroughOther.Invoke();
        Check('db rename', TP.Name.Value, 'R1');
        Check('db rename last', LastName(TP), 'R3');
    end;

    local procedure FillDb()
    var
        Row: Record "LT WC Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row."Entry No." := i;
            Row.Name := StrSubstNo('R%1', i);
            Row.Insert();
        end;
    end;

    local procedure NextName(var TP: TestPage "LT WC Temp Rows"): Text
    begin
        if not TP.Next() then
            exit('<none>');
        exit(TP.Name.Value);
    end;

    local procedure PreviousName(var TP: TestPage "LT WC Temp Rows"): Text
    begin
        if not TP.Previous() then
            exit('<none>');
        exit(TP.Name.Value);
    end;

    local procedure FirstName(var TP: TestPage "LT WC Temp Rows"): Text
    begin
        TP.First();
        exit(TP.Name.Value);
    end;

    local procedure LastName(var TP: TestPage "LT WC Temp Rows"): Text
    begin
        TP.Last();
        exit(TP.Name.Value);
    end;

    local procedure NextName(var TP: TestPage "LT WC Db Rows"): Text
    begin
        if not TP.Next() then
            exit('<none>');
        exit(TP.Name.Value);
    end;

    local procedure LastName(var TP: TestPage "LT WC Db Rows"): Text
    begin
        TP.Last();
        exit(TP.Name.Value);
    end;

    local procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: got %2, expected %3', What, Actual, Expected);
    end;
}

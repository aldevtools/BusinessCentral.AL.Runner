table 50493 "MAP Statement Plain"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Txt; Text[10]) { }
        field(3; "Int"; Integer) { }
        field(4; DT; DateTime) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(U; Txt) { Unique = true; }
    }
}

table 50494 "MAP Statement Trigger"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Txt; Text[10]) { }
        field(3; "Int"; Integer) { }
        field(4; DT; DateTime) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(U; Txt) { Unique = true; }
    }

    trigger OnModify()
    begin
    end;
}

codeunit 50495 "MAP Statement Tests"
{
    Subtype = Test;

    [Test]
    procedure CallerHoldsTheLastRow()
    var
        Row: Record "MAP Statement Plain";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        asserterror Row.ModifyAll(Txt, 'dup', "Int", 7);
        if GetLastErrorText() <> 'There is already a record in table MAP Statement Plain that has the same values in a unique index for the following fields: Txt=''x2''' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure CallerIsFresh()
    var
        Row: Record "MAP Statement Plain";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        Clear(Row);
        asserterror Row.ModifyAll(Txt, 'dup', "Int", 7, true);
        if GetLastErrorText() <> 'There is already a record in table MAP Statement Plain that has the same values in a unique index for the following fields: Txt=''''' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure TriggerNotRun()
    var
        Row: Record "MAP Statement Trigger";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        Row.Txt := 'held';
        asserterror Row.ModifyAll(Txt, 'dup', "Int", 7, false);
        if GetLastErrorText() <> 'There is already a record in table MAP Statement Trigger that has the same values in a unique index for the following fields: Txt=''held''' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure RowByRow()
    var
        Row: Record "MAP Statement Trigger";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        asserterror Row.ModifyAll(Txt, 'dup', "Int", 7, true);
        if GetLastErrorText() <> 'There is already a record in table MAP Statement Trigger that has the same values in a unique index for the following fields: Txt=''dup''' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure MidnightOverRows()
    var
        Row: Record "MAP Statement Plain";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        asserterror Row.ModifyAll("Int", 7, DT, CreateDateTime(DMY2Date(1, 1, 1752), 0T));
        if GetLastErrorText() <> 'Cannot write the value 01/01/1752 12:00 AM to the field DT in the table MAP Statement Plain because the value is either too long or the content is invalid.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure NoRowTriggerNotRun()
    var
        Row: Record "MAP Statement Trigger";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        Row.SetRange("No.", 100);
        asserterror Row.ModifyAll("Int", 7, DT, CreateDateTime(DMY2Date(1, 1, 1752), 0T));
        if GetLastErrorText() <> 'Cannot write the value 01/01/1752 12:00 AM to the field DT in the table MAP Statement Trigger because the value is either too long or the content is invalid.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure NoRowTriggerRun()
    var
        Row: Record "MAP Statement Trigger";
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Row."No." := I;
            Row.Txt := 'x' + Format(I);
            Row."Int" := I;
            Row.Insert();
        end;
        Row.SetRange("No.", 100);
        Row.ModifyAll("Int", 7, DT, CreateDateTime(DMY2Date(1, 1, 1752), 0T), true);
    end;
}

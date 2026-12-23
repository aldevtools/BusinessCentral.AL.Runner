// FieldRef.Value := X with X an Integer on a Date field of the primary key, in two record states that change nothing (al-runner issue 9264;
// corpus PR 2569, FvcIntegerIntoPkDateStates.al): a primary key changed after the read, and a table with an InitValue on another field. Main
// refuses them from BC 28. The last test has the InitValue on the Date field itself, which no cell measures: refused here too.
table 50330 "FPS Stored Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
    }
    keys { key(PK; D2) { Clustered = true; } }
}

table 50331 "FPS InitValue Row"
{
    fields
    {
        field(1; Id; Integer) { InitValue = 9; }
        field(2; D2; Date) { }
    }
    keys { key(PK; D2) { Clustered = true; } }
}

table 50332 "FPS InitDate Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { InitValue = 20260105D; }
    }
    keys { key(PK; D2) { Clustered = true; } }
}

codeunit 50333 "FPS Record States"
{
    Subtype = Test;

    [Test]
    procedure Steps_DateWrittenAfterGetTable()
    var
        Row: Record "FPS Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        RR.Field(2).Value := 20260301D;
        FR := RR.Field(2);
        Write(FR, 1, '2026-03-01');
    end;

    [Test]
    procedure Steps_InitValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FPS InitValue Row");
        RR.Init();
        FR := RR.Field(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_InitValueAndIdWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FPS InitValue Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Steps_DateChangedAfterFindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FPS Stored Row");
        RR.FindFirst();
        RR.Field(2).Value := 20260301D;
        FR := RR.Field(2);
        Write(FR, 31, '2026-03-01');
    end;

    [Test]
    procedure Steps_InitValueOnTheDate_Refused()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FPS InitDate Row");
        RR.Init();
        FR := RR.Field(2);
        Write(FR, 1, '2026-01-05');
    end;

    // The Integer X by := in a used TryFunction: it fails and the field keeps its value. From BC 28 the error is the Date format error; BC 27
    // raises the conversion error of the value's .NET type on both runners.
    local procedure Write(var FR: FieldRef; X: Integer; After: Text)
    var
        Got: Text;
    begin
        ClearLastError();
        if TryAssign(FR, X) then
            Error('no error');
        Got := GetLastErrorText();
        if Got <> StrSubstNo('The format of the Date ''%1'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''.', X) then
            if not (Got.StartsWith('Unable to convert from Microsoft.Dynamics.Nav.Runtime.Nav') and Got.EndsWith(' to System.DateTime.')) then
                Error('got [%1]', Got);
        if Format(FR.Value, 0, 9) <> After then
            Error('after: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure InsertRows()
    var
        Row: Record "FPS Stored Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D);
        InsertRow(2, 20260216D);
        InsertRow(3, 20260317D);
    end;

    local procedure InsertRow(Id: Integer; D2: Date)
    var
        Row: Record "FPS Stored Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.Insert();
    end;
}

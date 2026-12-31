report 78942 "EFN Region"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        V: Integer;
        Ok: Boolean;
    begin
        CurrReport.FormatRegion := 'de-DE';
        Ok := Evaluate(V, '18', 1);
        if Ok and (V = 18) then
            Result := 'true 18'
        else
            Result := 'false';
    end;

    var
        Result: Text;

    procedure Read(): Text
    begin
        exit(Result);
    end;
}

report 78943 "EFN Region Global"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'de-DE';
        if not Evaluate(Value, '05.04.26 12:00', 1) then
            Error('false');
        if Value <> CreateDateTime(DMY2Date(5, 4, 2026), 120000T) then
            Error('got %1', Format(Value, 0, 9));
    end;

    var
        Value: DateTime;
}

report 78944 "EFN Region Array"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Values: array[2] of DateTime;
    begin
        CurrReport.FormatRegion := 'de-DE';
        if not Evaluate(Values[1], '05.04.26 12:00', 1) then
            Error('false');
        if Values[1] <> CreateDateTime(DMY2Date(5, 4, 2026), 120000T) then
            Error('got %1', Format(Values[1], 0, 9));
    end;
}

report 78945 "EFN Region Field"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Row: Record "EFN Row";
    begin
        CurrReport.FormatRegion := 'de-DE';
        if not Evaluate(Row.At, '05.04.26 12:00', 2) then
            Error('false');
        if Row.At <> CreateDateTime(DMY2Date(5, 4, 2026), 120000T) then
            Error('got %1', Format(Row.At, 0, 9));
    end;
}

report 78946 "EFN Region Global Date"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'de-DE';
        if not Evaluate(Value, '05.04.26', 1) then
            Error('false');
        if Value <> DMY2Date(5, 4, 2026) then
            Error('got %1', Format(Value, 0, 9));
    end;

    var
        Value: Date;
}

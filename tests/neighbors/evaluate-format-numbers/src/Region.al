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

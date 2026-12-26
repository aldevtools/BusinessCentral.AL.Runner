report 79864 "NFJ Region"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        J: JsonObject;
    begin
        CurrReport.FormatRegion := 'de-DE';
        J.ReadFrom('{"a":1.5}');
        Txt := Format(J);
    end;

    procedure Shown(): Text
    begin
        exit(Txt);
    end;

    var
        Txt: Text;
}

report 79865 "NFJ Region Length"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        J: JsonObject;
    begin
        CurrReport.FormatRegion := 'de-DE';
        J.ReadFrom('{"a":1.5}');
        Txt := Format(J, 3);
    end;

    procedure Shown(): Text
    begin
        exit(Txt);
    end;

    var
        Txt: Text;
}

report 79866 "NFJ Region String"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        J: JsonObject;
    begin
        CurrReport.FormatRegion := 'de-DE';
        J.ReadFrom('{"a":1.5}');
        Txt := Format(J, 0, '<Text>');
    end;

    procedure Shown(): Text
    begin
        exit(Txt);
    end;

    var
        Txt: Text;
}

report 79867 "NFJ Region Number"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        J: JsonObject;
    begin
        CurrReport.FormatRegion := 'de-DE';
        J.ReadFrom('{"a":1.5}');
        Txt := Format(J, 0, 3);
    end;

    procedure Shown(): Text
    begin
        exit(Txt);
    end;

    var
        Txt: Text;
}

table 79863 "NFJ Blob"
{
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Content; Blob) { }
    }
}

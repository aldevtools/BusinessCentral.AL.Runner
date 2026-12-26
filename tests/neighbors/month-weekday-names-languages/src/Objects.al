// Fixtures: a Date field, and a report that formats one Date in the language it sets.
table 59400 "MWN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 59401 "MWN Report Log"
{
    SingleInstance = true;

    var
        Result: Text;
        Picture: Text;
        Language: Integer;
        Day: Date;

    procedure RunIn(NewLanguage: Integer; NewDay: Date; NewPicture: Text): Text
    var
        Rpt: Report "MWN Report";
    begin
        Language := NewLanguage;
        Day := NewDay;
        Picture := NewPicture;
        Rpt.UseRequestPage(false);
        Rpt.Run();
        exit(Result);
    end;

    procedure SetLanguage(NewLanguage: Integer)
    begin
        GlobalLanguage(NewLanguage);
    end;

    procedure GetLanguage(): Integer
    begin
        exit(Language);
    end;

    procedure Note()
    begin
        Result := Format(Day, 0, Picture);
    end;
}

report 59402 "MWN Report"
{
    UsageCategory = None;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Log: Codeunit "MWN Report Log";
    begin
        CurrReport.Language := Log.GetLanguage();
        Log.Note();
    end;
}

table 61800 "NB Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 61800 "NB Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Save(ReportId: Integer) Xml: Text
    var
        Store: Record "NB Blob";
        Out: OutStream;
        InS: InStream;
        Line: Text;
    begin
        Store.DeleteAll();
        Store.Id := 1;
        Store.Data.CreateOutStream(Out);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, Out);
        Store.Insert();
        Store.CalcFields(Data);
        Store.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Xml += Line;
        end;
    end;
}

report 61801 "NB Falling"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61802 "NB Rising"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61803 "NB Labels"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61804 "NB Two Labels"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61805 "NB Chain Labels"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61806 "NB Chain"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61807 "NB Partly"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61808 "NB Holder"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

report 61809 "NB One App Labels"
{
    UsageCategory = None;
    dataset { dataitem(Head; Integer) { DataItemTableView = where(Number = const(1)); column(HeadNo; Number) { } } }
}

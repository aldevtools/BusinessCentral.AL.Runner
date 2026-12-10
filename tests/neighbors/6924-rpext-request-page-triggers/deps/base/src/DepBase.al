// A report of another app: the extension in the neighbor app is not of the report's own app.
table 71190 "NRX Dep Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 71191 "NRX Dep Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

report 71192 "NRX Dep Base"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "NRX Dep Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
    var
        L: Codeunit "NRX Dep Log";
        Opt: Boolean;
}

// The base report is of another app than the reportextensions that change its run and extend its request page.
table 72290 "N10580 Dep Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 72291 "N10580 Dep Log"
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

report 72292 "N10580 Dep Base"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Dep Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
        trigger OnClosePage()
        begin
            L.Add('base close');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
    var
        L: Codeunit "N10580 Dep Log";
        Opt: Boolean;
}

report 72293 "N10580 Dep Base Two"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Dep Row") { } }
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
        L: Codeunit "N10580 Dep Log";
        Opt: Boolean;
}

report 72294 "N10580 Dep Base Three"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Dep Row") { } }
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
        L: Codeunit "N10580 Dep Log";
        Opt: Boolean;
}


report 72296 "N10580 Dep Base Partner"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Dep Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnOpenPage()
        begin
            L.Add('base open');
        end;
        trigger OnClosePage()
        begin
            L.Add('base close');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('base pre');
    end;
    var
        L: Codeunit "N10580 Dep Log";
        Opt: Boolean;
}

codeunit 72295 "N10580 Dep Publisher"
{
    procedure Raise(var Rep: Report "N10580 Dep Base Partner")
    begin
        OnBeforeRun(Rep);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeRun(var Rep: Report "N10580 Dep Base Partner")
    begin
    end;
}

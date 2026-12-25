// Log, tables, reports and publishers of the step plans in the files whose codeunits start with "RHX".

codeunit 95284 "RHX Rows"
{
    trigger OnRun()
    var
        Log: Codeunit "RHX Log";
        Discard: Text;
    begin
        Make();
        Discard := Log.Take();
    end;

    procedure Make()
    var
        Row: Record "RHX Row";
        Item: Record "RHX Item";
    begin
        Row.DeleteAll();
        Item.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Item.Id := 11;
        Item.Insert();
    end;
}

codeunit 95285 "RHX Writer"
{
    trigger OnRun()
    var
        Item: Record "RHX Item";
    begin
        Item.Id := 52;
        Item.Insert();
    end;
}

codeunit 95286 "RHX Write Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnWrite()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RHX Write Pub", 'OnWrite', '', false, false)]
    local procedure Written()
    var
        Item: Record "RHX Item";
    begin
        Item.Id := 53;
        Item.Insert();
    end;
}

codeunit 95287 "RHX Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;
        Calls: Integer;
        Plan: Text;
        Inner: Text;
        InitDoes: Text;

    procedure Add(Entry: Text)
    begin
        Text.Append(Entry + ';');
    end;

    procedure Take() Result: Text
    begin
        Result := Text.ToText();
        Text.Clear();
        Calls := 0;
    end;

    procedure NextCall(): Integer
    begin
        Calls += 1;
        exit(Calls);
    end;

    procedure Set(NewPlan: Text; NewInner: Text; NewInitDoes: Text)
    begin
        Plan := NewPlan;
        Inner := NewInner;
        InitDoes := NewInitDoes;
    end;

    procedure GetPlan(): Text
    begin
        exit(Plan);
    end;

    procedure GetInner(): Text
    begin
        exit(Inner);
    end;

    procedure GetInitDoes(): Text
    begin
        exit(InitDoes);
    end;
}

codeunit 95288 "RHX Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnAsk(var Rep: Report "RHX Page"; Step: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnAskValue(Rep: Report "RHX Page")
    begin
    end;
}

codeunit 95289 "RHX Sub"
{
    var
        Log: Codeunit "RHX Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RHX Pub", 'OnAsk', '', false, false)]
    local procedure Ask(var Rep: Report "RHX Page"; Step: Text)
    var
        Target: Record "RHX Target" temporary;
        Mine: Report "RHX Page";
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        case Step of
            's':
                Rep.SaveAs('', ReportFormat::Xml, OutStr);
            'o':
                Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
            'v':
                Mine.SaveAs('', ReportFormat::Xml, OutStr);
        end;
        Log.Add('sub ' + Step);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RHX Pub", 'OnAskValue', '', false, false)]
    local procedure AskValue(Rep: Report "RHX Page")
    var
        Target: Record "RHX Target" temporary;
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('sub value');
    end;

    [EventSubscriber(ObjectType::Table, Database::"RHX Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "RHX Trigger"; RunTrigger: Boolean)
    var
        Target: Record "RHX Target" temporary;
        OutStr: OutStream;
    begin
        Target.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RHX Page", '', ReportFormat::Xml, OutStr);
        Log.Add('sub table');
    end;
}

codeunit 95296 "RHX Assert"
{
    procedure AreEqual(E: Text; A: Text; M: Text)
    begin
        if E <> A then
            Error('%1: expected %2 got %3', M, E, A);
    end;
}

table 95010 "RHX Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 95011 "RHX Target"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95012 "RHX Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95013 "RHX Trigger"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 95019 "RHX Page"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHX Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rp.init [' + Row.GetFilters() + ']');
            case Log.GetInitDoes() of
                'Id':
                    Row.SetRange(Id, 2);
                'Qty':
                    Row.SetRange(Qty, 20, 30);
            end;
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init [' + Row.GetFilters() + ']');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    procedure ViewNow(): Text
    begin
        exit('[' + Row.GetFilters() + ']');
    end;

    var
        Log: Codeunit "RHX Log";
}

report 95020 "RHX Same"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHX Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('S:predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('S:row ' + Format(Row.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('S:rp.init [' + Row.GetFilters() + ']');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('S:rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('S:init [' + Row.GetFilters() + ']');
    end;

    trigger OnPreReport()
    begin
        Log.Add('S:pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('S:post');
    end;

    procedure ViewNow(): Text
    begin
        exit('[' + Row.GetFilters() + ']');
    end;

    var
        Log: Codeunit "RHX Log";
}

report 95021 "RHX Diff"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Item; "RHX Item")
        {
            column(Id_Item; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('D:predata [' + Item.GetFilters() + '] ' + Format(Item.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('D:row ' + Format(Item.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('D:rp.init [' + Item.GetFilters() + ']');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('D:rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('D:init [' + Item.GetFilters() + ']');
    end;

    trigger OnPreReport()
    begin
        Log.Add('D:pre [' + Item.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('D:post');
    end;

    procedure ViewNow(): Text
    begin
        exit('[' + Item.GetFilters() + ']');
    end;

    var
        Log: Codeunit "RHX Log";
}

report 95029 "RHX Proc"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHX Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('P:predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('P:row ' + Format(Row.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('P:rp.init [' + Row.GetFilters() + ']');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('P:rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('P:init [' + Row.GetFilters() + ']');
    end;

    trigger OnPreReport()
    begin
        Log.Add('P:pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('P:post');
    end;

    procedure ViewNow(): Text
    begin
        exit('[' + Row.GetFilters() + ']');
    end;

    var
        Log: Codeunit "RHX Log";
}

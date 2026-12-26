// Log, tables and reports of the cells in FirstUse.al, EarlyRead.al and OwnStatement.al.
codeunit 95301 "RHV Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;
        Calls: Integer;
        Plan: Text;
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

    procedure SetInitDoes(NewInitDoes: Text)
    begin
        InitDoes := NewInitDoes;
    end;

    procedure GetInitDoes(): Text
    begin
        exit(InitDoes);
    end;

    procedure SetPlan(NewPlan: Text)
    begin
        Plan := NewPlan;
    end;

    procedure GetPlan(): Text
    begin
        exit(Plan);
    end;
}

codeunit 95302 "RHV Assert"
{
    procedure AreEqual(E: Text; A: Text; M: Text)
    begin
        if E <> A then
            Error('%1: expected %2 got %3', M, E, A);
    end;
}

table 95310 "RHV Row"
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
        key(ByQty; Qty) { }
    }
}

table 95311 "RHV Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 95310 "RHV Page"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95315 "RHV Frame"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95320 "RHV None"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
            Log.Add('rp.init');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95321 "RHV Init"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
            Log.Add('rp.init');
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95324 "RHV InitId"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
            Log.Add('rp.init');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + Format(Row.Id));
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95325 "RHV PageId"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
            Log.Add('rp.init ' + Format(Row.Id));
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
}

report 95326 "RHV InitOther"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Id_Row; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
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
            Log.Add('rp.init');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('rp.open');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init ' + Format(Loc.Count()));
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
        exit('[' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9));
    end;

    var
        Log: Codeunit "RHV Log";
        Loc: Record "RHV Row";
}

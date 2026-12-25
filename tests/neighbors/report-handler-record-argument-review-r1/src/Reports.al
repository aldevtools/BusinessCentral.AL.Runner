// Log, tables and reports of the cells in Views.al, Marks.al, MarkedOnly.al and Orders.al.
codeunit 95301 "RHV Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;
        Calls: Integer;
        Plan: Text;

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

report 95311 "RHV NoPage"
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

report 95312 "RHV ProcPage"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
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

report 95313 "RHV ProcNoPage"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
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

report 95314 "RHV ProcTwo"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            trigger OnPreDataItem()
            begin
                Log.Add('predata Row [' + Row.GetFilters() + '] ' + Row.CurrentKey() + ' ' + Format(Row.Ascending(), 0, 9) + ' ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
        dataitem(Other; "RHV Other")
        {
            trigger OnPreDataItem()
            begin
                Log.Add('predata Other [' + Other.GetFilters() + '] ' + Other.CurrentKey() + ' ' + Format(Other.Ascending(), 0, 9) + ' ' + Format(Other.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Other.Id));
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

report 95315 "RHV Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = Main;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Number; Id) { }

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

    rendering
    {
        layout(Main)
        {
            Type = Word;
            LayoutFile = './src/layouts/ReportHandlerRunWord.docx';
        }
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

report 95316 "RHV Rdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = Main;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Number; Id) { }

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

    rendering
    {
        layout(Main)
        {
            Type = RDLC;
            LayoutFile = './src/layouts/ReportHandlerRunRdlc.rdlc';
        }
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

report 95317 "RHV Excel"
{
    UsageCategory = None;
    DefaultRenderingLayout = Main;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Number; Id) { }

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

    rendering
    {
        layout(Main)
        {
            Type = Excel;
            LayoutFile = './src/layouts/ReportHandlerRunExcel.xlsx';
        }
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

report 95318 "RHV Custom"
{
    UsageCategory = None;
    DefaultRenderingLayout = Main;

    dataset
    {
        dataitem(Row; "RHV Row")
        {
            column(Number; Id) { }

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

    rendering
    {
        layout(Main)
        {
            Type = Custom;
            MimeType = 'reportlayout/txt';
            LayoutFile = './src/layouts/ReportHandlerRunCustom.txt';
        }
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

report 95319 "RHV DataTwo"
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
        dataitem(Other; "RHV Other")
        {
            column(Id_Other; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata Other [' + Other.GetFilters() + '] ' + Other.CurrentKey() + ' ' + Format(Other.Ascending(), 0, 9) + ' ' + Format(Other.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Other.Id));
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

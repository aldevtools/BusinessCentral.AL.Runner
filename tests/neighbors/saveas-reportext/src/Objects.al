// Report.SaveAs of a report with a layout and one reportextension (issue 8486; corpus pull request 1747 measures an extension
// that adds a column and an OnPreReport of its own, an Error in the report's or the extension's OnPreReport, the static form
// and a fresh report variable): the measured shape, and the neighbors it does not measure (another error site, an extension
// that adds a data item or an OnPostReport, an Excel layout, a report variable used before the save), which keep main's answer.
table 97260 "NBX Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// The error site: 1 the report's OnPreReport, 2 its OnAfterGetRecord, 5 the extension's OnPreReport, 6 the extension's
// OnPostReport.
codeunit 97261 "NBX Mode"
{
    SingleInstance = true;

    var
        Site: Integer;

    procedure Set(NewSite: Integer)
    begin
        Site := NewSite;
    end;

    procedure Fire(Where: Integer)
    begin
        if Site = Where then
            Error('X%1', Where);
    end;
}

report 97262 "NBX Rdlc Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/NbxRdlc.rdl';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

reportextension 97263 "NBX Rdlc Ext" extends "NBX Rdlc Rpt"
{
    dataset
    {
        add(Int)
        {
            column(XN; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(5);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

// The measured Word shape, with a procedure to use the variable before a save.
report 97264 "NBX Word Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbxWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    procedure Mark()
    begin
        Used := true;
    end;

    var
        Mode: Codeunit "NBX Mode";
        Used: Boolean;
}

reportextension 97265 "NBX Word Ext" extends "NBX Word Rpt"
{
    dataset
    {
        add(Int)
        {
            column(XN; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(5);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

report 97266 "NBX Item Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbxItem.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

reportextension 97267 "NBX Item Ext" extends "NBX Item Rpt"
{
    dataset
    {
        addlast(Int)
        {
            dataitem(Extra; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(XN; Number) { }
            }
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(5);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

report 97268 "NBX Post Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbxPost.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

reportextension 97269 "NBX Post Ext" extends "NBX Post Rpt"
{
    dataset
    {
        add(Int)
        {
            column(XN; Number) { }
        }
    }

    trigger OnPostReport()
    begin
        Mode.Fire(6);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

report 97270 "NBX Excel Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Excel;
            LayoutFile = './src/NbxExcel.xlsx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

reportextension 97271 "NBX Excel Ext" extends "NBX Excel Rpt"
{
    dataset
    {
        add(Int)
        {
            column(XN; Number) { }
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(5);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

// The issue's shape: an RDLC report whose one extension only adds a column ("SRX Rdlc Col Rpt" of the cells).
report 97273 "NBX Rdlc Col Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;

            trigger OnAfterGetRecord()
            begin
                Mode.Fire(2);
            end;
        }
    }

    rendering
    {
        layout(L)
        {
            Type = RDLC;
            LayoutFile = './src/NbxRdlcCol.rdl';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NBX Mode";
}

reportextension 97274 "NBX Rdlc Col Ext" extends "NBX Rdlc Col Rpt"
{
    dataset
    {
        add(Int)
        {
            column(XN; Number) { }
        }
    }
}

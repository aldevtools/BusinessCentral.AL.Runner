//! A Word-layout report with nested data items whose top-level item yields no row, saved by
//! `Report.SaveAs(Id, '', ReportFormat::Pdf, OutStream)` (al-runner issues 9266 and 10378; corpus pull requests 1717 and 1991,
//! reports/layouts-word-render/WrSaveAsNestedNoRows.al and WrSaveAsBranchNoRows.al, assumption `report-save-nested-items-top-empty`): the parent calls
//! `CurrReport.Break()` in OnPreDataItem, its view `where(Number = filter('1&2'))` matches no row, or its table of the app is
//! empty. Two and three levels answer false with ReportResultEmpty, and the statement form raises it. Every shape with one
//! fact changed keeps main's answer.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::Built;

const OBJECTS: &str = r#"
table 2000000026 Integer { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { } } }

report 51060 "SN No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnNoRows.docx'; } }
}

report 51061 "SN Three No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                    column(CNum; Number) { }
                dataitem(G; Integer) { DataItemTableView = where(Number = const(1)); column(GNum; Number) { } }
            }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnThree.docx'; } }
}

report 51062 "SN Child Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                    column(CNum; Number) { }
                trigger OnPreDataItem() begin CurrReport.Break(); end;
            }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnChildEmpty.docx'; } }
}

report 51063 "SN Empty Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; "RT Row")
        {
            DataItemTableView = where(Id = const(2));
            column(PId; Id) { }
            dataitem(C; "RT Row") { column(CId; Id) { } }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnEmptyTable.docx'; } }
}

report 51064 "SN Conditional"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnPreDataItem() begin if not Seen then CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnConditional.docx'; } }
    var Seen: Boolean;
}

report 51065 "SN Break Post"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
            trigger OnPostDataItem() begin Posts += 1; end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnBreakPost.docx'; } }
    var Posts: Integer;
}

report 51066 "SN Child Trigger"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                    column(CNum; Number) { }
                trigger OnAfterGetRecord() begin Rows += 1; end;
            }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnChildTrigger.docx'; } }
    var Rows: Integer;
}

// The two-level report of the probe with one fact changed: its items on another table.
report 51068 "SN Other Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; "RT Row")
        {
            column(PId; Id) { }
            dataitem(C; "RT Row") { column(CId; Id) { } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnOtherTable.docx'; } }
}

// The same with another view of the parent.
report 51069 "SN Other View"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(2));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnOtherView.docx'; } }
}

// The probe's empty views and empty table (reports 91821, 91822, 91823).
report 51070 "SN View Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&2'));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnViewEmpty.docx'; } }
}

report 51071 "SN Three View Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&2'));
            column(PNum; Number) { }
            dataitem(C; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(CNum; Number) { }
                dataitem(G; Integer) { DataItemTableView = where(Number = const(1)); column(GNum; Number) { } }
            }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnThreeViewEmpty.docx'; } }
}

report 51072 "SN Table Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; "RT Row")
        {
            column(PId; Id) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnTableEmpty.docx'; } }
}

// Another view that matches no row either.
report 51073 "SN Other Empty View"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&3'));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'SnOtherEmptyView.docx'; } }
}

report 51074 "SN Rdlc No Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51074.rdl'; } }
}

report 51075 "SN Rdlc Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51075.rdl'; } }
}

report 51076 "SN Rdlc View Empty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = filter('1&2'));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51076.rdl'; } }
}

report 51077 "SN Rdlc Skip"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } }
            trigger OnAfterGetRecord() begin CurrReport.Skip(); end;
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51077.rdl'; } }
}

report 51078 "SN Rdlc Three"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(PNum; Number) { }
            dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } dataitem(G; Integer) { DataItemTableView = where(Number = const(1)); column(GNum; Number) { } } }
            trigger OnPreDataItem() begin CurrReport.Break(); end;
        }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51078.rdl'; } }
}

// Branching trees (al-runner issue 10378; corpus pull request 1991, reports/layouts-word-render/WrSaveAsBranchNoRows.al):
// every top-level item breaks, whatever the items below.
report 51080 "SN Branch"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51080.docx'; } }
}

report 51081 "SN Tops"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51081.docx'; } }
}

report 51082 "SN Deep"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(A1; Integer) { DataItemTableView = where(Number = const(1)); column(A1Num; Number) { }  } dataitem(A2; Integer) { DataItemTableView = where(Number = const(1)); column(A2Num; Number) { }  }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51082.docx'; } }
}

report 51083 "SN Four Levels"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }  }  }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51083.docx'; } }
}

report 51084 "SN Tops One Breaks"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }  }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51084.docx'; } }
}

report 51085 "SN Branch Kids Break"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51085.docx'; } }
}

report 51086 "SN Tops Mixed"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }  }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51086.docx'; } }
}

report 51087 "SN Branch Rdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51087.rdl'; } }
}

report 51088 "SN Branch Child Trigger"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } trigger OnAfterGetRecord() begin Rows += 1; end; } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }  } trigger OnPreDataItem() begin CurrReport.Break(); end; } 
    }
    var Rows: Integer;
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51088.docx'; } }
}

report 51089 "SN Tops View Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; "RT Row") { column(T2Id; Id) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51089.docx'; } }
}

report 51090 "SN Tops Table View"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "RT Row") { column(T1Id; Id) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51090.docx'; } }
}

report 51091 "SN Tops Table Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "RT Row") { column(T1Id; Id) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; "RT Row") { column(T2Id; Id) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51091.docx'; } }
}

report 51092 "SN Tops Break Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; "RT Row") { column(T2Id; Id) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51092.docx'; } }
}

report 51093 "SN Tops Table Break"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "RT Row") { column(T1Id; Id) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51093.docx'; } }
}

report 51094 "SN Three Tops Mixed"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } } dataitem(T3; "RT Row") { column(T3Id; Id) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51094.docx'; } }
}

report 51095 "SN Tops Mixed Rdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51095.rdl'; } }
}

report 51096 "SN Four Leaf Mixed"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } } dataitem(T3; "RT Row") { column(T3Id; Id) { } } dataitem(T4; Integer) { DataItemTableView = where(Number = const(1)); column(T4Num; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = 'Sn51096.docx'; } }
}

report 51097 "SN Three Tops Rdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } } dataitem(T3; "RT Row") { column(T3Id; Id) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { } } }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'Sn51097.rdl'; } }
}

codeunit 51067 "SN Tests"
{
    // The answer, whether the stream holds anything, and the error the save left.
    procedure Used(ReportId: Integer; Fmt: ReportFormat): Text
    var Tmp: Record "RT Row" temporary; Out: OutStream; Ok: Boolean;
    begin
        OneRow();
        ClearLastError();
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Ok := Report.SaveAs(ReportId, '', Fmt, Out);
        exit(Format(Ok) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryStatement(ReportId: Integer; Fmt: ReportFormat; var Tmp: Record "RT Row" temporary)
    var Out: OutStream;
    begin
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Report.SaveAs(ReportId, '', Fmt, Out);
    end;

    // Whether the statement form completed, whether the stream holds anything, and the error it raised.
    procedure Statement(ReportId: Integer; Fmt: ReportFormat): Text
    var Tmp: Record "RT Row" temporary; Done: Boolean;
    begin
        OneRow();
        ClearLastError();
        Done := TryStatement(ReportId, Fmt, Tmp);
        exit(Format(Done) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    // One row in "RT Row", so an item on it has a row unless it breaks or its view filters the row out.
    local procedure OneRow()
    var R: Record "RT Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
    end;

    procedure TwoPdf(): Text begin exit(Used(Report::"SN No Rows", ReportFormat::Pdf)); end;
    procedure TwoPdfStatement(): Text begin exit(Statement(Report::"SN No Rows", ReportFormat::Pdf)); end;
    procedure ThreePdf(): Text begin exit(Used(Report::"SN Three No Rows", ReportFormat::Pdf)); end;
    procedure ThreePdfStatement(): Text begin exit(Statement(Report::"SN Three No Rows", ReportFormat::Pdf)); end;
    procedure ChildEmptyPdf(): Text begin exit(Used(Report::"SN Child Empty", ReportFormat::Pdf)); end;
    procedure TwoWord(): Text begin exit(Used(Report::"SN No Rows", ReportFormat::Word)); end;
    procedure TwoWordStatement(): Text begin exit(Statement(Report::"SN No Rows", ReportFormat::Word)); end;
    procedure TwoHtmlStatement(): Text begin exit(Statement(Report::"SN No Rows", ReportFormat::Html)); end;
    procedure ThreeWord(): Text begin exit(Used(Report::"SN Three No Rows", ReportFormat::Word)); end;
    procedure ThreeHtmlStatement(): Text begin exit(Statement(Report::"SN Three No Rows", ReportFormat::Html)); end;
    procedure ViewEmptyWord(): Text begin exit(Used(Report::"SN View Empty", ReportFormat::Word)); end;
    procedure TableEmptyHtml(): Text begin NoRow(); exit(SavedAs(Report::"SN Table Empty", ReportFormat::Html)); end;
    procedure RdlcPdf(): Text begin exit(Used(Report::"SN Rdlc No Rows", ReportFormat::Pdf)); end;
    procedure RdlcWord(): Text begin exit(Used(Report::"SN Rdlc No Rows", ReportFormat::Word)); end;
    procedure RdlcPdfStatement(): Text begin exit(Statement(Report::"SN Rdlc No Rows", ReportFormat::Pdf)); end;
    procedure RdlcWordStatement(): Text begin exit(Statement(Report::"SN Rdlc No Rows", ReportFormat::Word)); end;
    procedure RdlcRowsPdf(): Text begin exit(Used(Report::"SN Rdlc Rows", ReportFormat::Pdf)); end;
    procedure RdlcViewEmptyPdf(): Text begin exit(Used(Report::"SN Rdlc View Empty", ReportFormat::Pdf)); end;
    procedure RdlcSkipPdf(): Text begin exit(Used(Report::"SN Rdlc Skip", ReportFormat::Pdf)); end;
    procedure RdlcThreePdf(): Text begin exit(Used(Report::"SN Rdlc Three", ReportFormat::Pdf)); end;
    procedure RdlcThreeWordStatement(): Text begin exit(Statement(Report::"SN Rdlc Three", ReportFormat::Word)); end;
    procedure TwoXml(): Text
    var Tmp: Record "RT Row" temporary; Out: OutStream; Ok: Boolean;
    begin
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"SN No Rows", '', ReportFormat::Xml, Out);
        exit(Format(Ok) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode());
    end;
    procedure TwoHtml(): Text begin exit(Used(Report::"SN No Rows", ReportFormat::Html)); end;
    procedure EmptyTablePdf(): Text begin exit(Used(Report::"SN Empty Table", ReportFormat::Pdf)); end;
    procedure ConditionalPdf(): Text begin exit(Used(Report::"SN Conditional", ReportFormat::Pdf)); end;
    procedure BreakPostPdf(): Text begin exit(Used(Report::"SN Break Post", ReportFormat::Pdf)); end;
    procedure ChildTriggerPdf(): Text begin exit(Used(Report::"SN Child Trigger", ReportFormat::Pdf)); end;
    procedure OtherTablePdf(): Text begin exit(Used(Report::"SN Other Table", ReportFormat::Pdf)); end;
    procedure OtherViewPdf(): Text begin exit(Used(Report::"SN Other View", ReportFormat::Pdf)); end;
    procedure ViewEmptyPdf(): Text begin exit(Used(Report::"SN View Empty", ReportFormat::Pdf)); end;
    procedure ViewEmptyPdfStatement(): Text begin exit(Statement(Report::"SN View Empty", ReportFormat::Pdf)); end;
    procedure ThreeViewEmptyPdf(): Text begin exit(Used(Report::"SN Three View Empty", ReportFormat::Pdf)); end;
    procedure ThreeViewEmptyPdfStatement(): Text begin exit(Statement(Report::"SN Three View Empty", ReportFormat::Pdf)); end;
    procedure TableEmptyPdf(): Text begin NoRow(); exit(Saved(Report::"SN Table Empty")); end;
    procedure TableEmptyPdfStatement(): Text
    var Tmp: Record "RT Row" temporary; Done: Boolean;
    begin
        NoRow();
        Done := TryStatement(Report::"SN Table Empty", ReportFormat::Pdf, Tmp);
        exit(Format(Done) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;
    procedure TableWithRowPdf(): Text begin exit(Used(Report::"SN Table Empty", ReportFormat::Pdf)); end;
    procedure BranchPdf(): Text begin exit(Used(Report::"SN Branch", ReportFormat::Pdf)); end;
    procedure BranchPdfStatement(): Text begin exit(Statement(Report::"SN Branch", ReportFormat::Pdf)); end;
    procedure BranchWord(): Text begin exit(Used(Report::"SN Branch", ReportFormat::Word)); end;
    procedure BranchHtmlStatement(): Text begin exit(Statement(Report::"SN Branch", ReportFormat::Html)); end;
    procedure TopsPdf(): Text begin exit(Used(Report::"SN Tops", ReportFormat::Pdf)); end;
    procedure TopsWordStatement(): Text begin exit(Statement(Report::"SN Tops", ReportFormat::Word)); end;
    procedure DeepPdf(): Text begin exit(Used(Report::"SN Deep", ReportFormat::Pdf)); end;
    procedure FourLevelsPdf(): Text begin exit(Used(Report::"SN Four Levels", ReportFormat::Pdf)); end;
    procedure BranchXml(): Text
    var Tmp: Record "RT Row" temporary; Out: OutStream; Ok: Boolean;
    begin
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"SN Branch", '', ReportFormat::Xml, Out);
        exit(Format(Ok) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode());
    end;
    procedure BranchRdlcPdf(): Text begin exit(Used(Report::"SN Branch Rdlc", ReportFormat::Pdf)); end;
    procedure BranchRdlcWordStatement(): Text begin exit(Statement(Report::"SN Branch Rdlc", ReportFormat::Word)); end;
    procedure TopsOneBreaksPdf(): Text begin exit(Used(Report::"SN Tops One Breaks", ReportFormat::Pdf)); end;
    procedure BranchKidsBreakPdf(): Text begin exit(Used(Report::"SN Branch Kids Break", ReportFormat::Pdf)); end;
    procedure TopsViewTablePdf(): Text begin NoRow(); exit(Saved(Report::"SN Tops View Table")); end;
    procedure TopsTableViewPdf(): Text begin NoRow(); exit(Saved(Report::"SN Tops Table View")); end;
    procedure TopsTableTablePdf(): Text begin NoRow(); exit(Saved(Report::"SN Tops Table Table")); end;
    procedure TopsBreakTablePdf(): Text begin NoRow(); exit(Saved(Report::"SN Tops Break Table")); end;
    procedure TopsTableBreakPdf(): Text begin NoRow(); exit(Saved(Report::"SN Tops Table Break")); end;
    procedure TopsMixedPdf(): Text begin exit(Used(Report::"SN Tops Mixed", ReportFormat::Pdf)); end;
    procedure TopsMixedPdfStatement(): Text begin exit(Statement(Report::"SN Tops Mixed", ReportFormat::Pdf)); end;
    procedure TopsMixedWord(): Text begin exit(Used(Report::"SN Tops Mixed", ReportFormat::Word)); end;
    procedure ThreeTopsMixedPdf(): Text begin NoRow(); exit(Saved(Report::"SN Three Tops Mixed")); end;
    procedure TopsMixedRdlcPdf(): Text begin exit(Used(Report::"SN Tops Mixed Rdlc", ReportFormat::Pdf)); end;
    procedure TopsMixedRdlcWordStatement(): Text begin exit(Statement(Report::"SN Tops Mixed Rdlc", ReportFormat::Word)); end;
    procedure ThreeTopsRdlcPdf(): Text begin NoRow(); exit(SavedAs(Report::"SN Three Tops Rdlc", ReportFormat::Pdf)); end;
    procedure ThreeTopsRdlcWord(): Text begin NoRow(); exit(SavedAs(Report::"SN Three Tops Rdlc", ReportFormat::Word)); end;
    procedure ThreeTopsMixedWord(): Text begin NoRow(); exit(SavedAs(Report::"SN Three Tops Mixed", ReportFormat::Word)); end;
    procedure ThreeTopsMixedHtml(): Text begin NoRow(); exit(SavedAs(Report::"SN Three Tops Mixed", ReportFormat::Html)); end;
    procedure FourLeafPdf(): Text begin NoRow(); exit(SavedAs(Report::"SN Four Leaf Mixed", ReportFormat::Pdf)); end;
    procedure FourLeafHtml(): Text begin NoRow(); exit(SavedAs(Report::"SN Four Leaf Mixed", ReportFormat::Html)); end;
    procedure FourLeafXml(): Text begin NoRow(); exit(SavedAs(Report::"SN Four Leaf Mixed", ReportFormat::Xml)); end;
    procedure ThreeTopsMixedWithRowPdf(): Text begin exit(Used(Report::"SN Three Tops Mixed", ReportFormat::Pdf)); end;
    procedure BranchChildTriggerPdf(): Text begin exit(Used(Report::"SN Branch Child Trigger", ReportFormat::Pdf)); end;
    procedure OtherEmptyViewPdf(): Text begin exit(Used(Report::"SN Other Empty View", ReportFormat::Pdf)); end;

    local procedure NoRow()
    var R: Record "RT Row";
    begin
        R.DeleteAll();
        ClearLastError();
    end;

    local procedure Saved(ReportId: Integer): Text
    begin
        exit(SavedAs(ReportId, ReportFormat::Pdf));
    end;

    local procedure SavedAs(ReportId: Integer; Fmt: ReportFormat): Text
    var Tmp: Record "RT Row" temporary; Out: OutStream; Ok: Boolean;
    begin
        Tmp.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Ok := Report.SaveAs(ReportId, '', Fmt, Out);
        exit(Format(Ok) + '|' + Format(Tmp.Data.HasValue()) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;
}
"#;

const EMPTY: &str = "The report couldn\u{2019}t be generated, because it was empty. Adjust your filters and try again.";

fn run(proc: &str) -> Result<Value, Signal> {
    Built::from_source(&format!("{}{OBJECTS}", crate::rendered_text::FIXTURE)).run_in("SN Tests", proc)
}

#[track_caller]
fn refused(proc: &str, want: &str) {
    match run(proc) {
        Err(Signal::Unsupported(why)) => assert!(why.contains(want), "{proc}: {why}"),
        other => panic!("{proc}: expected a refusal naming {want:?}, got {other:?}"),
    }
}

/// WrSaveAsNestedNoRows.al:209, :296, :465, :519 and :573 (the answer used), :227, :314, :487, :541 and :593 (the
/// statement), and as Word and Html where the parent breaks (:698-870): false or raised, ReportResultEmpty, the stream empty;
/// each marks the assumption.
#[test]
fn a_nested_word_report_whose_top_item_is_empty_answers_the_empty_report_error_as_pdf() {
    for p in [
        "TwoPdf",
        "ThreePdf",
        "ViewEmptyPdf",
        "ThreeViewEmptyPdf",
        "TableEmptyPdf",
        "TwoWord",
        "TwoHtml",
        "ThreeWord",
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
    for p in [
        "TwoPdfStatement",
        "ThreePdfStatement",
        "ViewEmptyPdfStatement",
        "ThreeViewEmptyPdfStatement",
        "TableEmptyPdfStatement",
        "TwoWordStatement",
        "TwoHtmlStatement",
        "ThreeHtmlStatement",
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// The child alone breaks, or the parent's table of the app holds a row: the parent wrote a row, so main's Pdf
/// (WrSaveAsNestedNoRows.al:255 measures a Pdf for the first).
#[test]
fn a_nested_word_report_whose_parent_wrote_a_row_keeps_main_s_pdf() {
    for p in ["ChildEmptyPdf", "TableWithRowPdf"] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(p)), "Yes|Yes||", "{p}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// One fact changed each: a view that filters the row out instead of the Break, a Break under a condition,
/// another trigger of the parent, a trigger of the child, the items on another table than Integer, another view of the parent,
/// another view of the parent that matches no row either.
/// Main refuses each; so does this runtime.
#[test]
fn the_nested_shapes_the_probe_did_not_measure_keep_main_s_refusal() {
    for p in [
        "EmptyTablePdf",
        "ConditionalPdf",
        "BreakPostPdf",
        "ChildTriggerPdf",
        "OtherTablePdf",
        "OtherViewPdf",
        "OtherEmptyViewPdf",
    ] {
        refused(p, "not measured on BC");
    }
}

/// As Xml the empty nested report saves its dataset with no error (WrSaveAsNestedNoRows.al:760), as on main.
#[test]
fn a_nested_word_report_whose_top_item_breaks_saves_its_xml_dataset() {
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("TwoXml")), "Yes|Yes|");
    assert!(!assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty));
}

/// An RDLC copy of the nested report whose parent breaks (al-runner issue 9798; corpus pull request 1717, report 91748,
/// WrSaveAsNestedNoRows.al:946, :963, :977, :994): as Pdf and as Word, with the answer used and as a statement, BC answers
/// true, raises no error and writes nothing; each marks the assumption.
#[test]
fn a_nested_rdlc_report_whose_parent_breaks_answers_true_and_writes_nothing() {
    // Three levels answer the same: the tree is not a shape (corpus pull request 1991, WrSaveAsBranchNoRows.al:1545 and :1577).
    for p in [
        "RdlcPdf",
        "RdlcWord",
        "RdlcPdfStatement",
        "RdlcWordStatement",
        "RdlcThreePdf",
        "RdlcThreeWordStatement",
    ] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(p)), "Yes|No||", "{p}");
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// The RDLC shapes no cell measures keep main's answer, the placeholder: the parent writes its row; the parent's view matches
/// no row; the parent skips its row in OnAfterGetRecord.
#[test]
fn the_nested_rdlc_shapes_the_probe_did_not_measure_keep_main_s_placeholder() {
    for p in ["RdlcRowsPdf", "RdlcViewEmptyPdf", "RdlcSkipPdf"] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(p)), "Yes|Yes||", "{p}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// Trees that branch or run deeper, every top-level item breaking (al-runner issue 10378; corpus pull request 1991,
/// WrSaveAsBranchNoRows.al:865 and :882 parent > (A, B), :897 and :914 Word, :929 and :946 Html, :1195 parent > A > (A1, A2),
/// :1312 and :1329 two top-level items with children, :1468 parent > (A, B, C); the tree is not a shape, so a chain of four
/// levels answers the same): false or raised, ReportResultEmpty, the stream empty, marking the assumption.
#[test]
fn a_word_report_whose_branching_tree_has_every_top_item_break_answers_the_empty_report_error() {
    for p in [
        "BranchPdf",
        "BranchPdfStatement",
        "BranchWord",
        "BranchHtmlStatement",
        "TopsPdf",
        "TopsWordStatement",
        "DeepPdf",
        "FourLevelsPdf",
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// A top-level item that gives a row, or only items below one that break (WrSaveAsBranchNoRows.al:1351 only T1 breaks, :1000
/// the kids break), keeps main's Pdf; as Xml the dataset is saved (:961).
#[test]
fn branching_trees_where_a_top_item_gives_a_row_keep_main_s_answer() {
    for p in ["TopsOneBreaksPdf", "BranchKidsBreakPdf"] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(p)), "Yes|Yes||", "{p}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("BranchXml")), "Yes|Yes|");
    assert!(!assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty));
}

/// The RDLC copy of a branching tree whose top-level item breaks answers true and writes nothing (WrSaveAsBranchNoRows.al:1545,
/// :1594).
#[test]
fn branching_rdlc_trees_where_every_top_item_breaks_answer_true_and_write_nothing() {
    for p in ["BranchRdlcPdf", "BranchRdlcWordStatement"] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(p)), "Yes|No||", "{p}");
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// An item below a top-level one with a trigger: no cell measures it, main refuses.
#[test]
fn branching_trees_the_probe_did_not_measure_keep_main_s_refusal() {
    for p in ["BranchChildTriggerPdf"] {
        refused(p, "not measured on BC");
    }
}

/// Top-level items that yield no row in the same way (WrSaveAsBranchNoRows.al:1312 two breaking tops; WrSaveAsNestedNoRows.al:573
/// a table with no row): the empty-report error, marking the assumption. Two empty tables are a chain of those two pins.
#[test]
fn a_word_report_whose_top_items_are_both_empty_tables_answers_the_empty_report_error() {
    assumptions::clear_hits();
    assert_eq!(
        al_testkit::text(run("TopsTableTablePdf")),
        format!("No|No|ReportResultEmpty|{EMPTY}")
    );
    assert!(assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty));
}

/// Two top-level items that yield no row in two different ways (corpus pull request 2013, WrSaveAsMixedTops.al, all eight pairs
/// of break, view empty and table empty, both orders, used and statement, BC 27.5, 28.5 and 29.0): the empty-report error,
/// marking the assumption.
#[test]
fn a_word_report_whose_two_top_items_are_empty_in_different_ways_answers_the_empty_report_error() {
    for p in [
        "TopsMixedPdf",
        "TopsMixedPdfStatement",
        "TopsViewTablePdf",
        "TopsTableViewPdf",
        "TopsBreakTablePdf",
        "TopsTableBreakPdf",
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// Every top-level item yields no row, any count and mix (corpus pull request 2013, WrSaveAsMixedTops.al on BC 27.5, 28.5 and
/// 29.0): Pdf BVT :1868, four tops :1932, :1964; Word and Html the pairs :2259-:2514 and BVT :2548, :2565; the leaf :2220. The
/// empty-report error, marking the assumption.
#[test]
fn a_word_report_whose_every_top_item_is_empty_answers_the_empty_report_error_for_any_count_and_mix() {
    for p in [
        "ThreeTopsMixedPdf",
        "ThreeTopsMixedWord",
        "ThreeTopsMixedHtml",
        "TopsMixedWord",
        "FourLeafPdf",
        "FourLeafHtml",
        // One top-level item by a view or an empty table, as Word or Html: the pairs VV and TT (:2463, :2497) apply the rule.
        "ViewEmptyWord",
        "TableEmptyHtml",
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

/// One row anywhere gives a document (WrSaveAsMixedTops.al:2124-2205 Pdf), and Xml completes with its dataset and no error
/// (:2531-:2761), as on main: neither takes the new rows.
#[test]
fn a_row_or_xml_keeps_main_s_answer_for_tops_that_yield_no_row() {
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("FourLeafXml")), "Yes|Yes||");
    assert!(!assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty));
    // T3 holds a row: the run writes one, the save keeps main's Pdf.
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("ThreeTopsMixedWithRowPdf")), "Yes|Yes||");
    assert!(!assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty));
}

/// An RDLC layout whose top-level items yield no row by a Break and a view: true, no error, an empty stream, in both forms
/// (WrSaveAsMixedTops.al:2870-:2993, BV and BVT, Pdf and Word). Marks the assumption. A table of the app with the view and the
/// Break (no cell) keeps main's placeholder.
#[test]
fn an_rdlc_report_whose_every_top_item_is_empty_by_a_break_and_a_view_answers_true_and_writes_nothing() {
    for (p, want) in [
        ("TopsMixedRdlcPdf", "Yes|No||"),
        ("TopsMixedRdlcWordStatement", "Yes|No||"),
        ("ThreeTopsRdlcPdf", "Yes|No||"),
        ("ThreeTopsRdlcWord", "Yes|No||"),
    ] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)).trim_end_matches('|'),
            want.trim_end_matches('|'),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopEmpty),
            "{p}"
        );
    }
}

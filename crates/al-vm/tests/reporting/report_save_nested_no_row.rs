//! A Word-layout report with nested data items whose top-level item calls `CurrReport.Break()` in OnPreDataItem, saved by
//! `Report.SaveAs(Id, '', ReportFormat::Pdf, OutStream)` (al-runner issue 9266; corpus pull request 1717,
//! reports/layouts-word-render/WrSaveAsNestedNoRows.al, assumption `report-save-nested-items-top-break`): two and three
//! levels answer false with ReportResultEmpty, and the statement form raises it. Every shape with one fact changed keeps
//! main's answer.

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
    procedure TwoHtml(): Text begin exit(Used(Report::"SN No Rows", ReportFormat::Html)); end;
    procedure EmptyTablePdf(): Text begin exit(Used(Report::"SN Empty Table", ReportFormat::Pdf)); end;
    procedure ConditionalPdf(): Text begin exit(Used(Report::"SN Conditional", ReportFormat::Pdf)); end;
    procedure BreakPostPdf(): Text begin exit(Used(Report::"SN Break Post", ReportFormat::Pdf)); end;
    procedure ChildTriggerPdf(): Text begin exit(Used(Report::"SN Child Trigger", ReportFormat::Pdf)); end;
    procedure OtherTablePdf(): Text begin exit(Used(Report::"SN Other Table", ReportFormat::Pdf)); end;
    procedure OtherViewPdf(): Text begin exit(Used(Report::"SN Other View", ReportFormat::Pdf)); end;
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

/// WrSaveAsNestedNoRows.al:204 and :291 (the answer used), :222 and :309 (the statement): false or raised, ReportResultEmpty,
/// the stream empty; each marks the assumption.
#[test]
fn a_nested_word_report_whose_top_item_breaks_answers_the_empty_report_error_as_pdf() {
    for p in ["TwoPdf", "ThreePdf"] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopBreak),
            "{p}"
        );
    }
    for p in ["TwoPdfStatement", "ThreePdfStatement"] {
        assumptions::clear_hits();
        assert_eq!(
            al_testkit::text(run(p)),
            format!("No|No|ReportResultEmpty|{EMPTY}"),
            "{p}"
        );
        assert!(
            assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopBreak),
            "{p}"
        );
    }
}

/// The child alone breaks: the parent wrote a row, so main's Pdf (WrSaveAsNestedNoRows.al:250 measures a Pdf too).
#[test]
fn a_nested_word_report_whose_child_alone_breaks_keeps_main_s_pdf() {
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("ChildEmptyPdf")), "Yes|Yes||");
    assert!(!assumptions::take_hits().contains(&Assumption::ReportSaveNestedItemsTopBreak));
}

/// One fact changed each: another format, a view that filters the row out instead of the Break, a Break under a condition,
/// another trigger of the parent, a trigger of the child, the items on another table than Integer, another view of the parent.
/// Main refuses each; so does this runtime.
#[test]
fn the_nested_shapes_the_probe_did_not_measure_keep_main_s_refusal() {
    for p in [
        "TwoWord",
        "TwoHtml",
        "EmptyTablePdf",
        "ConditionalPdf",
        "BreakPostPdf",
        "ChildTriggerPdf",
        "OtherTablePdf",
        "OtherViewPdf",
    ] {
        refused(p, "not measured on BC");
    }
}

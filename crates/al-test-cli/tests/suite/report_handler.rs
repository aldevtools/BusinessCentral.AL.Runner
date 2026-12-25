//! `[ReportHandler]`: a run that would show the request page calls the handler with the report instead
//! (corpus:"LT AE Report Handler", corpus:"LT AE Report Handler Calls").

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 61500 "RH Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 61504 "RH Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
codeunit 61501 "RH Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
report 61502 "RH Proc"
{
    ProcessingOnly = true;
    dataset { dataitem(Row; "RH Row") { trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
    requestpage
    {
        trigger OnInit() var L: Codeunit "RH Log"; begin L.Add('RP OnInit'); end;
        trigger OnOpenPage() var L: Codeunit "RH Log"; begin L.Add('RP OnOpenPage'); end;
    }
    trigger OnInitReport() var L: Codeunit "RH Log"; begin L.Add('OnInitReport'); end;
    trigger OnPreReport() var L: Codeunit "RH Log"; begin L.Add('OnPreReport'); end;
}
report 61505 "RH Rendered"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'RHRendered.rdl';
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } } }
    requestpage { }
}
report 61506 "RH Saved"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
}
report 61507 "RH Marks Read"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } trigger OnAfterGetRecord() begin if Row.Mark() then; end; } }
}
report 61508 "RH Closing"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
    requestpage
    {
        trigger OnOpenPage() var L: Codeunit "RH Log"; begin L.Add('RP OnOpenPage'); end;
        trigger OnClosePage() var L: Codeunit "RH Log"; begin L.Add('RP OnClosePage'); end;
    }
}
report 61509 "RH Batch"
{
    ProcessingOnly = true;
    PreviewMode = PrintLayout;
    requestpage { }
}
report 61503 "RH Layout"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } } }
    requestpage { }
}
"#;

fn source(tests: &str) -> String {
    format!(
        "{OBJECTS}\ncodeunit 61600 T {{ Subtype = Test; var L: Codeunit \"RH Log\"; Mode: Integer;
        local procedure Seed() var R: Record \"RH Row\"; begin R.DeleteAll(); R.Id := 1; R.Insert(); R.Id := 2; R.Insert(); Commit(); L.Take(); Mode := 0; end;
        procedure Check(Expected: Text; Actual: Text) begin if Expected <> Actual then Error('expected <%1> got <%2>', Expected, Actual); end;
        [ReportHandler] procedure Handler(var R: Report \"RH Proc\") begin L.Add('handler'); if Mode = 1 then begin R.UseRequestPage(false); R.Run(); end; end;
        {tests} }}"
    )
}

fn outcomes(tests: &str) -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(&source(tests), "T")
}

#[test]
fn the_handler_answers_a_run_with_the_request_page_and_the_report_runs_only_when_it_runs_it() {
    let got = outcomes(
        "[Test] [HandlerFunctions('Handler')] procedure Plain() begin Seed(); Report.Run(Report::\"RH Proc\");
            Check('OnInitReport;RP OnInit;handler;', L.Take()); end;
        [Test] [HandlerFunctions('Handler')] procedure RunsIt() begin Seed(); Mode := 1; Report.Run(Report::\"RH Proc\");
            Check('OnInitReport;RP OnInit;handler;OnPreReport;row 1;row 2;', L.Take()); end;
        [Test] [HandlerFunctions('Handler')] procedure RequestPageOnly() var P: Text; begin Seed(); P := Report.RunRequestPage(Report::\"RH Proc\");
            Check('', P); Check('OnInitReport;RP OnInit;handler;', L.Take()); end;
        [Test] procedure ExecuteCallsNoHandler() begin Seed(); Report.Execute(Report::\"RH Proc\", '');
            Check('OnInitReport;RP OnInit;OnPreReport;row 1;row 2;', L.Take()); end;
        [Test] procedure SaveAsCallsNoHandler() var B: Record \"RH Blob\" temporary; O: OutStream; begin Seed(); B.Data.CreateOutStream(O);
            Check('No', Format(Report.SaveAs(Report::\"RH Proc\", '', ReportFormat::Xml, O))); Check('OnInitReport;RP OnInit;', L.Take()); end;",
    );
    for (n, o) in &got {
        assert_eq!(o, &Outcome::Pass, "{n}");
    }
}

/// A report with a dataset and a request page is handed over too (corpus:"LT RHK Tests"/RHK_DatasetReportWithRequestPage).
#[test]
fn a_report_handler_for_a_report_with_a_dataset_is_called() {
    let got = outcomes(
        "[ReportHandler] procedure LayoutHandler(var R: Report \"RH Layout\") begin L.Add('layout-handler'); end;
        [Test] [HandlerFunctions('LayoutHandler')] procedure Layout() begin Seed(); Report.Run(Report::\"RH Layout\");
            Check('layout-handler;', L.Take()); end;",
    );
    assert_eq!(got[0].1, Outcome::Pass, "{got:?}");
}

/// A run without the request page of a report that renders output calls the handler bound for it (Run: reports/layouts-saveas/
/// corpus:"LT Y43 SP Request Page Tests"/Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler; RunModal:
/// reports/reporthandler/AeReportHandler.al:237 Report_RunModal_RdlcReportCallsRegisteredHandler, corpus pull request 1199, al-runner
/// issue 7269: `Report.RunModal(Report::"Assembly Order", false, false)` logs `rdlc-handler;`).
#[test]
fn a_run_without_the_page_of_a_rendering_report_calls_its_handler() {
    let got = outcomes(
        "[ReportHandler] procedure RenderedHandler(var R: Report \"RH Rendered\") begin L.Add('rendered-handler'); end;
        [Test] [HandlerFunctions('RenderedHandler')] procedure Rendered() begin Seed(); Report.RunModal(Report::\"RH Rendered\", false, false);
            Check('rendered-handler;', L.Take()); end;",
    );
    assert_eq!(got[0].1, Outcome::Pass, "{got:?}");
}

/// A processing-only report run without its page with a handler bound: whether the handler is called is not pinned.
#[test]
fn a_run_without_the_page_of_a_processing_only_report_with_a_handler_stays_as_it_was() {
    let got = outcomes(
        "[Test] [HandlerFunctions('Handler')] procedure NoPage() begin Seed(); Report.RunModal(Report::\"RH Proc\", false, false); end;",
    );
    assert!(!matches!(got[0].1, Outcome::Pass), "{got:?}");
}

/// Runs `tests`, which all pass, and gives the assumptions of each.
fn marks(tests: &str) -> Vec<Vec<Assumption>> {
    let got = al_testkit::outcomes_and_marks_in(&source(tests), "T");
    assert!(got.iter().all(|(_, o, _)| *o == Outcome::Pass), "{got:?}");
    got.into_iter().map(|(_, _, marks)| marks).collect()
}

/// A record argument that the hand-over drops counts only where something sees the difference: a test whose handler does not
/// run the report stays a clean pass (corpus pull request 2707, `report-handler-record-argument`).
#[test]
fn a_dropped_record_argument_marks_the_test_only_when_the_report_runs() {
    let got = marks(
        "[ReportHandler] procedure LayoutHandler(var R: Report \"RH Layout\") begin L.Add('layout-handler'); end;
        [Test] [HandlerFunctions('LayoutHandler')] procedure EmptyHandler() var R: Record \"RH Row\"; begin Seed(); R.SetRange(Id, 2);
            Report.Run(Report::\"RH Layout\", false, false, R); Check('layout-handler;', L.Take()); end;
        [Test] [HandlerFunctions('Handler')] procedure EmptyHandlerWithThePage() var R: Record \"RH Row\"; begin Seed(); R.SetRange(Id, 2);
            Report.Run(Report::\"RH Proc\", true, false, R); Check('OnInitReport;RP OnInit;handler;', L.Take()); end;
        [Test] [HandlerFunctions('Handler')] procedure RunsIt() var R: Record \"RH Row\"; begin Seed(); Mode := 1; R.SetRange(Id, 2);
            Report.Run(Report::\"RH Proc\", true, false, R); Check('OnInitReport;RP OnInit;handler;OnPreReport;row 1;row 2;', L.Take()); end;",
    );
    assert_eq!(got, [vec![], vec![], vec![Assumption::ReportHandlerRecordArgument]]);
}

/// A SaveAs in the handler reads the whole view of a record argument with MarkedOnly. Without the request page main did that
/// already, so the pass stays clean; with it main refused the run (corpus pull request 2707).
#[test]
fn a_save_as_in_the_handler_reads_the_view_of_a_marked_only_record() {
    let test = |name: &str, window: &str| {
        format!(
            "[Test] [HandlerFunctions('SaveHandler')] procedure {name}() var R: Record \"RH Row\"; begin Seed(); R.Get(2); R.Mark(true);
            R.MarkedOnly(true); Report.Run(Report::\"RH Saved\", {window}, false, R); Check('row 2;', L.Take()); end;"
        )
    };
    let tests = format!(
        "[ReportHandler] procedure SaveHandler(var R: Report \"RH Saved\") var B: Record \"RH Blob\" temporary; O: OutStream;
            begin B.Data.CreateOutStream(O); R.SaveAs('', ReportFormat::Xml, O); end; {} {}",
        test("WithoutThePage", "false"),
        test("WithThePage", "true")
    );
    assert_eq!(marks(&tests), [vec![], vec![Assumption::ReportHandlerRecordArgument]]);
}

/// Marks of a record argument without MarkedOnly choose no row and stand in no filter text: dropping them counts only where the
/// report's code reads marks.
#[test]
fn dropped_marks_without_marked_only_mark_the_test_only_where_the_report_reads_marks() {
    let test = |name: &str, report: &str| {
        format!(
            "[ReportHandler] procedure {name}Handler(var R: Report \"{report}\") var B: Record \"RH Blob\" temporary; O: OutStream;
                begin B.Data.CreateOutStream(O); R.SaveAs('', ReportFormat::Xml, O); end;
            [Test] [HandlerFunctions('{name}Handler')] procedure {name}() var R: Record \"RH Row\"; begin Seed(); R.Get(2); R.Mark(true);
                Report.Run(Report::\"{report}\", false, false, R); end;"
        )
    };
    let tests = test("NamesTheItem", "RH Saved") + &test("ReadsTheMark", "RH Marks Read");
    assert_eq!(marks(&tests), [vec![], vec![Assumption::ReportHandlerRecordArgument]]);
}

/// A SaveAs with parameters that reads a MarkedOnly record runs the request page's OnOpenPage (corpus pull request 2707); with an
/// OnClosePage too, what runs is not measured: neither does, and the pass stays clean.
#[test]
fn a_save_as_with_parameters_in_the_handler_runs_no_trigger_of_a_page_with_on_close_page() {
    let tests = "[ReportHandler] procedure SaveHandler(var R: Report \"RH Closing\") var B: Record \"RH Blob\" temporary; O: OutStream; X: Text;
            begin B.Data.CreateOutStream(O); X := '<?xml version=\"1.0\" standalone=\"yes\"?><ReportParameters name=\"RH Closing\" id=\"61508\"><DataItems>'
                + '<DataItem name=\"Row\">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>'; R.SaveAs(X, ReportFormat::Xml, O); end;
        [Test] [HandlerFunctions('SaveHandler')] procedure WithOnClosePage() var R: Record \"RH Row\"; begin Seed(); R.Get(2); R.Mark(true);
            R.MarkedOnly(true); Report.Run(Report::\"RH Closing\", false, false, R); Check('row 2;', L.Take()); end;";
    assert_eq!(marks(tests), [vec![]]);
}

/// A processing-only report that declares a layout property (corpus/tests/al-language/pages/properties/03-report-props.al:7) is
/// handed over as main does it: the entry about reports with a layout is not for it.
#[test]
fn a_processing_only_report_with_a_layout_property_stays_a_clean_pass() {
    let tests = "[ReportHandler] procedure BatchHandler(var R: Report \"RH Batch\") begin L.Add('batch-handler'); end;
        [Test] [HandlerFunctions('BatchHandler')] procedure Batch() begin Seed(); Report.Run(Report::\"RH Batch\");
            Check('batch-handler;', L.Take()); end;";
    assert_eq!(marks(tests), [vec![]]);
}

/// The handler of a dataset report runs that report again and gets the run too. This rests on `report-handler-nested-run` as soon
/// as one run on the way shows its request page, however deep it is; main ran the others already (corpus pull request 2707).
#[test]
fn a_nested_run_marks_the_test_where_the_outer_or_the_inner_run_shows_the_page() {
    let test = |name: &str, outer: bool, inner: [bool; 2]| {
        let [first, second] = inner;
        format!(
            "[ReportHandler] procedure {name}Handler(var R: Report \"RH Saved\") begin Mode += 1; L.Add('H' + Format(Mode)); case Mode of
                1: begin R.UseRequestPage({first}); R.RunModal(); end; 2: begin R.UseRequestPage({second}); R.RunModal(); end; end; end;
            [Test] [HandlerFunctions('{name}Handler')] procedure {name}() begin Seed(); Report.RunModal(Report::\"RH Saved\", {outer}, false);
                Check('H1;H2;H3;', L.Take()); end;"
        )
    };
    let tests = test("Nowhere", false, [false, false])
        + &test("Outer", true, [false, false])
        + &test("Inner", false, [true, false])
        + &test("Innermost", false, [false, true]);
    let nested = vec![Assumption::ReportHandlerNestedRun];
    assert_eq!(marks(&tests), [vec![], nested.clone(), nested.clone(), nested]);
}

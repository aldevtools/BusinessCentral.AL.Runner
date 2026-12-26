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
report 61510 "RH Frame"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
    requestpage { trigger OnInit() var L: Codeunit "RH Log"; begin L.Add('RP OnInit'); end; }
    trigger OnInitReport() var L: Codeunit "RH Log"; begin L.Add('OnInitReport'); end;
}
codeunit 61511 "RH Saver"
{
    [IntegrationEvent(false, false)] procedure OnSave(var R: Report "RH Frame") begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RH Saver", 'OnSave', '', false, false)] local procedure Saves(var R: Report "RH Frame") begin Save(R); end;
    procedure Save(var R: Report "RH Frame") var B: Record "RH Blob" temporary; O: OutStream;
    begin B.Data.CreateOutStream(O); R.SaveAs('', ReportFormat::Xml, O); end;
}
report 61512 "RH Kept"
{
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } } }
    requestpage { SaveValues = true; trigger OnInit() var L: Codeunit "RH Log"; begin L.Add('RP OnInit'); end; }
    trigger OnInitReport() var L: Codeunit "RH Log"; begin L.Add('OnInitReport'); end;
}
report 61513 "RH Off"
{
    UseRequestPage = false;
    dataset { dataitem(Row; "RH Row") { column(Id; Id) { } } }
}
report 61514 "RH Own Filter"
{
    dataset { dataitem(Row; "RH Row") { RequestFilterFields = Id; column(Id; Id) { } trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
    requestpage { trigger OnInit() begin Row.SetRange(Id, 2); end; }
    procedure Read() begin L.Add('filter ' + Row.GetFilters()); end;
    var L: Codeunit "RH Log";
}
report 61515 "RH Own View"
{
    dataset
    {
        dataitem(Row; "RH Row") { column(Id; Id) { } trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; }
        dataitem(Other; "RH Row") { column(OtherId; Id) { } }
    }
    procedure Set(Group: Integer) begin Row.FilterGroup(Group); Row.SetRange(Id, 2); Row.FilterGroup(0); end;
    procedure Read() begin L.Add('filter ' + Row.GetFilters()); end;
    var L: Codeunit "RH Log";
}
report 61516 "RH Own Proc"
{
    ProcessingOnly = true;
    dataset { dataitem(Row; "RH Row") { trigger OnAfterGetRecord() var L: Codeunit "RH Log"; begin L.Add('row ' + Format(Row.Id)); end; } }
    procedure Set(Group: Integer) begin Row.FilterGroup(Group); Row.SetRange(Id, 2); Row.FilterGroup(0); end;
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

/// A handler that takes one step per letter of `Steps`, and the runs that call it: `Marked` with a MarkedOnly record of row 2.
/// The handler's own statements: S SaveAs, X Execute, W Print, U RunModal, R Run, Q RunRequestPage, C Clear, V UseRequestPage, I Insert, L LockTable.
/// What it calls: P a SaveAs in a procedure, E one in an event subscriber, J an Insert in a procedure. A handler that is called
/// again while it runs only says so. Every log below is that of the named cell on Business Central (corpus pull request 2707).
const FRAME: &str = r#"
    var Steps: Text; Calls: Integer;
    [ReportHandler] procedure FrameHandler(var R: Report "RH Frame") var B: Record "RH Blob" temporary; Row: Record "RH Row"; P: Codeunit "RH Saver"; O: OutStream; I: Integer;
    begin
        Calls += 1; if Calls > 1 then begin L.Add('again'); exit; end;
        L.Take(); B.Data.CreateOutStream(O); Row.Id := 3;
        for I := 1 to StrLen(Steps) do case Steps[I] of
            'S': R.SaveAs('', ReportFormat::Xml, O);
            'X': R.Execute('');
            'W': R.Print('');
            'U': R.RunModal();
            'R': R.Run();
            'Q': R.RunRequestPage();
            'C': begin Clear(R); L.Add('clear'); end;
            'V': begin R.UseRequestPage(false); L.Add('used'); end;
            'P': P.Save(R);
            'E': P.OnSave(R);
            'I': begin Row.Insert(); L.Add('written'); end;
            'J': begin Write(); L.Add('written'); end;
            'L': begin Row.LockTable(); L.Add('locked'); end;
        end;
    end;
    [ReportHandler] procedure ProcHandler(var R: Report "RH Proc") var Row: Record "RH Row"; begin L.Take(); Row.Id := 3; Row.Insert(); L.Add('written'); end;
    local procedure Write() var Row: Record "RH Row"; begin Row.Id := 3; Row.Insert(); end;
    local procedure Go(NewSteps: Text; WithPage: Boolean; Marked: Boolean; Expected: Text) var R: Record "RH Row";
    begin
        Seed(); Steps := NewSteps; Calls := 0; R.Get(2); R.Mark(true); R.MarkedOnly(true);
        if Marked then Report.RunModal(Report::"RH Frame", WithPage, false, R) else Report.RunModal(Report::"RH Frame", WithPage, false);
        Check(NewSteps + ': ' + Expected, NewSteps + ': ' + L.Take());
    end;
    local procedure Raises(NewSteps: Text; WithPage: Boolean; Marked: Boolean; Expected: Text) begin asserterror Go(NewSteps, WithPage, Marked, ''); Check(Expected, GetLastErrorText()); end;
"#;

/// One test per window (`true`, `false`), `body` with `{w}` for it; all of them pass.
fn frame_passes(handler: &str, body: &str) {
    let test = |w: bool| {
        let body = body.replace("{w}", &w.to_string());
        format!("[Test] [HandlerFunctions('{handler}')] procedure Window_{w}() begin {body} end;")
    };
    let got = outcomes(&format!("{FRAME} {} {}", test(true), test(false)));
    assert!(
        got.len() == 2 && got.iter().all(|(_, o)| *o == Outcome::Pass),
        "{got:?}"
    );
}

/// The MarkedOnly record of the run belongs to the handler's own statements: a SaveAs in a procedure it calls, in a subscriber or
/// in the handler that runs again reads every row (cells Window_Su, Window_sp, Window_Eu).
#[test]
fn the_marked_only_record_is_read_by_the_own_statements_of_the_handler_only() {
    frame_passes(
        "FrameHandler",
        "Go('S', {w}, true, 'row 2;'); Go('P', {w}, true, 'row 1;row 2;'); Go('E', {w}, true, 'row 1;row 2;'); Go('S', {w}, false, 'row 1;row 2;');",
    );
}

/// The first use after a Clear runs OnInitReport and the request page's OnInit before the method does anything, in a handler
/// with a MarkedOnly record (cell Window_Marked_Log_CVS).
#[test]
fn the_first_use_after_a_clear_in_the_handler_runs_the_request_pages_on_init() {
    frame_passes(
        "FrameHandler",
        "Go('CVS', {w}, true, 'clear;OnInitReport;RP OnInit;used;row 2;');",
    );
}

/// A report with a SaveValues request page starts its page at a first use in any case; in a handler with a MarkedOnly record the
/// same first use does not run the page's OnInit a second time, and does not rest on `report-handler-record-argument`.
#[test]
fn a_first_use_in_the_handler_of_a_report_with_save_values_runs_the_request_pages_on_init_once() {
    let got = marks(
        r#"
        [ReportHandler] procedure KeptHandler(var R: Report "RH Kept") var V: Report "RH Kept";
        begin L.Take(); V.UseRequestPage(false); Check('OnInitReport;RP OnInit;', L.Take()); end;
        [Test] [HandlerFunctions('KeptHandler')] procedure Once() var Row: Record "RH Row";
        begin Seed(); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Report.RunModal(Report::"RH Kept", true, false, Row); end;"#,
    );
    assert_eq!(got, [Vec::<Assumption>::new()]);
}

/// The report the handler got runs once: a second SaveAs raises, wherever the first one was (cells Window_EuSu, Window_Shsp).
/// Without a record argument too: cells NoRec_SS_Window, NoRec_SS_NoWindow, NoRec_ES_Window and NoRec_SP_Window of a standalone
/// probe on a local Business Central, with the same answer for a plain and a filtered record (Plain_SS_Window, Filter_SS_Window).
#[test]
fn a_second_save_as_of_the_report_the_handler_got_raises() {
    let once = "'The object has been run. Use the function CLEAR(Report).'";
    let raises =
        |steps: &str| format!("Raises('{steps}', {{w}}, true, {once}); Raises('{steps}', {{w}}, false, {once});");
    frame_passes("FrameHandler", &["SS", "ES", "SP"].map(raises).concat());
}

/// With the answer used, the second SaveAs answers false as anywhere else: the handler rules change nothing there, so a run
/// without its page takes no assumption.
#[test]
fn a_second_save_as_with_its_answer_used_stays_unmarked() {
    let got = marks(
        r#"
        [ReportHandler] procedure TwiceHandler(var R: Report "RH Frame") var B: Record "RH Blob" temporary; O: OutStream;
        begin B.Data.CreateOutStream(O); R.SaveAs('', ReportFormat::Xml, O); if R.SaveAs('', ReportFormat::Xml, O) then Error('saved twice'); end;
        [Test] [HandlerFunctions('TwiceHandler')] procedure Twice() begin Seed(); Report.RunModal(Report::"RH Frame", false, false); end;"#,
    );
    assert_eq!(got, [Vec::<Assumption>::new()]);
}

/// Run, RunModal, Execute, Print and RunRequestPage of the report the handler got call the handler again, any number of times and
/// after a SaveAs. The record ends there: a SaveAs after them reads every row (cells Window_XuSu, _WuSu, _UuSu, _SuXu, _XuXu, the
/// same _Plain, Window_Marked_Run_SaveAs, Window_Marked_RequestPage_SaveAs; and Window_Plain_Execute_Run, _Run_Execute, _SaveAs_Run).
#[test]
fn run_execute_print_and_request_page_in_the_handler_call_it_again_and_end_the_record() {
    // After a Run of the variable the next use is another instance: its triggers run again (cells Window_Marked_Run_SaveAs,
    // Window_Plain_Run_Execute). A Run of the variable after a static RunModal(id, false) is measured without a record argument
    // only (cells P.f.oS, P.f.oX), so the steps that begin with such a Run take the window `true` for the others.
    let both = |steps: &str, w: &str, marked: &str, plain: &str| {
        format!("Go('{steps}', {w}, true, '{marked}'); Go('{steps}', {w}, false, '{plain}');")
    };
    let reads = |s: &str, w: &str, log: &str| {
        let all = format!("{log}row 1;row 2;");
        both(&format!("{s}S"), w, &all, &all)
    };
    let again = |steps: &str, w: &str| both(steps, w, "again;again;", "again;again;");
    let new_instance = "again;OnInitReport;RP OnInit;";
    let body = ["X", "W", "U", "Q"].map(|s| reads(s, "{w}", "again;")).concat()
        + &reads("R", "true", new_instance)
        + &both("SX", "{w}", "row 2;again;", "row 1;row 2;again;")
        + &["XX", "XR", "XU", "XQ", "QX"].map(|s| again(s, "{w}")).concat()
        + &["WR", "UR", "QR"].map(|s| again(s, "true")).concat()
        + &both(
            "RX",
            "true",
            &format!("{new_instance}again;"),
            &format!("{new_instance}again;"),
        )
        + &format!(
            "Go('RS', false, false, '{new_instance}row 1;row 2;'); Go('RX', false, false, '{new_instance}again;');"
        );
    frame_passes("FrameHandler", &body);
}

/// A Clear first makes another instance: a Run, a RunModal or a RunRequestPage of it does not end the record (cells
/// Window_Marked_Clear_Run_SaveAs, _Clear_RunModal_SaveAs, _Clear_RequestPage_SaveAs).
#[test]
fn a_run_after_a_clear_in_the_handler_keeps_the_record() {
    let first_use = "clear;OnInitReport;RP OnInit;again;";
    frame_passes(
        "FrameHandler",
        &format!(
            "Go('CRS', {{w}}, true, '{first_use}OnInitReport;RP OnInit;row 2;'); Go('CUS', {{w}}, true, '{first_use}row 2;');
             Go('CQS', {{w}}, true, '{first_use}row 2;');"
        ),
    );
}

/// The own code of a handler whose run shows the request page has no transaction, for a processing-only report too; without the
/// page it writes (cells Page_RunModal_*, Proc_RunModal_Window_Insert). A RunRequestPage is such a run, for a processing-only report
/// too (cells Page_RequestPage_Static_Insert, Proc_RequestPage_Static_Insert, Proc_RequestPage_Variable_Insert).
#[test]
fn a_report_handler_writes_only_where_the_run_shows_no_request_page() {
    let none = "'A transaction must be started before changes can be made to the database.'";
    let tests = format!(
        "{FRAME}
        [Test] [HandlerFunctions('FrameHandler')] procedure WithThePage() begin Raises('I', true, false, {none}); Raises('J', true, false, {none});
            Raises('L', true, false, {none}); Raises('I', true, true, {none}); end;
        [Test] [HandlerFunctions('FrameHandler')] procedure WithoutThePage() begin Go('I', false, false, 'written;'); Go('J', false, false, 'written;');
            Go('L', false, false, 'locked;'); end;
        [Test] [HandlerFunctions('ProcHandler')] procedure ProcessingOnly() begin Seed(); asserterror Report.RunModal(Report::\"RH Proc\", true, false);
            Check({none}, GetLastErrorText()); Check('', L.Take()); end;
        [Test] [HandlerFunctions('ProcHandler')] procedure ProcessingOnlyRequestPage() var R: Report \"RH Proc\"; X: Text; begin
            Seed(); asserterror X := Report.RunRequestPage(Report::\"RH Proc\"); Check({none}, GetLastErrorText());
            asserterror X := R.RunRequestPage(); Check({none}, GetLastErrorText()); end;"
    );
    let marks: Vec<_> = marks(&tests)
        .iter()
        .map(|m| m.contains(&Assumption::ReportHandlerReportKinds))
        .collect();
    assert_eq!(marks, [true, false, true, true]);
}

/// What the tests below share: `Flag` logs the getter, `Twice` runs the report it got once more and a nested handler writes.
const STATE: &str = r#"
    var Calls: Integer;
    local procedure Flag(Shows: Boolean) begin if Shows then L.Add('on') else L.Add('off'); end;
    [ReportHandler] procedure FlagHandler(var R: Report "RH Layout") begin L.Add('H'); Flag(R.UseRequestPage()); end;
    [ReportHandler] procedure OffHandler(var R: Report "RH Off") begin L.Add('H'); Flag(R.UseRequestPage()); end;
    [ReportHandler] procedure ProcTwice(var R: Report "RH Proc") begin Calls += 1; L.Add('H'); if Calls = 1 then R.RunModal(); end;
    [ReportHandler] procedure ProcExecutes(var R: Report "RH Proc") begin L.Take(); L.Add('H'); if Calls = 0 then R.Execute(''); end;
    [ReportHandler] procedure WritesNested(var R: Report "RH Layout") var Row: Record "RH Row";
    begin Calls += 1; if Calls = 1 then R.Execute('') else begin Row.Id := 3; Row.Insert(); L.Add('written'); end; end;
"#;

/// A call the handler takes starts nothing, in the test too: the handler gets every later call of the variable. Execute and Print
/// turn the request page off before the handler runs, RunRequestPage turns it on (cells P.UU, P.Uq, P.qX, P.XW, P.Wq and P.Xo of
/// a standalone probe on Business Central, corpus pull request 2707).
#[test]
fn the_handler_gets_every_call_of_a_report_variable_and_sees_the_request_page_go_off_and_on() {
    let got = marks(&format!(
        "{STATE} [Test] [HandlerFunctions('FlagHandler')] procedure Calls_() var V: Report \"RH Layout\"; begin Seed();
            V.RunModal(); Flag(V.UseRequestPage()); V.RunModal(); V.RunRequestPage(); Check('H;on;on;H;on;H;on;', L.Take());
            V.Execute(''); Flag(V.UseRequestPage()); V.Print(''); Flag(V.UseRequestPage()); Check('H;off;off;H;off;off;', L.Take());
            V.RunRequestPage(); Flag(V.UseRequestPage()); V.Execute(''); V.Run(); Flag(V.UseRequestPage());
            Check('H;on;on;H;off;H;off;on;', L.Take()); end;"
    ));
    // The RunRequestPage of a report with a dataset rests on the second one.
    assert_eq!(
        got,
        [vec![
            Assumption::ReportHandlerNestedRun,
            Assumption::ReportHandlerReportKinds
        ]]
    );
}

/// Main answered these already (cells F.X..g and R.U.U.g), so they take no assumption: an Execute of a report that declares
/// UseRequestPage = false, and a RunModal in the handler of a RunModal of a variable.
#[test]
fn calls_that_were_answered_before_stay_clean_passes() {
    let got = marks(&format!(
        "{STATE} [Test] [HandlerFunctions('OffHandler')] procedure Off() var V: Report \"RH Off\"; begin Seed();
            V.Execute(''); Flag(V.UseRequestPage()); Check('H;off;off;', L.Take()); end;
        [Test] [HandlerFunctions('ProcTwice')] procedure Nested() var V: Report \"RH Proc\"; begin Seed(); Calls := 0;
            V.RunModal(); Check('OnInitReport;RP OnInit;H;H;', L.Take()); end;"
    ));
    assert_eq!(got, [vec![], vec![]]);
}

/// A processing-only report itself runs by Execute and Print, once: a refused one turns the request page off as well (cells
/// R.X1X..g, R.W1W..g), a RunModal after one in the handler runs without the page and is refused (cell R.UU.X.w), and a SaveAs
/// raises its own error, whatever ran before (cell R.n.XS.w).
#[test]
fn a_processing_only_report_runs_by_execute_and_print_once() {
    let once = "Check('The object has been run. Use the function CLEAR(Report).', GetLastErrorText());";
    let again = |call: &str| {
        format!(
            "Clear(V); V.{call}; Check('OnInitReport;RP OnInit;OnPreReport;row 1;row 2;', L.Take()); V.UseRequestPage(true);
             asserterror V.{call}; {once} if V.UseRequestPage() then Error('on after {call}');"
        )
        .replace("Error('on after Execute('')')", "Error('on after Execute')")
        .replace("Error('on after Print('')')", "Error('on after Print')")
    };
    let got = marks(&format!(
        "{STATE} [Test] [HandlerFunctions('ProcExecutes')] procedure Runs() var V: Report \"RH Proc\"; B: Record \"RH Blob\" temporary; O: OutStream;
        begin Seed(); Calls := 1; {} {} B.Data.CreateOutStream(O); asserterror V.SaveAs('', ReportFormat::Xml, O);
            if StrPos(GetLastErrorText(), 'is a processing-only report') = 0 then Error(GetLastErrorText());
            Calls := 0; Clear(V); V.RunModal(); Check('H;OnPreReport;row 1;row 2;', L.Take()); asserterror V.RunModal(); {once} Check('', L.Take()); end;",
        again("Execute('')"),
        again("Print('')")
    ));
    assert!(got[0].contains(&Assumption::ReportHandlerNestedRun), "{got:?}");
}

/// A handler below a run with the request page may not write, though an Execute turned the page of its own run off (cells P.n.X.w
/// and P.f.X.w).
#[test]
fn a_nested_handler_writes_only_where_no_outer_run_shows_the_request_page() {
    let none = "'A transaction must be started before changes can be made to the database.'";
    let got = outcomes(&format!(
        "{STATE} [Test] [HandlerFunctions('WritesNested')] procedure WithThePage() begin Seed(); Calls := 0;
            asserterror Report.RunModal(Report::\"RH Layout\"); Check({none}, GetLastErrorText()); Check('', L.Take()); end;
        [Test] [HandlerFunctions('WritesNested')] procedure WithoutThePage() begin Seed(); Calls := 0;
            Report.RunModal(Report::\"RH Layout\", false, false); Check('written;', L.Take()); end;"
    ));
    assert!(got.iter().all(|(_, o)| *o == Outcome::Pass), "{got:?}");
}

/// The filter the request page's OnInit sets on a data item is there for a procedure called after it and gone where a SaveAs reads the
/// data item, in the handler a run with or without a record argument called too (cells `Filters_V_SaveAs`, `Filters_SaveAs`,
/// `Filters_Taken_V_RunModal`, `Filters_Taken_RunModal_Rec`), and gone on the page of a `RunRequestPage` of a variable
/// (`Filters_Page_V_RunRequestPage_Execute`).
#[test]
fn a_filter_of_the_request_pages_on_init_is_gone_at_the_save_as() {
    let tests = r#"
        local procedure Save(var R: Report "RH Own Filter") var B: Record "RH Blob" temporary; O: OutStream;
        begin B.Data.CreateOutStream(O); R.SaveAs('', ReportFormat::Xml, O); end;
        [ReportHandler] procedure Saves(var R: Report "RH Own Filter") begin L.Add('handler'); Save(R); end;
        [RequestPageHandler] procedure Page(var P: TestRequestPage "RH Own Filter") begin L.Add('page <' + P.Row.GetFilter(Id) + '>'); P.OK().Invoke(); end;
        [Test] procedure Variable() var R: Report "RH Own Filter"; begin Seed(); R.Read(); Save(R); Check('filter Id: 2;row 1;row 2;', L.Take()); end;
        [Test] procedure Number() var B: Record "RH Blob" temporary; O: OutStream; begin Seed(); B.Data.CreateOutStream(O);
            Report.SaveAs(Report::"RH Own Filter", '', ReportFormat::Xml, O); Check('row 1;row 2;', L.Take()); end;
        [Test] procedure View() var R: Report "RH Own Filter"; Row: Record "RH Row"; begin Seed(); Row.SetRange(Id, 1); R.SetTableView(Row); Save(R); Check('row 1;', L.Take()); end;
        [Test] [HandlerFunctions('Saves')] procedure Taken() var R: Report "RH Own Filter"; begin Seed(); R.RunModal(); Check('handler;row 1;row 2;', L.Take()); end;
        [Test] [HandlerFunctions('Saves')] procedure TakenWithRecord() var Row: Record "RH Row"; begin Seed(); Row.SetRange(Id, 1);
            Report.RunModal(Report::"RH Own Filter", true, false, Row); Check('handler;row 1;row 2;', L.Take()); end;
        [Test] [HandlerFunctions('Page')] procedure RequestPage() var R: Report "RH Own Filter"; begin Seed(); R.RunRequestPage(); Check('page <>;', L.Take()); end;"#;
    let got = outcomes(tests);
    assert_eq!(got.len(), 6);
    for (n, o) in &got {
        assert_eq!(o, &Outcome::Pass, "{n}");
    }
    // The SetTableView of `View` replaces the filter before the start: nothing is dropped there.
    for ((n, _), m) in got.iter().zip(marks(tests)) {
        assert_eq!(
            m.contains(&Assumption::ReportOwnFilterAtStart),
            !n.ends_with("View"),
            "{n}"
        );
    }
}

/// A run starts a data item from the view of `SetTableView` alone: what a procedure of the report set before, in any filter group, is
/// gone, also with parameters that do not name the item. `SetTableView` leaves the item as it is until then: a procedure reads none of
/// it before the run and all of it after. Cells of the filter app: `Taken_C_View_SetBefore`, `Taken_G_SetBefore`, `Taken_G_View_SetBefore`,
/// `Taken_N_View_SetBefore`, `Two_G_Run`, `Execute_C_View_NoPars`, `SaveAs_C_ParsOther`, `SaveAs_C_ParsPlain`, `Save_N_View_Marked`.
#[test]
fn a_run_starts_a_data_item_from_the_view_of_set_table_view_alone() {
    let tests = r#"
        local procedure Save(var R: Report "RH Own View"; Items: Text) var B: Record "RH Blob" temporary; O: OutStream;
        begin B.Data.CreateOutStream(O); if Items <> '' then Items := '<?xml version="1.0" standalone="yes"?><ReportParameters name="RH Own View" id="61515"><DataItems>' + Items + '</DataItems></ReportParameters>';
            R.SaveAs(Items, ReportFormat::Xml, O); end;
        local procedure View(var R: Report "RH Own View") var Row: Record "RH Row"; begin Row.SetRange(Id, 1); R.SetTableView(Row); end;
        local procedure Item(Name: Text): Text begin exit('<DataItem name="' + Name + '">VERSION(1) SORTING(Field1)</DataItem>'); end;
        [ReportHandler] procedure Saves(var R: Report "RH Own View") begin L.Add('handler'); Save(R, ''); end;
        [Test] [HandlerFunctions('Saves')] procedure TakenViewSet() var R: Report "RH Own View"; begin Seed(); View(R); R.Set(0); R.Read(); R.RunModal(); Check('filter Id: 2;handler;row 1;', L.Take()); end;
        [Test] [HandlerFunctions('Saves')] procedure TakenGroup() var R: Report "RH Own View"; begin Seed(); R.Set(2); R.RunModal(); Check('handler;row 1;row 2;', L.Take()); end;
        [Test] [HandlerFunctions('Saves')] procedure TakenViewGroup() var R: Report "RH Own View"; begin Seed(); View(R); R.Set(2); R.RunModal(); Check('handler;row 1;', L.Take()); end;
        [Test] [HandlerFunctions('Saves')] procedure TakenViewRead() var R: Report "RH Own View"; begin Seed(); View(R); R.Read(); R.RunModal(); Check('filter ;handler;row 1;', L.Take()); end;
        [Test] procedure RunGroup() var R: Report "RH Own Proc"; begin Seed(); R.Set(2); R.UseRequestPage(false); R.RunModal(); Check('row 1;row 2;', L.Take()); end;
        [Test] procedure ExecuteViewSet() var R: Report "RH Own Proc"; Row: Record "RH Row"; begin Seed(); Row.SetRange(Id, 1); R.SetTableView(Row); R.Set(0); R.Execute(''); Check('row 1;', L.Take()); end;
        [Test] procedure ParametersOther() var R: Report "RH Own View"; begin Seed(); R.Set(0); Save(R, Item('Other')); Check('row 1;row 2;', L.Take()); end;
        [Test] procedure ParametersNamed() var R: Report "RH Own View"; begin Seed(); R.Set(0); Save(R, Item('Row') + Item('Other')); Check('row 1;row 2;', L.Take()); end;
        [Test] procedure ViewAlone() var R: Report "RH Own View"; begin Seed(); View(R); Save(R, ''); R.Read(); Check('row 1;filter Id: 1;', L.Take()); end;"#;
    let got = outcomes(tests);
    assert_eq!(got.len(), 9);
    let wrong: Vec<_> = got.iter().filter(|(_, o)| *o != Outcome::Pass).collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
    // Without a view the starts with a named item and with a view alone were measured before.
    for ((n, _), m) in got.iter().zip(marks(tests)) {
        let pinned = n.ends_with("ParametersNamed") || n.ends_with("ViewAlone");
        assert_eq!(m.contains(&Assumption::ReportOwnFilterAtStart), !pinned, "{n}");
    }
}

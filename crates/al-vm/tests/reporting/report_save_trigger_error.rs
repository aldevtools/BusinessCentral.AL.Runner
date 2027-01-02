//! An error a report trigger raises inside Report.SaveAs (`reports/save_trigger_error.rs`; corpus pull request 1579,
//! reports/layouts-saveas/SaveAsTriggerErrors.al, issue 8486): the measured shape answers under the assumption
//! saveas-trigger-error-reaches-caller, and a save under a layout selection row, which the cells do not have, keeps main's
//! refusal.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;

const OBJECTS: &str = r#"
table 51090 "TE Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 51091 "TE Fire"
{
    procedure Fire() begin Error('TE stop'); end;
}

report 51092 "TE Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWord.docx'; } }
    trigger OnPreReport() var F: Codeunit "TE Fire"; begin F.Fire(); end;
}

report 51094 "TE Inner"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(T; "TE Row") { trigger OnPostDataItem() begin Error('TE inner'); end; } }
}

// The measured Word shape, whose OnPreReport runs another report that fails in its OnPostDataItem (not measured).
report 51095 "TE Word Nested"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWordNested.docx'; } }
    trigger OnPreReport() begin Report.Run(Report::"TE Inner", false); end;
}

report 51098 "TE Init Fails"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(T; "TE Row") { } }
    trigger OnInitReport() begin Error('TE init'); end;
}

// The measured Word shape, whose OnPreReport runs a report whose OnInitReport fails (not measured).
report 51099 "TE Word Nested Init"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWordNestedInit.docx'; } }
    trigger OnPreReport() begin Report.Run(Report::"TE Init Fails", false); end;
}

table 51096 "TE Crm Entity" { TableType = CRM;
    fields { field(1; EntityId; Guid) { } field(2; Name; Text[100]) { } }
    keys { key(PK; EntityId) { } } }

// The measured Word shape, whose OnPreReport writes a row of a CRM table before its error.
report 51097 "TE Word Crm"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWordCrm.docx'; } }
    trigger OnPreReport()
    var E: Record "TE Crm Entity";
    begin
        E.Init(); E.EntityId := CreateGuid(); E.Name := 'x'; E.Insert();
        Error('TE stop');
    end;
}

codeunit 51100 "TE Iso Pub"
{
    [IntegrationEvent(false, false, true)] procedure OnIso() begin end;
}

// A subscriber of the Isolated event that writes a row and fails: its writes are rolled back and its error swallowed.
codeunit 51101 "TE Iso Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"TE Iso Pub", 'OnIso', '', false, false)]
    local procedure WriteAndFail()
    var R: Record "TE Row";
    begin
        R.Id := 99; R.Insert();
        Error('TE iso');
    end;
}

// The measured Word shape, whose OnPreReport raises the Isolated event (a write rolled back) before its error.
report 51102 "TE Word Iso"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWordIso.docx'; } }
    trigger OnPreReport() var P: Codeunit "TE Iso Pub"; begin P.OnIso(); Error('TE stop'); end;
}

// No layout of its own; one report extension adds a Word layout. With a column, as "SAE No Layout Rpt", and without.
report 51104 "TE No Layout Col"
{
    UsageCategory = None;
    dataset { dataitem(T; "TE Row") { column(Id; Id) { } } }
}

reportextension 51105 "TE No Layout Col Word" extends "TE No Layout Col"
{
    rendering { layout(X) { Type = Word; LayoutFile = 'TeNoLayoutColWord.docx'; } }
}

report 51106 "TE No Layout No Col"
{
    UsageCategory = None;
    dataset { dataitem(T; "TE Row") { } }
}

reportextension 51107 "TE No Layout No Col Word" extends "TE No Layout No Col"
{
    rendering { layout(X) { Type = Word; LayoutFile = 'TeNoLayoutNoColWord.docx'; } }
}

// Corpus pull request 2409: the error comes on the second row.
report 51108 "TE Word Row"
{
    UsageCategory = None;
    DefaultRenderingLayout = W;
    dataset
    {
        dataitem(T; "TE Row")
        {
            column(Id; Id) { }
            trigger OnAfterGetRecord() var F: Codeunit "TE Fire"; begin if Id = 2 then F.Fire(); end;
        }
    }
    rendering { layout(W) { Type = Word; LayoutFile = 'TeWordRow.docx'; } }
}

codeunit 51093 "TE Tests"
{
    // Report.SaveAs with a RecordRef on two rows: the answer (or "raised"), the stream's length, the last error.
    local procedure SavedWithRecordRef(ReportId: Integer; Format: ReportFormat; AsStatement: Boolean): Text
    var R: Record "TE Row"; Tmp: Record "TE Row" temporary; Ref: RecordRef; Out: OutStream; Answer: Text;
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert();
        R.Id := 2; R.Insert();
        Commit();
        ClearLastError();
        Ref.Open(Database::"TE Row");
        Tmp.Data.CreateOutStream(Out);
        if AsStatement then begin
            asserterror Report.SaveAs(ReportId, '', Format, Out, Ref);
            Answer := 'raised';
        end else
            Answer := System.Format(Report.SaveAs(ReportId, '', Format, Out, Ref));
        exit(Answer + '|' + System.Format(Tmp.Data.Length) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure RecordRefUsed(): Text begin exit(SavedWithRecordRef(Report::"TE Word Row", ReportFormat::Pdf, false)); end;
    procedure RecordRefStatement(): Text begin exit(SavedWithRecordRef(Report::"TE Word Row", ReportFormat::Pdf, true)); end;
    procedure RecordRefOnPreReport(): Text begin exit(SavedWithRecordRef(Report::"TE Word", ReportFormat::Pdf, false)); end;
    procedure RecordRefXml(): Text begin exit(SavedWithRecordRef(Report::"TE Word Row", ReportFormat::Xml, false)); end;

    local procedure Saved(): Text
    var R: Record "TE Row"; Tmp: Record "TE Row" temporary; Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Tmp.Data.CreateOutStream(Out);
        if Report.SaveAs(Report::"TE Word", '', ReportFormat::Pdf, Out) then
            exit('Yes');
        exit('No|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure NoSelectionRow(): Text begin exit(Saved()); end;

    local procedure SavedOf(ReportId: Integer): Text
    var R: Record "TE Row"; Tmp: Record "TE Row" temporary; Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        ClearLastError();
        Tmp.Data.CreateOutStream(Out);
        if Report.SaveAs(ReportId, '', ReportFormat::Pdf, Out) then
            exit('Yes');
        exit('No|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure NestedReportError(): Text begin exit(SavedOf(Report::"TE Word Nested")); end;
    procedure NoLayoutWithColumn(): Text begin exit(SavedOf(Report::"TE No Layout Col")); end;
    procedure NoLayoutWithoutColumn(): Text begin exit(SavedOf(Report::"TE No Layout No Col")); end;
    procedure NestedReportInitError(): Text begin exit(SavedOf(Report::"TE Word Nested Init")); end;

    procedure CrmWriteThenError(): Text
    begin
        if HasTableConnection(TableConnectionType::CRM, 'TE') then UnregisterTableConnection(TableConnectionType::CRM, 'TE');
        RegisterTableConnection(TableConnectionType::CRM, 'TE', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'TE');
        exit(SavedOf(Report::"TE Word Crm"));
    end;

    // Committed before the save, so the event is isolated (nothing pending in the caller's transaction).
    procedure IsolatedWriteRolledBackThenError(): Text
    var R: Record "TE Row"; Tmp: Record "TE Row" temporary; Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Commit();
        ClearLastError();
        Tmp.Data.CreateOutStream(Out);
        if Report.SaveAs(Report::"TE Word Iso", '', ReportFormat::Pdf, Out) then
            exit('Yes');
        exit('No|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    procedure WordBuiltinRow(): Text
    var S: Record "Report Layout Selection";
    begin
        S."Report ID" := Report::"TE Word"; S."Company Name" := CompanyName(); S.Type := S.Type::"Word (built-in)"; S.Insert();
        exit(Saved());
    end;
}
"#;

fn run(proc: &str) -> Result<Value, Signal> {
    super::report_management_stand_in::built(OBJECTS).run_in("TE Tests", proc)
}

#[test]
fn a_trigger_error_in_the_measured_shape_answers_false_with_the_error() {
    assumptions::clear_hits();
    assert_eq!(al_testkit::text(run("NoSelectionRow")), "No|Dialog|TE stop");
    assert!(assumptions::take_hits().contains(&Assumption::SaveasTriggerErrorReachesCaller));
}

/// A RecordRef that limits the rows changes nothing for an error in OnAfterGetRecord (corpus pull request 2409, cells A and B).
#[test]
fn a_row_error_of_a_save_with_a_record_ref_reaches_the_caller() {
    for (proc, answer) in [
        ("RecordRefUsed", "No|0|Dialog|TE stop"),
        ("RecordRefStatement", "raised|0|Dialog|TE stop"),
    ] {
        assumptions::clear_hits();
        assert_eq!(al_testkit::text(run(proc)), answer, "{proc}");
        assert!(
            assumptions::take_hits().contains(&Assumption::SaveasTriggerErrorReachesCaller),
            "{proc}"
        );
    }
}

/// With a RecordRef no cell has the error in OnPreReport, and none saves as Xml: main's refusal stays.
#[test]
fn another_trigger_or_format_with_a_record_ref_keeps_the_refusal() {
    for proc in ["RecordRefOnPreReport", "RecordRefXml"] {
        match run(proc) {
            Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{proc}: {why}"),
            other => panic!("{proc}: expected the refusal, got {other:?}"),
        }
    }
}

/// The cells have no layout selection row: under the company's Word (built-in) row the save keeps main's refusal.
#[test]
fn a_trigger_error_under_a_layout_selection_row_keeps_the_refusal() {
    match run("WordBuiltinRow") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

/// The error of a report another report's trigger runs keeps its own origin: here the nested report's OnPostDataItem, which
/// the cells do not measure, not the outer report's OnPreReport (issue 8486, review of the merge train). Main's refusal stays.
#[test]
fn an_error_of_a_nested_reports_trigger_keeps_the_refusal() {
    match run("NestedReportError") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

/// A row written to a CRM table, which lives in its connection's store, counts as a write of the run: main's refusal stays.
#[test]
fn a_crm_write_before_the_trigger_error_keeps_the_refusal() {
    match run("CrmWriteThenError") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

/// Another report that starts during the run (here one whose OnInitReport fails) means the cells' shape is left: main's
/// refusal stays, whichever trigger of the other report raised (issue 8486, review of round 4).
#[test]
fn an_error_of_a_nested_reports_oninitreport_keeps_the_refusal() {
    match run("NestedReportInitError") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

/// A row an Isolated subscriber wrote and that its failure rolled back still counts as a write of the run (`MemStore::writes`,
/// which a restored snapshot does not lower): main's refusal stays (review of the merge train, issue 8486).
#[test]
fn a_write_an_isolated_subscriber_rolled_back_keeps_the_refusal() {
    match run("IsolatedWriteRolledBackThenError") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("an error in a SaveAs of report"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

/// No layout of its own and a report extension that only adds a Word layout (corpus pull request 1579,
/// SaveAsTriggerErrors.al:764): with a column in a data item, as the probe's report, Pdf answers ReportNoLayout; with no
/// column the shape is not measured and keeps main's refusal.
#[test]
fn an_extensions_word_layout_answers_no_layout_only_for_a_report_with_a_column() {
    assumptions::clear_hits();
    let with = al_testkit::text(run("NoLayoutWithColumn"));
    assert!(with.starts_with("No|ReportNoLayout|"), "{with}");
    assert!(assumptions::take_hits().contains(&Assumption::SaveasPlatformErrorBeforeTriggers));
    match run("NoLayoutWithoutColumn") {
        Err(Signal::Unsupported(why)) => assert!(why.contains("not measured"), "{why}"),
        other => panic!("expected the refusal, got {other:?}"),
    }
}

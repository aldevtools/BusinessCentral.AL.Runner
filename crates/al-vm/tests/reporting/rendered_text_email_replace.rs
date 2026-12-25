//! The rgba replace of `Email Message Impl.` on rendered content (ADR-040 amendment 2026-11-12, P12; al-runner issue 6924):
//! which renders `rendered_text::DOTNET_ALLOWED` takes, from the rgba column of the save's row (al-vm `report_save`). The
//! stand-ins below make the calls `Email Message Impl.` makes: `ReplaceRgbaColorsWithRgb` (a `Regex.Replace` on a `DotNet`
//! variable that holds no object) and `SanitizeBody`. No .NET host runs here, so a call the guard lets through stops at the
//! host; the answer of the real `Regex.Replace` is checked in al-test-cli `suite/dotnet_sidecar.rs`.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::rendered_text::{self, RgbaReplace};
use al_builtins::value::Value;

use super::rendered_text::FIXTURE;

const REPLACE: &str = r#"
dotnet
{
    assembly("System.Text.RegularExpressions") { type("System.Text.RegularExpressions.Regex"; "Regex") { } }
    assembly("Microsoft.Dynamics.Nav.Ncl") { type("Microsoft.Dynamics.Nav.Runtime.AppHtmlSanitizer"; "AppHtmlSanitizer") { } }
}

// A stand-in of the platform's Tenant Report Layout Selection (Base Application's objects: `report_management_stand_in`).
table 2000000233 "Tenant Report Layout Selection"
{
    fields { field(1; "Report ID"; Integer) { } field(2; "Company Name"; Text[30]) { } field(3; "Layout Name"; Text[250]) { } }
    keys { key(PK; "Report ID", "Company Name") { } }
}

report 50981 "RE Text"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } column(Short; Short) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReText.docx'; } }
}

report 50982 "RE Label"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReLabel.docx'; } }
    labels { Tint = 'rgba(1,2,3,1)'; }
}

report 50983 "RE Legacy"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReLegacy.docx';
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } } }
}

report 50985 "RE Two"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } } dataitem(U; "RT Row") { column(Id2; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReTwo.docx'; } }
}

report 50986 "RE Extended"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReExtended.docx'; } }
}

reportextension 50987 "RE Ext" extends "RE Extended"
{
    dataset { add(T) { column(Short; Short) { } } }
}

table 2000000026 Integer { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { } } }

// A parent on a table of the app with no view and no trigger, and a child on Integer as corpus pull request 1717's report
// 91822 has them (reports/layouts-word-render/WrSaveAsNestedNoRows.al:382-408); here the parent's table holds a row.
report 50979 "RE Nested App Table"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset
    {
        dataitem(T; "RT Row")
        {
            column(Id; Id) { }
            dataitem(U; Integer) { DataItemTableView = where(Number = const(1)); column(N; Number) { } }
        }
    }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReNestedAppTable.docx'; } }
}

report 50988 "RE Nested"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset
    {
        dataitem(T; "RT Row")
        {
            column(Id; Id) { }
            dataitem(U; "RT Row") { DataItemLink = Id = field(Id); column(Id2; Id) { } }
        }
    }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReNested.docx'; } }
}

report 50989 "RE Ext Trigger Base"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RT Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'ReExtTrigger.docx'; } }
}

reportextension 50990 "RE Ext Trigger" extends "RE Ext Trigger Base"
{
    dataset { add(T) { column(Short; Short) { } } }
    trigger OnPreReport() begin end;
}

report 50996 "RE Legacy Nested"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReLegacyNested.docx';
    dataset
    {
        dataitem(T; "RT Row")
        {
            column(Id; Id) { }
            dataitem(U; "RT Row") { DataItemLink = Id = field(Id); column(Id2; Id) { } }
        }
    }
}

// A tree that states a property (`fact_report::stated_tree`): main refused its replace.
report 50997 "RE Stated"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReStated.docx';
    dataset
    {
        dataitem(T; "RT Row")
        {
            DataItemTableView = sorting(Id);
            column(Id; Id) { }
            dataitem(U; "RT Row") { DataItemLink = Id = field(Id); column(Id2; Id) { } }
            dataitem(V; Integer) { DataItemTableView = where(Number = const(1)); column(N; Number) { } }
        }
    }
}

// Trees with an item on a table with TableType = Temporary (corpus pull request 2722): below the top item, on the top item, and
// below it with a property that no report there states on such a table.
table 50976 "RE Temp Row"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

report 50975 "RE Temp Below"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReTempBelow.docx';
    dataset
    {
        dataitem(T; "RT Row")
        {
            column(Id; Id) { }
            dataitem(U; "RE Temp Row") { DataItemTableView = sorting(Id); UseTemporary = true; column(Id2; Id) { } }
            dataitem(V; Integer) { DataItemTableView = where(Number = const(1)); column(N; Number) { } }
        }
    }
}

report 50974 "RE Temp Top"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReTempTop.docx';
    dataset
    {
        dataitem(T; "RE Temp Row")
        {
            column(Id; Id) { }
            dataitem(U; "RT Row") { DataItemLink = Id = field(Id); column(Id2; Id) { } }
            dataitem(V; Integer) { DataItemTableView = where(Number = const(1)); column(N; Number) { } }
        }
    }
}

report 50973 "RE Temp Link Reference"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'ReTempLinkReference.docx';
    dataset
    {
        dataitem(T; "RT Row")
        {
            column(Id; Id) { }
            dataitem(U; "RE Temp Row") { DataItemLink = Id = field(Id); DataItemLinkReference = T; column(Id2; Id) { } }
            dataitem(V; Integer) { DataItemTableView = where(Number = const(1)); column(N; Number) { } }
        }
    }
}

codeunit 50984 "RE Tests"
{
    var
        PatternTok: Label 'rgba\((\d{1,3}),\s*(\d{1,3}),\s*(\d{1,3}),\s*1(\.0{0,2})?\)', Locked = true;
        ReplacementTok: Label 'rgb($1, $2, $3)', Locked = true;

    local procedure Body(ReportId: Integer; Short: Text[30]): Text
    var R: Record "RT Row"; Tmp: Record "RT Row" temporary; O: OutStream; I: InStream; T: Text;
    begin
        R.DeleteAll();
        R.Id := 1; R.Short := Short; R.Insert();
        Tmp.Data.CreateOutStream(O);
        Report.SaveAs(ReportId, '', ReportFormat::Html, O);
        Tmp.Data.CreateInStream(I);
        I.Read(T);
        exit(T);
    end;

    // Email Message Impl. ReplaceRgbaColorsWithRgb.
    local procedure ReplaceRgba(var Body: Text)
    var RgbaRegexPattern: DotNet Regex;
    begin
        Body := RgbaRegexPattern.Replace(Body, PatternTok, ReplacementTok);
    end;

    procedure PlainBody(): Text begin exit(Body(Report::"RE Text", 'plain')); end;
    procedure RgbaBody(): Text begin exit(Body(Report::"RE Text", 'x rgba(1,2,3,1)')); end;
    procedure LabelBody(): Text begin exit(Body(Report::"RE Label", '')); end;
    procedure LegacyBody(): Text begin exit(Body(Report::"RE Legacy", '')); end;
    procedure TwoItemsBody(): Text begin exit(Body(Report::"RE Two", '')); end;
    procedure ExtendedBody(): Text begin exit(Body(Report::"RE Extended", 'plain')); end;
    procedure NestedBody(): Text begin exit(Body(Report::"RE Nested", '')); end;
    procedure NestedAppTableBody(): Text begin exit(Body(Report::"RE Nested App Table", '')); end;
    procedure ExtTriggerBody(): Text begin exit(Body(Report::"RE Ext Trigger Base", 'plain')); end;
    procedure LegacyNestedBody(): Text begin exit(Body(Report::"RE Legacy Nested", '')); end;
    // The answer used: one of the two measured forms of a tree (`Body` saves as a statement without a RecordRef).
    procedure StatedBody(): Text
    var R: Record "RT Row"; Tmp: Record "RT Row" temporary; O: OutStream; I: InStream; T: Text; Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert();
        Tmp.Data.CreateOutStream(O);
        Ok := Report.SaveAs(Report::"RE Stated", '', ReportFormat::Html, O);
        Tmp.Data.CreateInStream(I);
        I.Read(T);
        exit(T);
    end;
    local procedure Used(ReportId: Integer): Text
    var R: Record "RT Row"; Tmp: Record "RT Row" temporary; O: OutStream; I: InStream; T: Text; Ok: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1; R.Insert();
        Tmp.Data.CreateOutStream(O);
        Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, O);
        Tmp.Data.CreateInStream(I);
        I.Read(T);
        exit(T);
    end;
    procedure ReplaceTempBelow(): Text var T: Text; begin T := Used(Report::"RE Temp Below"); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceTempTop(): Text var T: Text; begin T := Used(Report::"RE Temp Top"); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceTempLinkReference(): Text var T: Text; begin T := Used(Report::"RE Temp Link Reference"); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceStated(): Text var T: Text; begin T := StatedBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceNested(): Text var T: Text; begin T := NestedBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceNestedAppTable(): Text var T: Text; begin T := NestedAppTableBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceExtTrigger(): Text var T: Text; begin T := ExtTriggerBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceLegacyNested(): Text var T: Text; begin T := LegacyNestedBody(); ReplaceRgba(T); exit(Format(T <> '')); end;

    // A stored selection row that names the report's own Word layout: the save writes the placeholder, as before.
    procedure TenantRowBody(): Text
    var S: Record "Tenant Report Layout Selection";
    begin
        S."Report ID" := Report::"RE Text"; S."Layout Name" := 'WordOne'; S.Insert();
        exit(PlainBody());
    end;
    procedure BuiltinRowBody(): Text
    var S: Record "Report Layout Selection";
    begin
        S."Report ID" := Report::"RE Text"; S."Company Name" := CompanyName(); S.Type := S.Type::"Word (built-in)"; S.Insert();
        exit(PlainBody());
    end;
    procedure ReplaceTenantRow(): Text var T: Text; begin T := TenantRowBody(); ReplaceRgba(T); exit(Format(T <> '')); end;

    procedure ReplacePlain(): Text var T: Text; begin T := PlainBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceLegacy(): Text var T: Text; begin T := LegacyBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceTwoItems(): Text var T: Text; begin T := TwoItemsBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceExtended(): Text var T: Text; begin T := ExtendedBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    // A body that joins two renders of the measured shape (a signature report after the body report).
    procedure ReplaceTwoRenders(): Text var T: Text; begin T := PlainBody() + PlainBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceRgbaData(): Text var T: Text; begin T := RgbaBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceRgbaLabel(): Text var T: Text; begin T := LabelBody(); ReplaceRgba(T); exit(Format(T <> '')); end;
    procedure ReplaceOtherPattern(): Text
    var R: DotNet Regex; T: Text;
    begin
        T := PlainBody();
        exit(R.Replace(T, 'rgba', ReplacementTok));
    end;
    // Email Message Impl. SanitizeBody, without the constructor (no .NET host here): the call is refused for its argument first.
    procedure Sanitize(): Text
    var AppHTMLSanitizer: DotNet AppHtmlSanitizer;
    begin
        exit(AppHTMLSanitizer.SanitizeEmail(PlainBody()));
    end;
}
"#;

fn run(proc: &str) -> Result<Value, Signal> {
    super::report_management_stand_in::built(&format!("{FIXTURE}{REPLACE}")).run_in("RE Tests", proc)
}

#[track_caller]
fn facts(proc: &str) -> RgbaReplace {
    let body = match run(proc) {
        Ok(Value::Text(t)) => t.as_str().to_string(),
        other => panic!("{proc}: expected a text, got {other:?}"),
    };
    let marks = rendered_text::marks(&body).expect("whole marks");
    assert_eq!(marks.len(), 1, "{proc}");
    rendered_text::render(marks[0].0).expect("registered").rgba_replace
}

/// The reason a render is not measured, or a panic.
#[track_caller]
fn not_measured(proc: &str) -> String {
    match facts(proc) {
        RgbaReplace::NotMeasured(why) => why,
        RgbaReplace::Measured | RgbaReplace::Awaiting(_) => panic!("{proc}: measured"),
    }
}

#[track_caller]
fn refusal(proc: &str) -> String {
    match run(proc) {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("{proc}: expected a refusal, got {other:?}"),
    }
}

const USE: &str = "a use of the rendered content of report";

#[test]
fn rendered_text_email_replace_the_save_keeps_the_rgba_column_of_its_row() {
    // The measured base and the forms with one fact changed (corpus:"RX Tenant Layout Body Tests"/LegacyDefaultLayoutWord_EmailBody, corpus:"RX Tenant Layout Body Tests"/ParentChildDataItems_EmailBody, corpus:"RX Tenant Layout Body Tests"/ReportExtensionColumn_EmailBody).
    // A nested report whose parent reads a table of the app keeps the nested row's rgba column when the parent wrote a row
    // (the empty-parent value of the data items holds only for a run that wrote no row).
    for proc in [
        "PlainBody",
        "LegacyBody",
        "NestedBody",
        "ExtendedBody",
        "NestedAppTableBody",
    ] {
        assert_eq!(facts(proc), RgbaReplace::Measured, "{proc}");
    }
    for (proc, want) in [
        ("RgbaBody", "dataset holds rgba( yes (row: no)"),
        ("LabelBody", "dataset holds rgba( yes (row: no)"),
        // Two items side by side, and an extension with a trigger (only measured for SaveAs), are no measured form.
        ("TwoItemsBody", "data items two top-level (row: one)"),
        ("ExtTriggerBody", "one adding columns and an OnPreReport (row: none)"),
    ] {
        let why = not_measured(proc);
        assert!(why.contains(want), "{proc}: {why}");
    }
}

/// The forms measured with one fact changed pass the guard (corpus pull request 1371,
/// corpus:"RX Tenant Layout Body Tests"/LegacyDefaultLayoutWord_EmailBody, corpus:"RX Tenant Layout Body Tests"/ParentChildDataItems_EmailBody, corpus:"RX Tenant Layout Body Tests"/ReportExtensionColumn_EmailBody): the call stops at the .NET host this test has none
/// of, not at the rendered content, and marks the assumption.
#[test]
fn rendered_text_email_replace_takes_each_form_measured_alone() {
    for proc in [
        "ReplaceLegacy",
        "ReplaceNested",
        "ReplaceExtended",
        "ReplaceNestedAppTable",
    ] {
        assumptions::clear_hits();
        let why = refusal(proc);
        assert!(!why.contains(USE), "{proc}: {why}");
        assert!(
            assumptions::take_hits().contains(&Assumption::EmailBodyRgbaReplaceKeepsContent),
            "{proc}"
        );
    }
}

/// An item below the top one on a table with TableType = Temporary takes the replace of a tree that states properties and marks
/// its assumption (corpus pull request 2722). Such a top item, and a `DataItemLinkReference` on such a table, stay refused.
#[test]
fn rendered_text_email_replace_takes_a_temporary_table_below_the_top_item() {
    assumptions::clear_hits();
    let why = refusal("ReplaceTempBelow");
    assert!(!why.contains(USE), "{why}");
    assert!(assumptions::take_hits().contains(&Assumption::EmailBodyRgbaStatedProperties));
    for proc in ["ReplaceTempTop", "ReplaceTempLinkReference"] {
        let why = refusal(proc);
        // The top item on a temporary table holds no row, so the save itself refuses there.
        assert!(why.contains("data items another tree"), "{proc}: {why}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::EmailBodyRgbaStatedProperties),
            "{proc}"
        );
    }
}

/// One refusal reason per fact no cell measured, and one for two measured forms together; none marks the assumption.
#[test]
fn rendered_text_email_replace_refuses_each_unmeasured_report_shape() {
    assumptions::clear_hits();
    for (proc, want) in [
        ("ReplaceTwoItems", "data items two top-level (row: one)"),
        ("ReplaceExtTrigger", "one adding columns and an OnPreReport (row: none)"),
        // Two forms measured one at a time.
        ("ReplaceLegacyNested", "the nearest measured renders differ in: "),
        ("ReplaceTwoRenders", "the body joins 2 renders"),
    ] {
        let why = refusal(proc);
        assert!(why.contains(USE) && why.contains(want), "{proc}: {why}");
    }
    assert!(!assumptions::take_hits().contains(&Assumption::EmailBodyRgbaReplaceKeepsContent));
}

/// An Html saved while a stored selection row names the report, even its own Word layout, is not the measured render: which
/// layout BC renders behind a row is not measured. The refusal names the row.
#[test]
fn rendered_text_email_replace_a_render_behind_a_selection_row_is_not_measured() {
    for proc in ["TenantRowBody", "BuiltinRowBody"] {
        let why = not_measured(proc);
        assert!(
            why.contains("a selection row names the report yes (row: no)"),
            "{proc}: {why}"
        );
    }
    let why = refusal("ReplaceTenantRow");
    assert!(
        why.contains(USE) && why.contains("a selection row names the report yes (row: no)"),
        "{why}"
    );
}

#[test]
fn rendered_text_email_replace_takes_the_default_word_layout_and_marks_its_assumption() {
    assumptions::clear_hits();
    // The guard lets the call through: it stops at the .NET host this test has none of, not at the rendered content.
    let why = refusal("ReplacePlain");
    assert!(!why.contains(USE), "{why}");
    assert!(
        assumptions::take_hits().contains(&Assumption::EmailBodyRgbaReplaceKeepsContent),
        "{why}"
    );
}

#[test]
fn rendered_text_email_replace_refuses_a_dataset_that_holds_rgba() {
    assumptions::clear_hits();
    for proc in ["ReplaceRgbaData", "ReplaceRgbaLabel"] {
        let why = refusal(proc);
        assert!(
            why.contains(USE) && why.contains("dataset holds rgba( yes (row: no)"),
            "{proc}: {why}"
        );
    }
    assert!(!assumptions::take_hits().contains(&Assumption::EmailBodyRgbaReplaceKeepsContent));
}

#[test]
fn rendered_text_email_replace_another_pattern_and_the_sanitizer_stay_refused() {
    let why = refusal("ReplaceOtherPattern");
    assert!(
        why.contains(USE) && why.contains("System.Text.RegularExpressions.Regex.Replace given the value"),
        "{why}"
    );
    let why = refusal("Sanitize");
    assert!(
        why.contains(USE) && why.contains("SanitizeEmail given the value"),
        "{why}"
    );
}

/// A tree that states a measured property takes the replace under both assumptions; the save alone marks neither of the new one's
/// (corpus pull request 2653): an Html save of such a report that passes clean today stays clean.
#[test]
fn rendered_text_email_replace_a_stated_tree_marks_its_probe_at_the_replace_only() {
    let stated = Assumption::EmailBodyRgbaStatedProperties;
    assumptions::clear_hits();
    run("StatedBody").expect("the save");
    assert!(!assumptions::take_hits().contains(&stated));
    let why = refusal("ReplaceStated");
    assert!(!why.contains(USE), "{why}");
    let hits = assumptions::take_hits();
    assert!(
        hits.contains(&stated) && hits.contains(&Assumption::EmailBodyRgbaReplaceKeepsContent),
        "{hits:?}"
    );
}

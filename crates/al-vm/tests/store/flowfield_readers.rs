//! What `-min`, `-max`, `-lookup` and the upper limit of a FlowFilter answer each reader, and which readers and shapes stay
//! refused. The served shapes are pinned by corpus:"FFM Ops Tests", corpus:"FFM MinMax Tests" and corpus:"FFM Lookup Tests";
//! the refusals have no corpus case.

use al_builtins::native::Signal;
use al_testkit::text;

const TABLES: &str = r#"
enum 69970 "FR State" { Extensible = true; value(0; Open) { } value(1; Closed) { } value(2; Held) { } }
table 69970 "FR Line"
{
    fields { field(1; Id; Integer) { } field(2; Owner; Code[10]) { } field(3; Amt; Decimal) { } field(4; Qty; Integer) { } field(5; Day; Date) { } field(6; State; Enum "FR State") { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69971 "FR Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; DateF; Date) { FieldClass = FlowFilter; }
        field(3; StateF; Enum "FR State") { FieldClass = FlowFilter; }
        field(10; NMin; Decimal) { FieldClass = FlowField; CalcFormula = -min("FR Line".Amt where(Owner = field("Code"))); }
        field(11; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("FR Line".Amt where(Owner = field("Code"))); }
        field(12; UpTo; Decimal) { FieldClass = FlowField; CalcFormula = sum("FR Line".Amt where(Day = field(upperlimit(filter(DateF))))); }
        field(13; Days; Integer) { FieldClass = FlowField; CalcFormula = count("FR Line" where(Qty = field(filter(DateF)))); }
        field(14; States; Integer) { FieldClass = FlowField; CalcFormula = count("FR Line" where(State = field(upperlimit(StateF)))); }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}
"#;

/// Runs `body` after two headers and three lines: H1 has 10.5 (1 Jan) and 3 (1 Feb), H2 has 7 (1 Mar).
fn run(body: &str) -> Result<al_builtins::value::Value, Signal> {
    run_with("", body)
}

/// [`run`] with the object `more` in the app.
fn run_with(more: &str, body: &str) -> Result<al_builtins::value::Value, Signal> {
    let src = format!(
        r#"{TABLES}
{more}
codeunit 69972 T
{{
    local procedure AddLine(Id: Integer; Owner: Code[10]; Amt: Decimal; Day: Date)
    var L: Record "FR Line";
    begin
        L.Id := Id; L.Owner := Owner; L.Amt := Amt; L.Qty := Id; L.Day := Day; L.State := L.State::Closed; L.Insert();
    end;

    procedure F() R: Text
    var H: Record "FR Head"; T: Record "FR Head" temporary; L: Record "FR Line"; RR: RecordRef; FR: FieldRef;
    begin
        AddLine(1, 'H1', 10.5, 20260101D); AddLine(2, 'H1', 3, 20260201D); AddLine(3, 'H2', 7, 20260301D);
        H."Code" := 'H1'; H.Insert(); H."Code" := 'H2'; H.Insert(); H.Get('H1');
        {body}
    end;
}}
"#
    );
    al_testkit::run_in(&src, "T", "F")
}

#[track_caller]
fn refused(body: &str, why: &str) {
    match run(body) {
        Err(Signal::Unsupported(m)) => assert!(m.contains(why), "{body}: {m}"),
        other => panic!("{body}: expected a refusal, got {other:?}"),
    }
}

// corpus:"FFM Ops Tests"/FlowFieldFilter_SetRangeSetFilter_Group3, corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder:
// CalcFields shows 10.5, and the filter and the key compare -10.5. The walk keeps its place when CalcFields writes the buffer.
#[test]
fn a_signed_lookup_shows_the_plain_value_and_compares_the_signed_one() {
    assert_eq!(
        text(run(
            "H.CalcFields(NMin, NLook); exit(Format(H.NMin) + ' ' + Format(H.NLook));"
        )),
        "-3 10.5"
    );
    assert_eq!(text(run("H.SetFilter(NLook, '<-10'); exit(Format(H.Count()));")), "1");
    assert_eq!(
        text(run(
            "H.SetCurrentKey(NLook); H.FindSet(); repeat H.CalcFields(NLook); R += H.\"Code\" + Format(H.NLook) + ' '; until H.Next() = 0;"
        )),
        "H110.5 H27 "
    );
}

#[test]
fn a_sign_refuses_every_reader_no_test_measures() {
    let sign = "a sign on min, max or lookup";
    refused("H.SetFilter(NMin, '<-1'); exit(Format(H.Count()));", sign);
    refused("H.SetCurrentKey(NMin); H.FindSet();", sign);
    refused("H.SetFilter(NLook, '<-1'); H.FindFirst();", sign);
    refused("H.SetCurrentKey(NLook); H.FindFirst();", sign);
    refused("RR.GetTable(H); FR := RR.Field(11); FR.CalcField();", sign);
    refused("T.\"Code\" := 'H1'; T.Insert(); T.CalcFields(NLook);", sign);
    refused(
        "T.\"Code\" := 'H1'; T.Insert(); T.SetFilter(NLook, '<-1'); exit(Format(T.Count()));",
        sign,
    );
}

#[test]
fn a_row_read_in_the_order_of_a_signed_lookup_refuses_its_unread_value_and_a_lost_place() {
    refused(
        "H.SetCurrentKey(NLook); H.FindSet(); exit(Format(H.NLook));",
        "before CalcFields",
    );
    refused(
        "H.SetCurrentKey(NLook); H.FindSet(); H.\"Code\" := 'ZZ'; exit(Format(H.Next()));",
        "from a place that is not measured",
    );
    for lost in [
        "H.Next(); H.Next(-1);",
        "H.Init(); H.Next();",
        "H.Ascending(false); H.Next();",
        "SelectLatestVersion(Database::\"FR Head\"); H.Next();",
    ] {
        refused(
            &format!("H.SetCurrentKey(NLook); H.FindSet(); {lost}"),
            "from a place that is not measured",
        );
    }
}

#[test]
fn the_upper_limit_of_filter_refuses_what_is_not_a_range_of_two_dates() {
    let why = "field(upperlimit(filter()))";
    assert_eq!(
        text(run(
            "H.SetRange(DateF, 20260115D, 20260215D); H.CalcFields(UpTo); exit(Format(H.UpTo));"
        )),
        "13.5"
    );
    refused("H.SetRange(DateF, 20260115D); H.CalcFields(UpTo);", why);
    refused("H.SetRange(DateF, 0D, 20260115D); H.CalcFields(UpTo);", why);
    refused("H.SetFilter(DateF, '>%1', 20260115D); H.CalcFields(UpTo);", why);
    refused("H.SetFilter(UpTo, '>1'); exit(Format(H.Count()));", why);
    refused(
        "H.Validate(UpTo, 5);",
        "Validate on a FlowField with field(upperlimit(filter()))",
    );
}

// A Date filter form BC was not measured with stays refused; the measured ones are cases of the assumption
// `date-flow-filter-over-integer`.
#[test]
fn a_date_filter_over_an_integer_field_refuses_an_unmeasured_form() {
    refused(
        "H.SetFilter(DateF, '>=%1', 20260115D); H.CalcFields(Days);",
        "a Date FlowFilter whose filter form is not pinned",
    );
}

// corpus:"FFM CountExist Tests"/FlowFieldCount_WhereUpperLimit_UnsetAndSet `ulenum.set`: no error for the last two members. The
// members an enum extension adds count: `Closed|Held` of an Enum that goes on is not the pinned list.
#[test]
fn the_upper_limit_of_the_last_two_enum_members_is_the_last_one() {
    let set =
        "H.SetFilter(StateF, '%1|%2', H.StateF::Closed, H.StateF::Held); H.CalcFields(States); exit(Format(H.States));";
    assert_eq!(text(run(set)), "3");
    let extended = r#"enumextension 69973 "FR More" extends "FR State" { value(3; Gone) { } }"#;
    match run_with(extended, set) {
        Err(Signal::Error(e)) => assert_eq!(e.code, "DB:NotIntervalFilter"),
        other => panic!("{other:?}"),
    }
    let last =
        "H.SetFilter(StateF, '%1|%2', H.StateF::Held, H.StateF::Gone); H.CalcFields(States); exit(Format(H.States));";
    assert_eq!(text(run_with(extended, last)), "3");
}

// corpus:"FFM Ops Tests"/SetAutoCalcFields_EveryKind_GetFindSetNext `get.more`: a -lookup after Get. No test measures another signed
// formula, another read or another new shape under SetAutoCalcFields.
#[test]
fn set_auto_calc_fields_serves_a_signed_lookup_on_get_only() {
    let sign = "a sign on min, max or lookup";
    assert_eq!(
        text(run("H.SetAutoCalcFields(NLook); H.Get('H1'); exit(Format(H.NLook));")),
        "10.5"
    );
    for read in [
        "H.FindFirst();",
        "H.FindSet();",
        "H.Find('=');",
        "H.FindSet(); H.Next();",
    ] {
        refused(&format!("H.SetAutoCalcFields(NLook); {read}"), sign);
    }
    refused("H.SetAutoCalcFields(NMin); H.Get('H1');", sign);
    refused("H.SetCurrentKey(NLook); H.SetAutoCalcFields(NLook); H.FindSet();", sign);
    refused("RR.GetTable(H); RR.SetAutoCalcFields(11); RR.FindFirst();", sign);
    refused("H.SetAutoCalcFields(UpTo); H.Get('H1');", "field(upperlimit(filter()))");
    refused(
        "H.SetRange(DateF, 20260115D, 20260215D); H.SetAutoCalcFields(Days); H.Get('H1');",
        "a flow filter of another type",
    );
}

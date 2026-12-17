//! The field a statement assigned, beside the value of the captured record (ADR-030, amendment 2026-12-13): which
//! statements name one, and that its value is the one the field has after the statement.

use super::capture::{BOTH, VALUES, run};
use al_vm::{CaptureConfig, Rendered, ValueRecord};

/// The table, the enum and the helpers the statements below use. `Amount` doubles itself in its OnValidate, `Qty` changes
/// `Note`, `Doubt` raises, `Reread` reads the row again without the field.
const OBJECTS: &str = r#"
enum 50100 "AF Shade" { value(0; Light) { Caption = 'Bright'; } value(1; Dark) { Caption = 'Gloomy'; } }
table 50100 "AF Row"
{
    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Amount; Decimal) { trigger OnValidate() begin Amount := Amount * 2; end; }
        field(4; Note; Text[50]) { }
        field(5; Kind; Option) { OptionMembers = None,Big; OptionCaption = 'Nothing,Large'; }
        field(6; Shade; Enum "AF Shade") { }
        field(7; Due; Date) { }
        field(8; Mark; Guid) { }
        field(9; Doc; Blob) { }
        field(10; Face; Media) { }
        field(11; Faces; MediaSet) { }
        field(12; Qty; Integer) { trigger OnValidate() begin Note := 'from qty'; end; }
        field(13; Total; Decimal) { FieldClass = FlowField; CalcFormula = sum("AF Row".Qty); }
        field(14; "Due Filter"; Date) { FieldClass = FlowFilter; }
        field(15; Doubt; Integer) { trigger OnValidate() begin Error('no'); end; }
        field(16; Done; Boolean) { }
        field(17; Term; DateFormula) { }
        field(18; Source; RecordId) { }
        field(19; Price; Decimal) { }
        field(20; Reread; Integer)
        {
            trigger OnValidate() begin SetLoadFields(Note); Get("Doc No.", "Line No."); end;
        }
        field(21; Plain; Code[10]) { }
    }
    keys { key(PK; "Doc No.", "Line No.") { } }
    trigger OnInsert() begin Rec.Note := 'inserted'; end;
}
tableextension 50101 "AF Row Ext" extends "AF Row" { fields { field(50150; Extra; Integer) { } } }
"#;

/// Runs `body` as an OnRun with `vars` and `members` (procedures) and gives its value records.
fn records(vars: &str, body: &str, members: &str, cfg: CaptureConfig) -> Vec<ValueRecord> {
    let r = run(
        &format!("{OBJECTS}\ncodeunit 50100 X {{ {members} trigger OnRun() var {vars} begin {body} end; }}"),
        cfg,
    );
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    r.captured.unwrap().captured.values
}

type Seen = (String, Rendered, Option<(i32, String, Rendered)>);

fn seen(records: &[ValueRecord]) -> Vec<Seen> {
    records
        .iter()
        .map(|v| {
            let field = v.field.as_ref().map(|f| (f.id, f.name.clone(), f.value.clone()));
            (v.variable.clone(), v.value.clone(), field)
        })
        .collect()
}

/// The fields of the records of `R`, one per record, for `body` with only `R` declared.
fn fields(body: &str) -> Vec<Option<(i32, String, Rendered)>> {
    seen(&records("R: Record \"AF Row\";", body, "", VALUES))
        .into_iter()
        .map(|(_, _, f)| f)
        .collect()
}

fn text(t: &str) -> Rendered {
    Rendered::Text(t.into())
}

fn num(n: &str) -> Rendered {
    Rendered::Num(n.into())
}

fn field(id: i32, name: &str, value: Rendered) -> Option<(i32, String, Rendered)> {
    Some((id, name.into(), value))
}

#[test]
fn an_assignment_names_its_field_and_the_value_of_the_record_stays() {
    let s = seen(&records(
        "R: Record \"AF Row\"; N: Integer;",
        "R.\"Doc No.\" := 'h2'; R.\"Line No.\" := 2; R.Price := 20; N := 1;",
        "",
        VALUES,
    ));
    assert_eq!(
        s,
        vec![
            ("R".into(), text("H2, 0"), field(1, "Doc No.", text("H2"))),
            ("R".into(), text("H2, 2"), field(2, "Line No.", Rendered::Int(2))),
            ("R".into(), text("H2, 2"), field(19, "Price", num("20"))),
            ("N".into(), Rendered::Int(1), None),
        ]
    );
}

#[test]
fn each_field_type_is_rendered_as_a_captured_value_is() {
    let got = fields(
        "R.Note := ''; R.Note := 'a'; R.Kind := R.Kind::Big; R.Shade := R.Shade::Dark; R.Due := 20260131D;
         R.Mark := '{11111111-2222-3333-4444-555555555555}'; R.Done := true; Evaluate(R.Term, '<1D>'); R.Term := R.Term;
         R.Source := R.RecordId();",
    );
    let shade = seen(&records(
        "S: Enum \"AF Shade\"; K: Option None,Big;",
        "S := S::Dark; K := K::Big;",
        "",
        VALUES,
    ));
    assert_eq!(
        got,
        vec![
            field(4, "Note", text("")),
            field(4, "Note", text("a")),
            field(5, "Kind", text("Big")),
            field(6, "Shade", shade[0].1.clone()),
            field(7, "Due", text("2026-01-31")),
            field(8, "Mark", text("{11111111-2222-3333-4444-555555555555}")),
            field(16, "Done", Rendered::Bool(true)),
            // Evaluate writes through a var argument: no assignment.
            None,
            field(17, "Term", text("<1D>")),
            field(
                18,
                "Source",
                Rendered::Unrendered("a library value is not rendered yet".into())
            ),
        ]
    );
}

#[test]
fn validate_gives_what_on_validate_left_and_only_the_validated_field() {
    let got = fields(
        "R.Validate(Amount, 5); R.Validate(Amount); R.Validate(Qty, 3); R.Validate(R.Price, 1.5);
         R.Validate(Plain, 'ab');",
    );
    assert_eq!(
        got,
        vec![
            field(3, "Amount", num("10")),
            field(3, "Amount", num("20")),
            field(12, "Qty", Rendered::Int(3)),
            field(19, "Price", num("1.5")),
            field(21, "Plain", text("AB")),
        ]
    );
    // A Variant argument goes through a method of its own.
    let s = seen(&records(
        "R: Record \"AF Row\"; V: Variant;",
        "V := 4; R.Validate(Amount, V);",
        "",
        VALUES,
    ));
    assert_eq!(s.last().unwrap().2, field(3, "Amount", num("8")));
}

#[test]
fn compound_assignments_give_the_result() {
    assert_eq!(
        fields("R.Price := 8; R.Price += 4; R.Price -= 2; R.Price *= 3; R.Price /= 4; R.Note += 'x'; R.Note += 'y';"),
        vec![
            field(19, "Price", num("8")),
            field(19, "Price", num("12")),
            field(19, "Price", num("10")),
            field(19, "Price", num("30")),
            field(19, "Price", num("7.5")),
            field(4, "Note", text("x")),
            field(4, "Note", text("xy")),
        ]
    );
}

#[test]
fn a_character_of_a_text_field_gives_the_whole_field() {
    assert_eq!(
        fields("R.Note := 'abc'; R.Note[2] := 'X';"),
        vec![field(4, "Note", text("abc")), field(4, "Note", text("aXc"))]
    );
}

#[test]
fn a_method_called_on_the_record_names_no_field() {
    let got = fields(
        "R.Init(); R.Insert(true); R.Modify(false); R.SetRange(Price, 1, 2); R.SetLoadFields(Price); R.Reset();
         R.Find(); R.Delete(false);",
    );
    assert!(!got.is_empty() && got.iter().all(Option::is_none), "{got:?}");
}

#[test]
fn a_whole_record_and_a_var_argument_name_no_field() {
    let s = seen(&records(
        "R: Record \"AF Row\"; Q: Record \"AF Row\";",
        "Q.Price := 3; R := Q; R.TransferFields(Q); Fill(R.Price); Clear(R.Price); Clear(R);",
        "local procedure Fill(var P: Decimal) begin P := 9; end;",
        VALUES,
    ));
    let named: Vec<&Seen> = s.iter().filter(|v| v.2.is_some()).collect();
    assert_eq!(named.len(), 1, "{s:?}");
    assert_eq!(named[0].0, "Q");
    assert!(s.iter().filter(|v| v.0 == "R").count() >= 5, "{s:?}");
}

/// A `for` over a field writes it, but is no assignment statement: the record of each pass is the loop's, as before.
#[test]
fn a_field_as_the_variable_of_a_for_names_no_field() {
    assert_eq!(fields("for R.Qty := 1 to 2 do ;"), vec![None, None]);
}

#[test]
fn a_field_ref_assignment_names_no_field() {
    let s = seen(&records(
        "R: Record \"AF Row\"; RR: RecordRef; FR: FieldRef;",
        "RR.GetTable(R); FR := RR.Field(19); FR.Value := 5; RR.Field(19).Value := 6; FR.Validate(7); RR.SetTable(R);",
        "",
        VALUES,
    ));
    assert!(!s.is_empty() && s.iter().all(|v| v.2.is_none()), "{s:?}");
}

#[test]
fn an_array_of_records_names_no_field() {
    let s = seen(&records(
        "R: array[2] of Record \"AF Row\"; I: Integer;",
        "I := 2; R[1].Price := 5; R[I].Price += 1; R[I].Validate(Amount, 2);",
        "",
        VALUES,
    ));
    assert_eq!(s.iter().filter(|v| v.0 == "R").count(), 3, "{s:?}");
    assert!(s.iter().all(|v| v.2.is_none()), "{s:?}");
}

#[test]
fn a_temporary_record_a_parameter_and_a_with_block_name_the_field() {
    let s = records(
        "T: Record \"AF Row\" temporary; R: Record \"AF Row\";",
        "T.Price := 1; ByVar(R); ByValue(R); with T do Price := 4;",
        "local procedure ByVar(var P: Record \"AF Row\") begin P.Price := 2; end;
         local procedure ByValue(P: Record \"AF Row\") begin P.Price := 3; end;",
        VALUES,
    );
    let got: Vec<(String, String, Option<Rendered>)> = s
        .iter()
        .map(|v| {
            let field = v.field.as_ref().map(|f| f.value.clone());
            (v.scope.clone(), v.variable.clone(), field)
        })
        .collect();
    assert_eq!(
        got,
        vec![
            ("OnRun".into(), "T".into(), Some(num("1"))),
            ("ByVar".into(), "P".into(), Some(num("2"))),
            // The call hands the record to a `var` parameter: a record for the caller, with no field.
            ("OnRun".into(), "R".into(), None),
            ("ByValue".into(), "P".into(), Some(num("3"))),
            ("OnRun".into(), "T".into(), Some(num("4"))),
        ]
    );
}

/// Globals, `Rec` and `xRec` are no locals: a trigger that assigns them makes no record, as before.
#[test]
fn a_global_record_and_the_rec_of_a_trigger_have_no_record() {
    let r = run(
        &format!(
            "{OBJECTS}\ncodeunit 50100 X {{ trigger OnRun() begin G.Price := 1; G.Validate(Amount, 5); end; var G: Record \"AF Row\"; }}"
        ),
        VALUES,
    );
    assert!(matches!(r.outcome, al_testrun::Outcome::Pass), "{:?}", r.outcome);
    assert_eq!(r.captured.unwrap().captured.values, vec![]);
}

#[test]
fn blob_media_and_media_set_fields_give_a_marker() {
    let s = seen(&records(
        "R: Record \"AF Row\"; Q: Record \"AF Row\"; O: OutStream;",
        "Q.Doc.CreateOutStream(O); O.WriteText('secret'); R.Doc := Q.Doc; R.Face := Q.Face; R.Faces := Q.Faces;",
        "",
        VALUES,
    ));
    let got: Vec<_> = s.into_iter().filter(|v| v.0 == "R").map(|v| v.2).collect();
    let marker = |t: &str| Rendered::Unrendered(format!("the content of a {t} field is not captured"));
    assert_eq!(
        got,
        vec![
            field(9, "Doc", marker("Blob")),
            field(10, "Face", marker("Media")),
            field(11, "Faces", marker("MediaSet")),
        ]
    );
}

/// The number is the one `FieldNo` gives, of a field of a table extension and of a system field too.
#[test]
fn an_extension_field_and_a_system_field_have_the_number_al_code_sees() {
    let got = seen(&records(
        "R: Record \"AF Row\"; N: Integer;",
        "R.Extra := 4; R.Validate(Extra, 5); R.SystemId := '{11111111-2222-3333-4444-555555555555}'; N := R.FieldNo(SystemId);",
        "",
        VALUES,
    ));
    let id = "{11111111-2222-3333-4444-555555555555}";
    assert_eq!(got[0].2, field(50150, "Extra", Rendered::Int(4)));
    assert_eq!(got[1].2, field(50150, "Extra", Rendered::Int(5)));
    assert_eq!(got[2].2, field(2_000_000_000, "SystemId", text(id)));
    assert_eq!(got[3].1, Rendered::Int(2_000_000_000));
}

#[test]
fn a_flow_field_and_a_flow_filter_give_what_the_record_holds() {
    assert_eq!(
        fields("R.Total := 7; R.\"Due Filter\" := 20260201D;"),
        vec![
            field(13, "Total", num("7")),
            field(14, "Due Filter", text("2026-02-01")),
        ]
    );
}

#[test]
fn an_assignment_that_raises_has_no_record() {
    let s = seen(&records(
        "R: Record \"AF Row\"; Z: Decimal; Ok: Boolean;",
        "asserterror R.Validate(Doubt, 1); asserterror R.Price := 1 / Z; Ok := TryIt(R);",
        "[TryFunction] local procedure TryIt(var P: Record \"AF Row\") begin P.Price := 6; P.Validate(Doubt, 2); end;",
        VALUES,
    ));
    // Only the assignment in the TryFunction that went through.
    let named: Vec<&Seen> = s.iter().filter(|v| v.2.is_some()).collect();
    assert_eq!(named.len(), 1, "{s:?}");
    assert_eq!((named[0].0.as_str(), &named[0].2), ("P", &field(19, "Price", num("6"))));
}

/// The value is the one after the statement, also when its right side writes the record: the field is the assigned one.
#[test]
fn a_right_side_that_writes_the_record_leaves_the_assigned_field() {
    let s = seen(&records(
        "R: Record \"AF Row\"; Q: Record \"AF Row\";",
        "R.Price := Other(R, Q);",
        "local procedure Other(var P: Record \"AF Row\"; var O: Record \"AF Row\"): Decimal begin P.\"Line No.\" := 8; O.\"Line No.\" := 9; exit(5); end;",
        VALUES,
    ));
    assert_eq!(
        s[s.len() - 2..],
        [
            ("R".into(), text(", 8"), field(19, "Price", num("5"))),
            // `Q` changed in the same statement, which assigned no field of it.
            ("Q".into(), text(", 9"), None),
        ]
    );
}

#[test]
fn a_loop_gives_the_value_of_each_pass() {
    let s = records(
        "R: Record \"AF Row\"; I: Integer;",
        "for I := 1 to 2 do begin R.Price := I * 10; if I mod 2 = 0 then R.Plain := 'EVEN' else R.Plain := 'ODD'; end;",
        "",
        BOTH,
    );
    let got: Vec<(Option<u32>, Option<Rendered>)> = s
        .iter()
        .filter(|v| v.variable == "R")
        .map(|v| (v.iteration, v.field.as_ref().map(|f| f.value.clone())))
        .collect();
    assert_eq!(
        got,
        vec![
            (Some(1), Some(num("10"))),
            (Some(1), Some(text("ODD"))),
            (Some(2), Some(num("20"))),
            (Some(2), Some(text("EVEN"))),
        ]
    );
}

/// A field the record does not hold (SetLoadFields, and a Get in the OnValidate) has no value to show: a read would load
/// it from the row. Once assigned, it has one.
#[test]
fn a_field_that_is_not_loaded_is_left_out() {
    let s = records(
        "R: Record \"AF Row\";",
        "R.\"Doc No.\" := 'A'; R.Reread := 5; R.Insert(false);
         R.SetLoadFields(Note); R.Get('A', 0); R.Validate(Reread, 7); R.Price := 3;",
        "",
        VALUES,
    );
    let got = seen(&s);
    assert_eq!(got[got.len() - 2].2, None, "{got:?}");
    assert_eq!(got[got.len() - 1].2, field(19, "Price", num("3")), "{got:?}");
}

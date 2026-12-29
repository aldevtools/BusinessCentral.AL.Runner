//! `Format` of a Decimal field, a FieldRef and a variable with a format string under a report format region: the places come
//! from the field, the separators from the region (al-runner issue 12400; corpus PR 3028, codeunit LT Decimal Field Fmt Region).

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::workspace::AppSource;
use al_version::{BcVersion, Target};
use al_vm::{Engine, Session};

const SRC: &str = r#"
table 87396 "FR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D22; Decimal) { DecimalPlaces = 2 : 2; }
        field(3; D05; Decimal) { DecimalPlaces = 0 : 5; }
        field(4; AFX; Decimal) { AutoFormatType = 10; AutoFormatExpression = '<Precision,3:3><Standard Format,0>'; }
        field(5; AF2; Decimal) { AutoFormatType = 2; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 87397 "FR State"
{
    SingleInstance = true;
    var
        D: Decimal;
        Spec: Text;
        Region: Text;
        Source: Integer;
        Out: Text;

    procedure Put(NewD: Decimal; NewSpec: Text; NewRegion: Text; NewSource: Integer)
    begin
        D := NewD;
        Spec := NewSpec;
        Region := NewRegion;
        Source := NewSource;
    end;

    procedure GetRegion(): Text
    begin
        exit(Region);
    end;

    procedure Run()
    var
        Row: Record "FR Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Row.D22 := D;
        Row.D05 := D;
        Row.AFX := D;
        Row.AF2 := D;
        RecRef.GetTable(Row);
        FRef := RecRef.Field(2);
        case Source of
            1:
                Out := Format(Row.D22, 0, Spec);
            2:
                Out := Format(Row.D05, 0, Spec);
            3:
                Out := Format(Row.AFX, 0, Spec);
            4:
                Out := Format(FRef, 0, Spec);
            5:
                Out := Format(D, 0, Spec);
            6:
                Out := Format(Row.AF2, 0, Spec);
        end;
    end;

    procedure Get(): Text
    begin
        exit(Out);
    end;
}
report 87398 "FR Region"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        State: Codeunit "FR State";
    begin
        if State.GetRegion() <> '' then
            CurrReport.FormatRegion := State.GetRegion();
        State.Run();
    end;
}
codeunit 87399 C
{
    procedure Go(D: Decimal; Spec: Text; Region: Text; Source: Integer): Text
    var
        State: Codeunit "FR State";
    begin
        State.Put(D, Spec, Region, Source);
        Report.Run(Report::"FR Region", false);
        exit(State.Get());
    end;
}
"#;

const D22: i32 = 1;
const D05: i32 = 2;
const AFX: i32 = 3;
const FIELDREF: i32 = 4;
const VARIABLE: i32 = 5;
const AF2: i32 = 6;

/// `Format` of `d` from `source` in a report with the format region `region` (empty: none).
fn go(d: &str, spec: &str, region: &str, source: i32) -> Result<String, Signal> {
    let target = Target::for_bc(BcVersion::parse("28.0").unwrap());
    let apps = vec![AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".into(), SRC.into())],
    }];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let mut s = Session::new(Engine::with_target(l.program, blocked, Some(target)));
    let inst = s.instance(oi);
    let args = vec![
        Value::Decimal(d.parse().unwrap()),
        Value::Text(spec.into()),
        Value::Text(region.into()),
        Value::Integer(source),
    ];
    s.call(oi, 0, inst, args).map(|(v, _)| match v {
        Value::Text(t) => t.to_string(),
        other => panic!("{d} {spec}: {other:?}"),
    })
}

/// Rows `(string, region, source, text of 1234.5678912)`.
fn check(rows: &[(&str, &str, i32, &str)]) {
    let mut wrong = vec![];
    for (spec, region, source, want) in rows {
        let got = go("1234.5678912", spec, region, *source);
        if !matches!(&got, Ok(t) if t == want) {
            wrong.push(format!("{spec} {region} {source}: want {want:?}, got {got:?}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// `<Comma,.>` names the default point, which the region replaces; any other named point stays.
#[test]
fn a_named_point_under_a_region() {
    let point = "<Integer><Comma,.><Decimals>";
    let bang = "<Sign><Integer Thousand><Decimals><Comma,!>";
    check(&[
        (point, "", D22, "1234.57"),
        (point, "de-DE", D22, "1234,57"),
        (point, "de-DE", FIELDREF, "1234,5678912"),
        (point, "fr-CH", AFX, "1234,568"),
        (point, "fr-CH", VARIABLE, "1234,5678912"),
        (bang, "de-DE", D22, "1.234!57"),
        (bang, "fr-CH", D05, "1\u{a0}234!56789"),
        (bang, "fr-CH", FIELDREF, "1\u{a0}234!5678912"),
    ]);
}

/// A `<1000Character,x>` before `<Integer Thousand>` changes nothing, with `.` and with a blank.
#[test]
fn a_character_before_the_grouped_integer_under_a_region() {
    let dot = "<1000Character,.><Integer Thousand><Decimals>";
    let blank = "<1000Character, ><Integer Thousand><Decimals>";
    check(&[
        (dot, "de-DE", FIELDREF, "1.234,5678912"),
        (dot, "fr-CH", FIELDREF, "1\u{a0}234,5678912"),
        (dot, "de-DE", D22, "1.234,57"),
        (blank, "", FIELDREF, "1,234.5678912"),
        (blank, "", D22, "1,234.57"),
        (blank, "de-DE", FIELDREF, "1.234,5678912"),
        (blank, "en-US", VARIABLE, "1,234.5678912"),
        (blank, "fr-CH", AFX, "1\u{a0}234,568"),
    ]);
}

/// The digit codes under fr-CH; literal text of the string keeps its characters.
#[test]
fn digit_codes_under_a_region() {
    check(&[
        ("<precision,0:3><Integer><Decimals>", "fr-CH", FIELDREF, "1234,568"),
        ("<precision,0:3><Integer><Decimals>", "de-DE", D22, "1234,568"),
        ("<Precision,0:3><Integer><Decimals>", "fr-CH", FIELDREF, "1234,568"),
        ("<Integer><Decimals>", "fr-CH", FIELDREF, "1234,5678912"),
        (
            "<Sign><Integer Thousand><Decimals>",
            "fr-CH",
            FIELDREF,
            "1\u{a0}234,5678912",
        ),
        ("<Integer Thousand><Decimals,3>", "fr-CH", FIELDREF, "1\u{a0}234***"),
        ("<Integer>.<Decimals>", "fr-CH", FIELDREF, "1234.,5678912"),
        ("<Decimals>", "fr-CH", FIELDREF, ",5678912"),
        ("<Integer><Decimals>", "fr-CH", D22, "1234,57"),
    ]);
}

/// `<Standard Format,N>`: 0, 1, 3 and 4 take the region's separators, 2 and 9 do not.
#[test]
fn standard_formats_under_a_region() {
    check(&[
        ("<Standard Format,0>", "de-DE", D22, "1.234,57"),
        ("<Standard Format,1>", "fr-CH", D05, "1234,56789"),
        ("<standard format,2>", "de-DE", FIELDREF, "1234.5678912"),
        ("<Standard Format,3>", "fr-CH", D22, "1\u{a0}234,57 "),
        ("<Standard Format,4>", "de-DE", VARIABLE, "1234,5678912 "),
        ("<Standard Format,9>", "de-DE", AFX, "1234.568"),
        ("<Standard Format,0> EUR", "de-DE", D22, "1.234,57 EUR"),
    ]);
}

/// Not served: a number behind `<Sign>` in standard format 2, which BC writes as a control character, and the new strings
/// under a region that nobody measured.
#[test]
fn strings_that_stay_refused() {
    for (spec, region, source) in [
        ("<Sign><Standard Format,2>", "", D22),
        ("<Sign><Standard Format,2>", "", FIELDREF),
        ("<Integer><Comma,.><Decimals>", "sv-FI", D22),
        ("<Integer><Decimals>", "sv-FI", FIELDREF),
        ("<Integer><Comma,.><Decimals>", "da-DK", FIELDREF),
        ("<Sign><Standard Format,2>", "de-DE", VARIABLE),
        ("<Sign><Standard Format,2>", "fr-CH", VARIABLE),
        ("<Standard Format,2>", "de-DE", AF2),
        ("<Standard Format,2>", "fr-CH", AF2),
    ] {
        let got = go("1234.5678912", spec, region, source);
        assert!(matches!(got, Err(Signal::Unsupported(_))), "{spec} {region}: {got:?}");
    }
}

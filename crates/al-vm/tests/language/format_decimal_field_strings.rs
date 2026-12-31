//! `Format(Rec.Field, 0, '<format string>')` of a Decimal field that declares its places (DecimalPlaces or an AutoFormatType)
//! with format strings other than `<Precision,..>` and `<Standard Format,2>` (al-runner issue 5737; corpus
//! corpus:"LT AT Precision Std Format 2"/RO_IntegerOfDecimalPlacesField_Repro, corpus:"LT AT Precision Std Format 2"/RoQsRow, corpus:"LT AT Precision Std Format 2"/RoRoRow, corpus:"LT AT Precision Std Format 2"/RoQsValues, corpus:"LT AT Precision Std Format 2"/RoRoValues, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe, tests RO_*, tables 87356 and 88442).

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::workspace::AppSource;
use al_version::{BcVersion, Target};
use al_vm::{Engine, Session};

const SRC: &str = r#"
table 87390 "FS Qs Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amt; Decimal) { AutoFormatType = 1; }
        field(3; UnitAmt; Decimal) { AutoFormatType = 2; }
        field(4; Custom; Decimal) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
        field(5; Dec5; Decimal) { DecimalPlaces = 0 : 5; }
        field(6; Plain; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 87392 "FS Ro Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DP22; Decimal) { DecimalPlaces = 2 : 2; }
        field(3; DP00; Decimal) { DecimalPlaces = 0 : 0; }
        field(4; DP35; Decimal) { DecimalPlaces = 3 : 5; }
        field(5; DP05; Decimal) { DecimalPlaces = 0 : 5; }
        field(6; DP13; Decimal) { DecimalPlaces = 1 : 3; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 87393 "FS R6901 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; P04; Decimal) { DecimalPlaces = 0 : 4; }
        field(3; P02; Decimal) { DecimalPlaces = 0 : 2; }
        field(4; P13; Decimal) { DecimalPlaces = 1 : 3; }
        field(5; P03; Decimal) { DecimalPlaces = 0 : 3; }
        field(6; P24; Decimal) { DecimalPlaces = 2 : 4; }
        field(7; P05; Decimal) { DecimalPlaces = 0 : 5; }
        field(8; P22; Decimal) { DecimalPlaces = 2 : 2; }
        field(9; P00; Decimal) { DecimalPlaces = 0 : 0; }
        field(10; Plain; Decimal) { }
        field(11; Amt; Decimal) { AutoFormatType = 1; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 87394 "FS Region State"
{
    SingleInstance = true;
    var
        D: Decimal;
        Spec: Text;
        Len: Integer;
        Which: Integer;
        Out: Text;

    procedure Put(NewD: Decimal; NewSpec: Text; NewLen: Integer; NewWhich: Integer)
    begin
        D := NewD;
        Spec := NewSpec;
        Len := NewLen;
        Which := NewWhich;
    end;

    procedure Run()
    var
        Row: Record "FS Qs Row";
        RoRow: Record "FS Ro Row";
    begin
        RoRow.DP22 := D;
        Row.UnitAmt := D;
        Row.Custom := D;
        case Which of
            1:
                Out := Format(RoRow.DP22, Len, Spec);
            2:
                Out := Format(Row.UnitAmt, Len, Spec);
            3:
                Out := Format(Row.Custom, Len, Spec);
        end;
    end;

    procedure Get(): Text
    begin
        exit(Out);
    end;
}
report 87395 "FS Region"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        State: Codeunit "FS Region State";
    begin
        // 'en-US' in a report started by Run is no region (`al-vm` `reports/format_region.rs`), so de-DE.
        CurrReport.FormatRegion := 'de-DE';
        State.Run();
    end;
}
codeunit 87391 C
{
    procedure Regional(D: Decimal; Spec: Text; Len: Integer; Which: Integer): Text
    var
        State: Codeunit "FS Region State";
    begin
        State.Put(D, Spec, Len, Which);
        Report.Run(Report::"FS Region", false);
        exit(State.Get());
    end;

    // The nine values of R6901DecimalFieldFormat.al, row N: the fields P04 to Plain and a Decimal variable, or only Amt.
    procedure R6901(Spec: Text; Len: Integer; N: Integer; Amount: Boolean): Text
    var
        R: Record "FS R6901 Row";
        Vs: List of [Decimal];
        D: Decimal;
    begin
        Vs.Add(0);
        Vs.Add(1);
        Vs.Add(12.5);
        Vs.Add(1.23456);
        Vs.Add(12345.6789);
        Vs.Add(0.0001);
        Vs.Add(-3.5);
        Vs.Add(-0.00001);
        Vs.Add(99999.99999);
        D := Vs.Get(N);
        R.P04 := D;
        R.P02 := D;
        R.P13 := D;
        R.P03 := D;
        R.P24 := D;
        R.P05 := D;
        R.P22 := D;
        R.P00 := D;
        R.Plain := D;
        R.Amt := D;
        if Amount then
            exit(Format(R.Amt, Len, Spec));
        exit(Format(R.P04, Len, Spec) + '|' + Format(R.P02, Len, Spec) + '|' + Format(R.P13, Len, Spec) + '|' + Format(R.P03, Len, Spec) + '|' + Format(R.P24, Len, Spec) + '|' + Format(R.P05, Len, Spec) + '|' + Format(R.P22, Len, Spec) + '|' + Format(R.P00, Len, Spec) + '|' + Format(R.Plain, Len, Spec) + '|' + Format(D, Len, Spec));
    end;

    procedure Repro(): Text
    var
        Row: Record "FS Qs Row";
        Actual: Text;
    begin
        Row.Dec5 := 5;
        Actual := Format(Row.Dec5, 0, '<Integer>');
        Row.Dec5 := 1234;
        Actual += '|' + Format(Row.Dec5, 0, '<Integer>');
        exit(Actual);
    end;

    local procedure Values(var Values: List of [Decimal])
    begin
        Values.Add(5);
        Values.Add(1234);
        Values.Add(1234.5678);
        Values.Add(-0.5);
        Values.Add(0);
        Values.Add(-1234567.25);
    end;

    procedure Qs(Spec: Text): Text
    var
        Row: Record "FS Qs Row";
        Vs: List of [Decimal];
        D: Decimal;
        Line: Text;
    begin
        Values(Vs);
        foreach D in Vs do begin
            Row.Amt := D;
            Row.UnitAmt := D;
            Row.Custom := D;
            Row.Dec5 := D;
            Row.Plain := D;
            if Line <> '' then
                Line += ' ; ';
            Line += Format(Row.Amt, 0, Spec) + '|' + Format(Row.UnitAmt, 0, Spec) + '|' + Format(Row.Custom, 0, Spec) + '|' + Format(Row.Dec5, 0, Spec) + '|' + Format(Row.Plain, 0, Spec);
        end;
        exit(Line);
    end;

    procedure Ro(Spec: Text): Text
    var
        Row: Record "FS Ro Row";
        Vs: List of [Decimal];
        D: Decimal;
        Line: Text;
    begin
        Values(Vs);
        foreach D in Vs do begin
            Row.DP22 := D;
            Row.DP00 := D;
            Row.DP35 := D;
            Row.DP05 := D;
            if Line <> '' then
                Line += ' ; ';
            Line += Format(Row.DP22, 0, Spec) + '|' + Format(Row.DP00, 0, Spec) + '|' + Format(Row.DP35, 0, Spec) + '|' + Format(Row.DP05, 0, Spec);
        end;
        exit(Line);
    end;

    procedure RoDe(Spec: Text): Text
    var
        Orig: Integer;
        R: Text;
    begin
        Orig := GlobalLanguage();
        GlobalLanguage(1031);
        R := Ro(Spec);
        GlobalLanguage(Orig);
        exit(R);
    end;

    procedure Unpinned(Which: Integer): Text
    var
        Row: Record "FS Ro Row";
    begin
        Row.DP22 := 5;
        case Which of
            1:
                exit(Format(Row.DP22, 0, '<Standard Format,1><Comma,.>'));
            2:
                exit(Format(Row.DP22, 0, '<1000Character,.><Integer Thousand>'));
            3:
                exit(Format(Row.DP22, 0, '<Year4>'));
        end;
    end;

    procedure Expr(D: Decimal; Spec: Text; Len: Integer): Text
    var
        Row: Record "FS Qs Row";
    begin
        Row.Custom := D;
        exit(Format(Row.Custom, Len, Spec));
    end;

    procedure UnitAmount(D: Decimal; Spec: Text; Len: Integer): Text
    var
        Row: Record "FS Qs Row";
    begin
        Row.UnitAmt := D;
        exit(Format(Row.UnitAmt, Len, Spec));
    end;

    procedure UnitAmountRef(D: Decimal; Spec: Text; Len: Integer): Text
    var
        Row: Record "FS Qs Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Row.UnitAmt := D;
        RecRef.GetTable(Row);
        FRef := RecRef.Field(3);
        exit(Format(FRef, Len, Spec));
    end;

    // One value: the field with DecimalPlaces 2:2, a Decimal variable, and a FieldRef to the field.
    procedure Issue12400(D: Decimal; Spec: Text): Text
    var
        Row: Record "FS Ro Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Row.DP22 := D;
        RecRef.GetTable(Row);
        FRef := RecRef.Field(2);
        exit(Format(Row.DP22, 0, Spec) + '|' + Format(D, 0, Spec) + '|' + Format(FRef, 0, Spec));
    end;
}
"#;

fn call(bc: &str, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let target = Target::for_bc(BcVersion::parse(bc).unwrap());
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
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    let engine = Engine::with_target(l.program, blocked, Some(target));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    s.call(oi, ri, inst, args).map(|(v, _)| v)
}

fn fmt(bc: &str, routine: &str, spec: &str) -> String {
    match call(bc, routine, vec![Value::Text(spec.into())]) {
        Ok(Value::Text(t)) => t.to_string(),
        other => panic!("{routine} {spec}: expected a text, got {other:?}"),
    }
}

/// corpus:"LT AT Precision Std Format 2"/RO_IntegerOfDecimalPlacesField_Repro, corpus:"LT AT Precision Std Format 2"/RoQsRow (RO_IntegerOfDecimalPlacesField_Repro), the reporter's shape.
#[test]
fn integer_of_a_decimal_places_field() {
    assert!(matches!(call("29.0", "Repro", vec![]), Ok(Value::Text(t)) if t.as_str() == "5|1234"));
}

/// corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_AutoFormatFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1 (RO_FieldFormatStrings_AutoFormatFields_EnUs_1 to _4), BC 28 and later.
#[test]
fn format_strings_on_auto_format_fields() {
    let cases = [
        (
            "<Integer>",
            "5|5|5|5|5 ; 1234|1234|1234|1234|1234 ; 1234|1234|1234|1234|1234 ; 0|0|0|0|0 ; 0|0|0|0|0 ; 1234567|1234567|1234567|1234567|1234567",
        ),
        (
            "<Integer Thousand>",
            "5|5|5|5|5 ; 1,234|1,234|1,234|1,234|1,234 ; 1,234|1,234|1,234|1,234|1,234 ; 0|0|0|0|0 ; 0|0|0|0|0 ; 1,234,567|1,234,567|1,234,567|1,234,567|1,234,567",
        ),
        (
            "<Decimals>",
            ".00|.00|.0|| ; .00|.00|.0|| ; .57|.5678|.6|.5678|.5678 ; .50|.50|.5|.5|.5 ; .00|.00|.0|| ; .25|.25|.3|.25|.25",
        ),
        (
            "<Integer><Decimals>",
            "5.00|5.00|5.0|5|5 ; 1234.00|1234.00|1234.0|1234|1234 ; 1234.57|1234.5678|1234.6|1234.5678|1234.5678 ; 0.50|0.50|0.5|0.5|0.5 ; 0.00|0.00|0.0|0|0 ; 1234567.25|1234567.25|1234567.3|1234567.25|1234567.25",
        ),
        (
            "<Sign><Integer Thousand><Decimals>",
            "5.00|5.00|5.0|5|5 ; 1,234.00|1,234.00|1,234.0|1,234|1,234 ; 1,234.57|1,234.5678|1,234.6|1,234.5678|1,234.5678 ; -0.50|-0.50|-0.5|-0.5|-0.5 ; 0.00|0.00|0.0|0|0 ; -1,234,567.25|-1,234,567.25|-1,234,567.3|-1,234,567.25|-1,234,567.25",
        ),
        (
            "<Standard Format,0>",
            "5.00|5.00|5.0|5|5 ; 1,234.00|1,234.00|1,234.0|1,234|1,234 ; 1,234.57|1,234.5678|1,234.6|1,234.5678|1,234.5678 ; -0.50|-0.50|-0.5|-0.5|-0.5 ; 0.00|0.00|0.0|0|0 ; -1,234,567.25|-1,234,567.25|-1,234,567.3|-1,234,567.25|-1,234,567.25",
        ),
        (
            "<Standard Format,1>",
            "5.00|5.00|5.0|5|5 ; 1234.00|1234.00|1234.0|1234|1234 ; 1234.57|1234.5678|1234.6|1234.5678|1234.5678 ; -0.50|-0.50|-0.5|-0.5|-0.5 ; 0.00|0.00|0.0|0|0 ; -1234567.25|-1234567.25|-1234567.3|-1234567.25|-1234567.25",
        ),
        (
            "<Standard Format,9>",
            "5.00|5.00|5.0|5|5 ; 1234.00|1234.00|1234.0|1234|1234 ; 1234.57|1234.5678|1234.6|1234.5678|1234.5678 ; -0.50|-0.50|-0.5|-0.5|-0.5 ; 0.00|0.00|0.0|0|0 ; -1234567.25|-1234567.25|-1234567.3|-1234567.25|-1234567.25",
        ),
    ];
    for (spec, want) in cases {
        assert_eq!(fmt("29.0", "Qs", spec), want, "{spec}");
        assert_eq!(fmt("28.0", "Qs", spec), want, "{spec}");
    }
}

/// The same tests, `#else` side: BC 27 does not round the amount field (AutoFormatType 1) to 2 places.
#[test]
fn format_strings_on_auto_format_fields_bc_27() {
    let cases = [
        (
            "<Integer>",
            "5|5|5|5|5 ; 1234|1234|1234|1234|1234 ; 1234|1234|1234|1234|1234 ; 0|0|0|0|0 ; 0|0|0|0|0 ; 1234567|1234567|1234567|1234567|1234567",
        ),
        (
            "<Decimals>",
            "|.00|.0|| ; |.00|.0|| ; .5678|.5678|.6|.5678|.5678 ; .5|.50|.5|.5|.5 ; |.00|.0|| ; .25|.25|.3|.25|.25",
        ),
        (
            "<Integer><Decimals>",
            "5|5.00|5.0|5|5 ; 1234|1234.00|1234.0|1234|1234 ; 1234.5678|1234.5678|1234.6|1234.5678|1234.5678 ; 0.5|0.50|0.5|0.5|0.5 ; 0|0.00|0.0|0|0 ; 1234567.25|1234567.25|1234567.3|1234567.25|1234567.25",
        ),
        (
            "<Standard Format,0>",
            "5|5.00|5.0|5|5 ; 1,234|1,234.00|1,234.0|1,234|1,234 ; 1,234.5678|1,234.5678|1,234.6|1,234.5678|1,234.5678 ; -0.5|-0.50|-0.5|-0.5|-0.5 ; 0|0.00|0.0|0|0 ; -1,234,567.25|-1,234,567.25|-1,234,567.3|-1,234,567.25|-1,234,567.25",
        ),
        (
            "<Standard Format,9>",
            "5|5.00|5.0|5|5 ; 1234|1234.00|1234.0|1234|1234 ; 1234.5678|1234.5678|1234.6|1234.5678|1234.5678 ; -0.5|-0.50|-0.5|-0.5|-0.5 ; 0|0.00|0.0|0|0 ; -1234567.25|-1234567.25|-1234567.3|-1234567.25|-1234567.25",
        ),
    ];
    for (spec, want) in cases {
        assert_eq!(fmt("27.0", "Qs", spec), want, "{spec}");
    }
}

/// corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_2, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_3, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_EnUs_4, corpus:"LT AT Precision Std Format 2"/RO_FieldFormatStrings_DecimalPlacesFields_DeDe (RO_FieldFormatStrings_DecimalPlacesFields_EnUs_1 to _4, _DeDe), every BC version.
#[test]
fn format_strings_on_decimal_places_fields() {
    let cases = [
        (
            "<Integer>",
            "5|5|5|5 ; 1234|1234|1234|1234 ; 1234|1235|1234|1234 ; 0|1|0|0 ; 0|0|0|0 ; 1234567|1234567|1234567|1234567",
        ),
        (
            "<Integer Thousand>",
            "5|5|5|5 ; 1,234|1,234|1,234|1,234 ; 1,234|1,235|1,234|1,234 ; 0|1|0|0 ; 0|0|0|0 ; 1,234,567|1,234,567|1,234,567|1,234,567",
        ),
        (
            "<Decimals>",
            ".00||.000| ; .00||.000| ; .57||.5678|.5678 ; .50||.500|.5 ; .00||.000| ; .25||.250|.25",
        ),
        (
            "<Integer><Decimals>",
            "5.00|5|5.000|5 ; 1234.00|1234|1234.000|1234 ; 1234.57|1235|1234.5678|1234.5678 ; 0.50|1|0.500|0.5 ; 0.00|0|0.000|0 ; 1234567.25|1234567|1234567.250|1234567.25",
        ),
        (
            "<Sign><Integer Thousand><Decimals>",
            "5.00|5|5.000|5 ; 1,234.00|1,234|1,234.000|1,234 ; 1,234.57|1,235|1,234.5678|1,234.5678 ; -0.50|-1|-0.500|-0.5 ; 0.00|0|0.000|0 ; -1,234,567.25|-1,234,567|-1,234,567.250|-1,234,567.25",
        ),
        (
            "<Standard Format,0>",
            "5.00|5|5.000|5 ; 1,234.00|1,234|1,234.000|1,234 ; 1,234.57|1,235|1,234.5678|1,234.5678 ; -0.50|-1|-0.500|-0.5 ; 0.00|0|0.000|0 ; -1,234,567.25|-1,234,567|-1,234,567.250|-1,234,567.25",
        ),
        (
            "<Standard Format,1>",
            "5.00|5|5.000|5 ; 1234.00|1234|1234.000|1234 ; 1234.57|1235|1234.5678|1234.5678 ; -0.50|-1|-0.500|-0.5 ; 0.00|0|0.000|0 ; -1234567.25|-1234567|-1234567.250|-1234567.25",
        ),
        (
            "<Standard Format,9>",
            "5.00|5|5.000|5 ; 1234.00|1234|1234.000|1234 ; 1234.57|1235|1234.5678|1234.5678 ; -0.50|-1|-0.500|-0.5 ; 0.00|0|0.000|0 ; -1234567.25|-1234567|-1234567.250|-1234567.25",
        ),
        (
            "<Integer Thousand><Decimals,3>",
            "5.00|5.00|5.00|5.00 ; 1,234.00|1,234.00|1,234.00|1,234.00 ; 1,234.57|1,235.00|1,234***|1,234*** ; 0.50|1.00|0.50|0.50 ; 0.00|0.00|0.00|0.00 ; 1,234,567.25|1,234,567.00|1,234,567.25|1,234,567.25",
        ),
        (
            "<Integer>.<Decimals>",
            "5..00|5.|5..000|5. ; 1234..00|1234.|1234..000|1234. ; 1234..57|1235.|1234..5678|1234..5678 ; 0..50|1.|0..500|0..5 ; 0..00|0.|0..000|0. ; 1234567..25|1234567.|1234567..250|1234567..25",
        ),
    ];
    for bc in ["27.0", "29.0"] {
        for (spec, want) in cases {
            assert_eq!(fmt(bc, "Ro", spec), want, "{bc} {spec}");
        }
    }
    for spec in ["<Integer Thousand>", "<Integer><Decimals>", "<Standard Format,0>"] {
        let want = cases.iter().find(|c| c.0 == spec).unwrap().1;
        assert_eq!(fmt("29.0", "RoDe", spec), want, "de {spec}");
    }
}

/// Corpus PR 3028, codeunit "LT Dec Field Fmt Strings" (assumption `decimal-field-format-string`): the 2:2 field, a Decimal
/// variable and a FieldRef.
#[test]
fn field_variable_and_fieldref_strings() {
    let cases = [
        ("12", "<Integer><Comma,.><Decimals>", "12.00|12|12"),
        (
            "1234.5678",
            "<Integer><Comma,.><Decimals>",
            "1234.57|1234.5678|1234.5678",
        ),
        ("-0.001", "<Standard Format,0>", "-0.00|-0.001|-0.001"),
        ("-0.5", "<1000Character,.><Integer Thousand><Decimals>", "0.50|0.5|0.5"),
        (
            "1234.5678",
            "<1000Character,.><Integer Thousand><Decimals>",
            "1,234.57|1,234.5678|1,234.5678",
        ),
    ];
    for (d, spec, want) in cases {
        let args = vec![Value::Decimal(d.parse().unwrap()), Value::Text(spec.into())];
        match call("29.0", "Issue12400", args) {
            Ok(Value::Text(t)) => assert_eq!(t.as_str(), want, "{d} {spec}"),
            other => panic!("{d} {spec}: {other:?}"),
        }
    }
}

fn one(bc: &str, routine: &str, d: &str, spec: &str, len: i32) -> Result<String, Signal> {
    let args = vec![
        Value::Decimal(d.parse().unwrap()),
        Value::Text(spec.into()),
        Value::Integer(len),
    ];
    call(bc, routine, args).map(|v| match v {
        Value::Text(t) => t.to_string(),
        other => panic!("{d} {spec}: {other:?}"),
    })
}

fn expr(bc: &str, d: &str, spec: &str, len: i32) -> Result<String, Signal> {
    one(bc, "Expr", d, spec, len)
}

/// A lone `<Standard Format,0|1|9>` in any spelling, with and without a Length: the unit amount (2:5), the field with an
/// AutoFormatExpression (1:1) and a FieldRef to the unit amount, the same on the 27 series (corpus PR 3028).
#[test]
fn lone_standard_formats_take_the_places_of_every_field_kind() {
    let cases = [
        ("-0.000001", "<Standard Format,0>", 0, "-0.00", "-0.0", "-0.000001"),
        ("-0.000001", "<Standard Format,1>", 0, "-0.00", "-0.0", "-0.000001"),
        ("-0.000001", "<Standard Format,9>", 0, "-0.00", "-0.0", "-0.000001"),
        ("12", "<Standard Format,0>", 8, "   12.00", "    12.0", "      12"),
        ("1234.5678", "<Standard Format,0>", 4, "1,23", "1,23", "1,23"),
        ("-1234.5", "<Standard Format,9>", 4, "-123", "-123", "-123"),
        ("-1234.5", "<Standard Format,9>", -20, "-1234.50", "-1234.5", "-1234.5"),
        ("12", "<standard format,0>", 0, "12.00", "12.0", "12"),
        ("12", "<STANDARD FORMAT,9>", 0, "12.00", "12.0", "12"),
        (
            "-0.000001",
            "<Standard format,1>",
            8,
            "   -0.00",
            "    -0.0",
            "-0.00000",
        ),
    ];
    let mut wrong = vec![];
    for bc in ["27.0", "28.0"] {
        for (d, spec, len, unit, custom, fieldref) in cases {
            for (routine, want) in [("UnitAmount", unit), ("Expr", custom), ("UnitAmountRef", fieldref)] {
                let got = one(bc, routine, d, spec, len);
                if !matches!(&got, Ok(t) if t == want) {
                    wrong.push(format!("{bc} {routine} {d} {spec} {len}: want {want:?}, got {got:?}"));
                }
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Another spelling of a lone standard format on a unit amount gave the variable's text before. Where a Length cuts the
/// added zeros off, the text is still that one and takes no mark of the field's rule.
#[test]
fn a_length_that_cuts_the_added_zeros_off_is_not_flagged() {
    let mut marked = vec![];
    for (d, len, want, flagged) in [("1234", 5, "1,234", false), ("12", -4, "12.0", true)] {
        clear_hits();
        let got = one("28.0", "UnitAmount", d, "<standard format,0>", len).unwrap();
        let has = take_hits().contains(&Assumption::DecimalFieldFormatString);
        if got != want || has != flagged {
            marked.push(format!("{d} {len}: got {got:?}, flagged {has}"));
        }
    }
    assert!(marked.is_empty(), "{}", marked.join("\n"));
}

fn regional(d: &str, spec: &str, len: i32, which: i32) -> Result<String, Signal> {
    let args = vec![
        Value::Decimal(d.parse().unwrap()),
        Value::Text(spec.into()),
        Value::Integer(len),
        Value::Integer(which),
    ];
    call("28.0", "Regional", args).map(|v| match v {
        Value::Text(t) => t.to_string(),
        other => panic!("{d} {spec}: {other:?}"),
    })
}

/// Under de-DE every spelling of a lone standard format has the field's places and the region's separators; format 9 keeps the
/// point (corpus PR 3028, codeunit LT Decimal Field Fmt Region).
#[test]
fn lone_standard_formats_under_a_format_region_take_places_and_separators() {
    let mut wrong = vec![];
    for (which, places) in [(1, "00"), (2, "00"), (3, "0")] {
        for (spec, point) in [
            ("<Standard Format,0>", ','),
            ("<standard format,0>", ','),
            ("<STANDARD FORMAT,1>", ','),
            ("<Standard format,9>", '.'),
        ] {
            for (value, shown) in [("12", "12"), ("-0.000001", "-0")] {
                // A unit amount shows five places, so -0.000001 is no negative zero with two; both read `-0,00` there.
                let want = format!("{shown}{point}{places}");
                let got = regional(value, spec, 0, which);
                if !matches!(&got, Ok(t) if *t == want) {
                    wrong.push(format!("{which} {spec} {value}: want {want:?}, got {got:?}"));
                }
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// The separator string is marked on a unit amount, whether the variable's text is the field's or not: the variable itself
/// needs the assumption for it. A Length that cuts the added zeros of another spelling off leaves a clean text on every
/// field kind.
#[test]
fn a_unit_amount_keeps_the_mark_of_the_separator_string() {
    let string = "<1000Character,.><Integer Thousand><Decimals>";
    let mut wrong = vec![];
    for (routine, d, spec, len, want, flagged) in [
        ("UnitAmount", "1234.56", string, 0, "1,234.56", true),
        ("UnitAmount", "1234", string, 0, "1,234.00", true),
        ("Expr", "1234", "<standard format,0>", 5, "1,234", false),
        ("Expr", "1234", "<standard format,0>", 0, "1,234.0", true),
    ] {
        clear_hits();
        let got = one("28.0", routine, d, spec, len);
        let has = take_hits().contains(&Assumption::DecimalFieldFormatString);
        if !matches!(&got, Ok(t) if t == want) || has != flagged {
            wrong.push(format!("{routine} {d} {spec} {len}: got {got:?}, flagged {has}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// Shapes nobody measured keep the answer they had before the field's rule: another lone standard format with a Length, and
/// a `<1000Character,x>` string that the runner rejects on a variable, which a unit amount rejects too. The blank
/// `<1000Character, >` before the grouped integer is measured: the unit amount takes its places, also on the 27 series
/// (corpus PR 3028, codeunit LT Decimal Field Fmt Region).
#[test]
fn unmeasured_strings_keep_their_former_answer() {
    for bc in ["27.0", "28.0"] {
        let r = expr(bc, "12", "<Standard Format,3>", 8);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bc}: {r:?}");
        assert_eq!(
            one(bc, "UnitAmount", "12", "<Standard Format,2>", 0).unwrap(),
            "12.00",
            "{bc}"
        );
        let dot = "<1000Character,.><Integer Thousand>";
        let r = one(bc, "UnitAmount", "1234.5678", dot, 0);
        assert!(matches!(r, Err(Signal::Error(_))), "{bc}: {r:?}");
        let blank = "<1000Character, ><Integer Thousand><Decimals>";
        let got = one(bc, "UnitAmount", "1234.5678912", blank, 0).unwrap();
        assert_eq!(got, "1,234.56789", "{bc}");
        let r = expr(bc, "1234.5678", dot, 0);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bc}: {r:?}");
    }
    // The blank string on a field with an expression is measured from BC 28 (same corpus PR), not on the 27 series.
    let blank = "<1000Character, ><Integer Thousand><Decimals>";
    let r = expr("27.0", "1234.5678", blank, 0);
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    assert_eq!(expr("28.0", "1234.5678", blank, 0).unwrap(), "1,234.6");
}

/// A field with an AutoFormatExpression is measured on the 27 series for a lone standard format and for
/// `<Standard Format,0> EUR`: it refuses what it refused, and another covered string keeps the text it had (no fewest places
/// and no minus in `<Standard Format,0>`).
#[test]
fn expression_fields_keep_their_answers_on_the_27_series() {
    for (d, spec) in [
        ("12", "<Integer><Comma,.><Decimals>"),
        ("-0.001", "<Standard Format,0> x"),
    ] {
        let r = expr("27.0", d, spec, 0);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{d} {spec}: {r:?}");
    }
    assert_eq!(expr("27.0", "12", "<Standard Format,0> EUR", 0).unwrap(), "12.0 EUR");
    assert_eq!(expr("27.0", "5", "x <Standard Format,0>", 0).unwrap(), "x 5");
    assert_eq!(expr("28.0", "5", "x <Standard Format,0>", 0).unwrap(), "x 5.0");
    assert_eq!(expr("27.0", "12", "<Integer><Decimals>", 0).unwrap(), "12.0");
    assert_eq!(expr("28.0", "12", "<Integer><Comma,.><Decimals>", 0).unwrap(), "12.0");
}

/// A unit amount without an expression on the 27 series: the measured strings use the field's places, every other string is
/// the variable's text.
#[test]
fn unit_amount_keeps_its_answers_on_the_27_series() {
    for (bc, d, spec, want) in [
        ("27.0", "5", "<Decimals>", ".00"),
        ("27.0", "12", "<Integer><Comma,.><Decimals>", "12.00"),
        ("28.0", "12", "<Integer><Comma,.><Decimals>", "12.00"),
        // Not measured on the 27 series: the variable's text.
        ("27.0", "5", "<Integer><Comma,;><Decimals>", "5"),
    ] {
        assert_eq!(one(bc, "UnitAmount", d, spec, 0).unwrap(), want, "{bc} {spec}");
    }
}

/// Strings that the runner refuses on a Decimal variable or reads wrongly there, and a date code, stay refused on a field.
#[test]
fn unpinned_field_format_strings_are_refused() {
    for which in [1, 2, 3] {
        let r = call("29.0", "Unpinned", vec![Value::Integer(which)]);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{which}: {r:?}");
    }
}

/// corpus:"LT R6901 Dec Field Format" (al-runner issue 6901): the fields with DecimalPlaces 0:4, 0:2, 1:3, 0:3, 2:4,
/// 0:5, 2:2, 0:0 and none, and a Decimal variable, formatted with the digit codes; the values 0, 1, 12.5, 1.23456, 12345.6789, 0.0001,
/// -3.5, -0.00001 and 99999.99999. Per format string and length: the nine rows of the ten columns, and the nine rows of the amount field
/// (AutoFormatType 1) for BC 27 and for BC 28 and later.
/// Format string, length, the ten columns, the amount field on BC 27, on BC 28 and later; nine rows each.
type R6901Case = (
    &'static str,
    i32,
    [&'static str; 9],
    [&'static str; 9],
    [&'static str; 9],
);
const R6901_CASES: &[R6901Case] = &[
    (
        r#"<Integer,4><Filler character,0><Decimal,4><Filler character,0>"#,
        8,
        [
            r#"0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000"#,
            r#"0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000"#,
            r#"0012.500|0012.500|0012.500|0012.500|0012.500|0012.500|0012.500|0013.000|0012.500|0012.500"#,
            r#"0001****|0001.230|0001.235|0001.235|0001****|0001****|0001.230|0001.000|0001****|0001****"#,
            r#"********|****.680|****.679|****.679|********|********|****.680|****.000|********|********"#,
            r#"0000****|0000.000|0000.000|0000.000|0000****|0000****|0000.000|0000.000|0000****|0000****"#,
            r#"0003.500|0003.500|0003.500|0003.500|0003.500|0003.500|0003.500|0004.000|0003.500|0003.500"#,
            r#"0000.000|0000.000|0000.000|0000.000|0000.000|0000****|0000.000|0000.000|0000****|0000****"#,
            r#"****.000|****.000|****.000|****.000|****.000|********|****.000|****.000|********|********"#,
        ],
        [
            r#"0000.000"#,
            r#"0001.000"#,
            r#"0012.500"#,
            r#"0001****"#,
            r#"********"#,
            r#"0000****"#,
            r#"0003.500"#,
            r#"0000****"#,
            r#"********"#,
        ],
        [
            r#"0000.000"#,
            r#"0001.000"#,
            r#"0012.500"#,
            r#"0001.230"#,
            r#"****.680"#,
            r#"0000.000"#,
            r#"0003.500"#,
            r#"0000.000"#,
            r#"****.000"#,
        ],
    ),
    (
        r#"<Integer,4><Filler character,0><Decimal,4><Filler character,0>"#,
        0,
        [
            r#"0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000|0000.000"#,
            r#"0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000|0001.000"#,
            r#"0012.500|0012.500|0012.500|0012.500|0012.500|0012.500|0012.500|0013.000|0012.500|0012.500"#,
            r#"0001****|0001.230|0001.235|0001.235|0001****|0001****|0001.230|0001.000|0001****|0001****"#,
            r#"********|****.680|****.679|****.679|********|********|****.680|****.000|********|********"#,
            r#"0000****|0000.000|0000.000|0000.000|0000****|0000****|0000.000|0000.000|0000****|0000****"#,
            r#"0003.500|0003.500|0003.500|0003.500|0003.500|0003.500|0003.500|0004.000|0003.500|0003.500"#,
            r#"0000.000|0000.000|0000.000|0000.000|0000.000|0000****|0000.000|0000.000|0000****|0000****"#,
            r#"****.000|****.000|****.000|****.000|****.000|********|****.000|****.000|********|********"#,
        ],
        [
            r#"0000.000"#,
            r#"0001.000"#,
            r#"0012.500"#,
            r#"0001****"#,
            r#"********"#,
            r#"0000****"#,
            r#"0003.500"#,
            r#"0000****"#,
            r#"********"#,
        ],
        [
            r#"0000.000"#,
            r#"0001.000"#,
            r#"0012.500"#,
            r#"0001.230"#,
            r#"****.680"#,
            r#"0000.000"#,
            r#"0003.500"#,
            r#"0000.000"#,
            r#"****.000"#,
        ],
    ),
    (
        r#"<Integer>"#,
        0,
        [
            r#"0|0|0|0|0|0|0|0|0|0"#,
            r#"1|1|1|1|1|1|1|1|1|1"#,
            r#"12|12|12|12|12|12|12|13|12|12"#,
            r#"1|1|1|1|1|1|1|1|1|1"#,
            r#"12345|12345|12345|12345|12345|12345|12345|12346|12345|12345"#,
            r#"0|0|0|0|0|0|0|0|0|0"#,
            r#"3|3|3|3|3|3|3|4|3|3"#,
            r#"0|0|0|0|0|0|0|0|0|0"#,
            r#"100000|100000|100000|100000|100000|99999|100000|100000|99999|99999"#,
        ],
        [
            r#"0"#, r#"1"#, r#"12"#, r#"1"#, r#"12345"#, r#"0"#, r#"3"#, r#"0"#, r#"99999"#,
        ],
        [
            r#"0"#,
            r#"1"#,
            r#"12"#,
            r#"1"#,
            r#"12345"#,
            r#"0"#,
            r#"3"#,
            r#"0"#,
            r#"100000"#,
        ],
    ),
    (
        r#"<Integer,8>"#,
        0,
        [
            r#"       0|       0|       0|       0|       0|       0|       0|       0|       0|       0"#,
            r#"       1|       1|       1|       1|       1|       1|       1|       1|       1|       1"#,
            r#"      12|      12|      12|      12|      12|      12|      12|      13|      12|      12"#,
            r#"       1|       1|       1|       1|       1|       1|       1|       1|       1|       1"#,
            r#"   12345|   12345|   12345|   12345|   12345|   12345|   12345|   12346|   12345|   12345"#,
            r#"       0|       0|       0|       0|       0|       0|       0|       0|       0|       0"#,
            r#"       3|       3|       3|       3|       3|       3|       3|       4|       3|       3"#,
            r#"       0|       0|       0|       0|       0|       0|       0|       0|       0|       0"#,
            r#"  100000|  100000|  100000|  100000|  100000|   99999|  100000|  100000|   99999|   99999"#,
        ],
        [
            r#"       0"#,
            r#"       1"#,
            r#"      12"#,
            r#"       1"#,
            r#"   12345"#,
            r#"       0"#,
            r#"       3"#,
            r#"       0"#,
            r#"   99999"#,
        ],
        [
            r#"       0"#,
            r#"       1"#,
            r#"      12"#,
            r#"       1"#,
            r#"   12345"#,
            r#"       0"#,
            r#"       3"#,
            r#"       0"#,
            r#"  100000"#,
        ],
    ),
    (
        r#"<Integer,4><Filler character,0>"#,
        0,
        [
            r#"0000|0000|0000|0000|0000|0000|0000|0000|0000|0000"#,
            r#"0001|0001|0001|0001|0001|0001|0001|0001|0001|0001"#,
            r#"0012|0012|0012|0012|0012|0012|0012|0013|0012|0012"#,
            r#"0001|0001|0001|0001|0001|0001|0001|0001|0001|0001"#,
            r#"****|****|****|****|****|****|****|****|****|****"#,
            r#"0000|0000|0000|0000|0000|0000|0000|0000|0000|0000"#,
            r#"0003|0003|0003|0003|0003|0003|0003|0004|0003|0003"#,
            r#"0000|0000|0000|0000|0000|0000|0000|0000|0000|0000"#,
            r#"****|****|****|****|****|****|****|****|****|****"#,
        ],
        [
            r#"0000"#, r#"0001"#, r#"0012"#, r#"0001"#, r#"****"#, r#"0000"#, r#"0003"#, r#"0000"#, r#"****"#,
        ],
        [
            r#"0000"#, r#"0001"#, r#"0012"#, r#"0001"#, r#"****"#, r#"0000"#, r#"0003"#, r#"0000"#, r#"****"#,
        ],
    ),
    (
        r#"<Decimal>"#,
        0,
        [
            r#"||.0||.00||.00|||"#,
            r#"||.0||.00||.00|||"#,
            r#".5|.5|.5|.5|.50|.5|.50||.5|.5"#,
            r#".2346|.23|.235|.235|.2346|.23456|.23||.23456|.23456"#,
            r#".6789|.68|.679|.679|.6789|.6789|.68||.6789|.6789"#,
            r#".0001||.0||.0001|.0001|.00||.0001|.0001"#,
            r#".5|.5|.5|.5|.50|.5|.50||.5|.5"#,
            r#"||.0||.00|.00001|.00||.00001|.00001"#,
            r#"||.0||.00|.99999|.00||.99999|.99999"#,
        ],
        [
            r#""#,
            r#""#,
            r#".5"#,
            r#".23456"#,
            r#".6789"#,
            r#".0001"#,
            r#".5"#,
            r#".00001"#,
            r#".99999"#,
        ],
        [
            r#".00"#, r#".00"#, r#".50"#, r#".23"#, r#".68"#, r#".00"#, r#".50"#, r#".00"#, r#".00"#,
        ],
    ),
    (
        r#"<Decimal,3>"#,
        0,
        [
            r#".00|.00|.00|.00|.00|.00|.00|.00|.00|.00"#,
            r#".00|.00|.00|.00|.00|.00|.00|.00|.00|.00"#,
            r#".50|.50|.50|.50|.50|.50|.50|.00|.50|.50"#,
            r#"***|.23|***|***|***|***|.23|.00|***|***"#,
            r#"***|.68|***|***|***|***|.68|.00|***|***"#,
            r#"***|.00|.00|.00|***|***|.00|.00|***|***"#,
            r#".50|.50|.50|.50|.50|.50|.50|.00|.50|.50"#,
            r#".00|.00|.00|.00|.00|***|.00|.00|***|***"#,
            r#".00|.00|.00|.00|.00|***|.00|.00|***|***"#,
        ],
        [
            r#".00"#, r#".00"#, r#".50"#, r#"***"#, r#"***"#, r#"***"#, r#".50"#, r#"***"#, r#"***"#,
        ],
        [
            r#".00"#, r#".00"#, r#".50"#, r#".23"#, r#".68"#, r#".00"#, r#".50"#, r#".00"#, r#".00"#,
        ],
    ),
    (
        r#"<Decimal,4><Filler character,0>"#,
        0,
        [
            r#".000|.000|.000|.000|.000|.000|.000|.000|.000|.000"#,
            r#".000|.000|.000|.000|.000|.000|.000|.000|.000|.000"#,
            r#".500|.500|.500|.500|.500|.500|.500|.000|.500|.500"#,
            r#"****|.230|.235|.235|****|****|.230|.000|****|****"#,
            r#"****|.680|.679|.679|****|****|.680|.000|****|****"#,
            r#"****|.000|.000|.000|****|****|.000|.000|****|****"#,
            r#".500|.500|.500|.500|.500|.500|.500|.000|.500|.500"#,
            r#".000|.000|.000|.000|.000|****|.000|.000|****|****"#,
            r#".000|.000|.000|.000|.000|****|.000|.000|****|****"#,
        ],
        [
            r#".000"#, r#".000"#, r#".500"#, r#"****"#, r#"****"#, r#"****"#, r#".500"#, r#"****"#, r#"****"#,
        ],
        [
            r#".000"#, r#".000"#, r#".500"#, r#".230"#, r#".680"#, r#".000"#, r#".500"#, r#".000"#, r#".000"#,
        ],
    ),
    (
        r#"<Integer><Decimal>"#,
        0,
        [
            r#"0|0|0.0|0|0.00|0|0.00|0|0|0"#,
            r#"1|1|1.0|1|1.00|1|1.00|1|1|1"#,
            r#"12.5|12.5|12.5|12.5|12.50|12.5|12.50|13|12.5|12.5"#,
            r#"1.2346|1.23|1.235|1.235|1.2346|1.23456|1.23|1|1.23456|1.23456"#,
            r#"12345.6789|12345.68|12345.679|12345.679|12345.6789|12345.6789|12345.68|12346|12345.6789|12345.6789"#,
            r#"0.0001|0|0.0|0|0.0001|0.0001|0.00|0|0.0001|0.0001"#,
            r#"3.5|3.5|3.5|3.5|3.50|3.5|3.50|4|3.5|3.5"#,
            r#"0|0|0.0|0|0.00|0.00001|0.00|0|0.00001|0.00001"#,
            r#"100000|100000|100000.0|100000|100000.00|99999.99999|100000.00|100000|99999.99999|99999.99999"#,
        ],
        [
            r#"0"#,
            r#"1"#,
            r#"12.5"#,
            r#"1.23456"#,
            r#"12345.6789"#,
            r#"0.0001"#,
            r#"3.5"#,
            r#"0.00001"#,
            r#"99999.99999"#,
        ],
        [
            r#"0.00"#,
            r#"1.00"#,
            r#"12.50"#,
            r#"1.23"#,
            r#"12345.68"#,
            r#"0.00"#,
            r#"3.50"#,
            r#"0.00"#,
            r#"100000.00"#,
        ],
    ),
    (
        r#"<Sign><Integer><Decimal>"#,
        0,
        [
            r#"0|0|0.0|0|0.00|0|0.00|0|0|0"#,
            r#"1|1|1.0|1|1.00|1|1.00|1|1|1"#,
            r#"12.5|12.5|12.5|12.5|12.50|12.5|12.50|13|12.5|12.5"#,
            r#"1.2346|1.23|1.235|1.235|1.2346|1.23456|1.23|1|1.23456|1.23456"#,
            r#"12345.6789|12345.68|12345.679|12345.679|12345.6789|12345.6789|12345.68|12346|12345.6789|12345.6789"#,
            r#"0.0001|0|0.0|0|0.0001|0.0001|0.00|0|0.0001|0.0001"#,
            r#"-3.5|-3.5|-3.5|-3.5|-3.50|-3.5|-3.50|-4|-3.5|-3.5"#,
            r#"-0|-0|-0.0|-0|-0.00|-0.00001|-0.00|-0|-0.00001|-0.00001"#,
            r#"100000|100000|100000.0|100000|100000.00|99999.99999|100000.00|100000|99999.99999|99999.99999"#,
        ],
        [
            r#"0"#,
            r#"1"#,
            r#"12.5"#,
            r#"1.23456"#,
            r#"12345.6789"#,
            r#"0.0001"#,
            r#"-3.5"#,
            r#"-0.00001"#,
            r#"99999.99999"#,
        ],
        [
            r#"0.00"#,
            r#"1.00"#,
            r#"12.50"#,
            r#"1.23"#,
            r#"12345.68"#,
            r#"0.00"#,
            r#"-3.50"#,
            r#"-0.00"#,
            r#"100000.00"#,
        ],
    ),
    (
        r#"<Integer Thousand><Decimal>"#,
        0,
        [
            r#"0|0|0.0|0|0.00|0|0.00|0|0|0"#,
            r#"1|1|1.0|1|1.00|1|1.00|1|1|1"#,
            r#"12.5|12.5|12.5|12.5|12.50|12.5|12.50|13|12.5|12.5"#,
            r#"1.2346|1.23|1.235|1.235|1.2346|1.23456|1.23|1|1.23456|1.23456"#,
            r#"12,345.6789|12,345.68|12,345.679|12,345.679|12,345.6789|12,345.6789|12,345.68|12,346|12,345.6789|12,345.6789"#,
            r#"0.0001|0|0.0|0|0.0001|0.0001|0.00|0|0.0001|0.0001"#,
            r#"3.5|3.5|3.5|3.5|3.50|3.5|3.50|4|3.5|3.5"#,
            r#"0|0|0.0|0|0.00|0.00001|0.00|0|0.00001|0.00001"#,
            r#"100,000|100,000|100,000.0|100,000|100,000.00|99,999.99999|100,000.00|100,000|99,999.99999|99,999.99999"#,
        ],
        [
            r#"0"#,
            r#"1"#,
            r#"12.5"#,
            r#"1.23456"#,
            r#"12,345.6789"#,
            r#"0.0001"#,
            r#"3.5"#,
            r#"0.00001"#,
            r#"99,999.99999"#,
        ],
        [
            r#"0.00"#,
            r#"1.00"#,
            r#"12.50"#,
            r#"1.23"#,
            r#"12,345.68"#,
            r#"0.00"#,
            r#"3.50"#,
            r#"0.00"#,
            r#"100,000.00"#,
        ],
    ),
    (
        r#"<Precision,2:4><Integer><Decimal>"#,
        0,
        [
            r#"0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00"#,
            r#"1.00|1.00|1.00|1.00|1.00|1.00|1.00|1.00|1.00|1.00"#,
            r#"12.50|12.50|12.50|12.50|12.50|12.50|12.50|12.50|12.50|12.50"#,
            r#"1.2346|1.2346|1.2346|1.2346|1.2346|1.2346|1.2346|1.2346|1.2346|1.2346"#,
            r#"12345.6789|12345.6789|12345.6789|12345.6789|12345.6789|12345.6789|12345.6789|12345.6789|12345.6789|12345.6789"#,
            r#"0.0001|0.0001|0.0001|0.0001|0.0001|0.0001|0.0001|0.0001|0.0001|0.0001"#,
            r#"3.50|3.50|3.50|3.50|3.50|3.50|3.50|3.50|3.50|3.50"#,
            r#"0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00"#,
            r#"100000.00|100000.00|100000.00|100000.00|100000.00|100000.00|100000.00|100000.00|100000.00|100000.00"#,
        ],
        [
            r#"0.00"#,
            r#"1.00"#,
            r#"12.50"#,
            r#"1.2346"#,
            r#"12345.6789"#,
            r#"0.0001"#,
            r#"3.50"#,
            r#"0.00"#,
            r#"100000.00"#,
        ],
        [
            r#"0.00"#,
            r#"1.00"#,
            r#"12.50"#,
            r#"1.2346"#,
            r#"12345.6789"#,
            r#"0.0001"#,
            r#"3.50"#,
            r#"0.00"#,
            r#"100000.00"#,
        ],
    ),
];

#[test]
fn digit_codes_on_decimal_places_fields() {
    for (spec, len, rows, amt27, amt28) in R6901_CASES {
        for n in 1..=9usize {
            let call_row = |bc: &str, amount: bool| match call(
                bc,
                "R6901",
                vec![
                    Value::Text((*spec).into()),
                    Value::Integer(*len),
                    Value::Integer(n as i32),
                    Value::Boolean(amount),
                ],
            ) {
                Ok(Value::Text(t)) => t.to_string(),
                other => panic!("{spec} len {len} row {n} amount {amount}: {other:?}"),
            };
            for bc in ["27.0", "28.0", "29.0"] {
                assert_eq!(call_row(bc, false), rows[n - 1], "{bc} {spec} len {len} row {n}");
            }
            assert_eq!(
                call_row("27.0", true),
                amt27[n - 1],
                "27.0 amount {spec} len {len} row {n}"
            );
            for bc in ["28.0", "29.0"] {
                assert_eq!(call_row(bc, true), amt28[n - 1], "{bc} amount {spec} len {len} row {n}");
            }
        }
    }
}

#[test]
fn precision_first_without_standard_format_stays_refused_for_other_places() {
    // Only `<Precision,2:4><Integer><Decimal>` is pinned (corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_A, corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_B, corpus:"LT R6901 Dec Field Format"/R6901_PrecisionControl_C R6901_PrecisionControl_*).
    let r = call(
        "29.0",
        "R6901",
        vec![
            Value::Text("<Precision,2:3><Integer><Decimal>".into()),
            Value::Integer(0),
            Value::Integer(4),
            Value::Boolean(false),
        ],
    );
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

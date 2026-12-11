//! TransferFields and a field declared ObsoleteState = Removed: the shapes next to the measured ones (corpus PR 1486,
//! record/TransferFieldsRemovedField.al). A measured type pair of one app skips the removed field on the assumption
//! transferfields-removed-field; any other shape keeps main's skip, keeps main's copy into a removed target field, and
//! refuses where main copied a removed source field or raised an error.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::AppSource;

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    }
}

const REMOVED: &str = "ObsoleteState = Removed; ObsoleteReason = 'Not used.'; ObsoleteTag = '1.0';";

const A: &str = r#"
table 95880 "N Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(3; F3; Code[20]) { }
        field(4; F4; Text[30]) { }
        field(5; F5; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 95881 "N T IntFromText" { fields { field(1; "No."; Code[20]) { } field(4; F4; Integer) { #R } } keys { key(PK; "No.") { } } }
table 95882 "N T LongCode" { fields { field(1; "No."; Code[20]) { } field(3; F3; Code[5]) { #R } } keys { key(PK; "No.") { } } }
table 95883 "N T IntSame" { fields { field(1; "No."; Code[20]) { } field(5; F5; Integer) { #R } } keys { key(PK; "No.") { } } }
table 95884 "N T DecFromInt" { fields { field(1; "No."; Code[20]) { } field(5; F5; Decimal) { #R } } keys { key(PK; "No.") { } } }
table 95885 "N T TextFromText" { fields { field(1; "No."; Code[20]) { } field(4; F4; Text[30]) { #R } } keys { key(PK; "No.") { } } }
table 95886 "N S Removed"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { #R }
        field(5; F5; Integer) { #R }
    }
    keys { key(PK; "No.") { } }
}
table 95887 "N T Live" { fields { field(1; "No."; Code[20]) { } field(2; F2; Integer) { } field(5; F5; Integer) { } } keys { key(PK; "No.") { } } }
table 95888 "N S RemovedDec" { fields { field(1; "No."; Code[20]) { } field(6; F6; Decimal) { #R } } keys { key(PK; "No.") { } } }
table 95889 "N T LiveDec" { fields { field(1; "No."; Code[20]) { } field(6; F6; Decimal) { } } keys { key(PK; "No.") { } } }
table 95897 "N T BoolToCode10" { fields { field(1; "No."; Code[20]) { } field(2; F2; Code[10]) { #R } } keys { key(PK; "No.") { } } }
table 95890 "N S RemovedBool" { fields { field(1; "No."; Code[20]) { } field(7; F7; Boolean) { #R } } keys { key(PK; "No.") { } } }
table 95896 "N S RemovedInt" { fields { field(1; "No."; Code[20]) { } field(5; F5; Integer) { #R } } keys { key(PK; "No.") { } } }
table 95899 "N T LiveBool" { fields { field(1; "No."; Code[20]) { } field(7; F7; Boolean) { } } keys { key(PK; "No.") { } } }
enum 95870 "N Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
table 95871 "N S Types"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(11; F11; Integer) { #R }
        field(12; F12; Code[10]) { #R }
        field(13; F13; Text[30]) { #R }
        field(14; F14; Decimal) { #R }
        field(15; F15; Option) { OptionMembers = None,Alpha,Beta; #R }
        field(16; F16; Enum "N Kind") { #R }
        field(17; F17; Date) { #R }
        field(18; F18; DateTime) { #R }
    }
    keys { key(PK; "No.") { } }
}
table 95872 "N Two Src" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
table 95873 "N Two Tgt" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
table 95891 "N T LiveDate" { fields { field(1; "No."; Code[20]) { } field(7; F7; Date) { } } keys { key(PK; "No.") { } } }
"#;

const C: &str = r#"
table 95878 "C T LiveBool" { fields { field(1; "No."; Code[20]) { } field(7; F7; Boolean) { } } keys { key(PK; "No.") { } } }
"#;

const B: &str = r#"
table 95892 "X T BoolToCode" { fields { field(1; "No."; Code[20]) { } field(2; F2; Code[5]) { #R } } keys { key(PK; "No.") { } } }
table 95893 "X T LongCode" { fields { field(1; "No."; Code[20]) { } field(3; F3; Code[5]) { #R } } keys { key(PK; "No.") { } } }
table 95898 "X T LiveBool" { fields { field(1; "No."; Code[20]) { } field(7; F7; Boolean) { } } keys { key(PK; "No.") { } } }
table 95874 "X T Types"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(11; F11; Integer) { }
        field(12; F12; Code[10]) { }
        field(13; F13; Text[30]) { }
        field(14; F14; Decimal) { }
        field(15; F15; Option) { OptionMembers = None,Alpha,Beta; }
        field(16; F16; Enum "N Kind") { }
        field(17; F17; Date) { }
        field(18; F18; DateTime) { }
    }
    keys { key(PK; "No.") { } }
}
table 95875 "X T Flag" { fields { field(1; "No."; Code[20]) { } field(10; F10; Boolean) { } } keys { key(PK; "No.") { } } }
tableextension 95876 "X Two Src Ext" extends "N Two Src" { fields { field(9; F9; Boolean) { #R } field(10; F10; Boolean) { #R } } }
tableextension 95877 "X Two Tgt Ext" extends "N Two Tgt" { fields { field(9; F9; Boolean) { } } }
table 95900 "X S RemovedBool" { fields { field(1; "No."; Code[20]) { } field(7; F7; Boolean) { #R } } keys { key(PK; "No.") { } } }
table 95894 "X S RemovedInt" { fields { field(1; "No."; Code[20]) { } field(5; F5; Integer) { #R } } keys { key(PK; "No.") { } } }

codeunit 95895 T
{
    local procedure Source(var Src: Record "N Src")
    begin
        Src."No." := 'A'; Src.F2 := true; Src.F3 := 'ABCDEFGHIJ'; Src.F4 := '12'; Src.F5 := 4;
    end;

    procedure IntFromText(Skip: Boolean): Text
    var Src: Record "N Src"; Tgt: Record "N T IntFromText";
    begin
        Source(Src); Tgt."No." := 'T'; Tgt.TransferFields(Src, true, Skip); exit(Tgt."No.");
    end;

    procedure IntFromTextNoPk(Skip: Boolean): Text
    var Src: Record "N Src"; Tgt: Record "N T IntFromText";
    begin
        Source(Src); Tgt."No." := 'T'; Tgt.TransferFields(Src, false, Skip); exit(Tgt."No.");
    end;

    procedure BoolToCode10(): Text
    var Src: Record "N Src"; Tgt: Record "N T BoolToCode10";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure LongCode(): Text
    var Src: Record "N Src"; Tgt: Record "N T LongCode";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure IntSame(Skip: Boolean): Text
    var Src: Record "N Src"; Tgt: Record "N T IntSame";
    begin
        Source(Src); Tgt.TransferFields(Src, true, Skip); exit(Tgt."No.");
    end;

    procedure DecFromInt(): Text
    var Src: Record "N Src"; Tgt: Record "N T DecFromInt";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure TextFromText(): Text
    var Src: Record "N Src"; Tgt: Record "N T TextFromText";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure RemovedIntoLive(Skip: Boolean): Text
    var Src: Record "N S Removed"; Tgt: Record "N T Live";
    begin
        Src."No." := 'A'; Tgt."No." := 'T'; Tgt.F2 := 8; Tgt.F5 := 7;
        Tgt.TransferFields(Src, true, Skip);
        exit(Tgt."No." + ' ' + Format(Tgt.F2) + ' ' + Format(Tgt.F5));
    end;

    procedure RemovedInt(): Text
    var Src: Record "N S RemovedInt"; Tgt: Record "N T Live";
    begin
        Src."No." := 'A'; Tgt.F5 := 7; Tgt.TransferFields(Src); exit(Format(Tgt.F5));
    end;

    procedure RemovedDec(): Text
    var Src: Record "N S RemovedDec"; Tgt: Record "N T LiveDec";
    begin
        Src."No." := 'A'; Tgt.F6 := 7; Tgt.TransferFields(Src); exit(Format(Tgt.F6));
    end;

    procedure RemovedBoolSkip(): Text
    var Src: Record "N S RemovedBool"; Tgt: Record "N T LiveDate";
    begin
        Src."No." := 'A'; Tgt.F7 := 20240131D; Tgt.TransferFields(Src, true, true);
        exit(Tgt."No." + ' ' + Format(Tgt.F7, 0, 9));
    end;

    procedure CrossBoolToCode(): Text
    var Src: Record "N Src"; Tgt: Record "X T BoolToCode";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure CrossLongCode(): Text
    var Src: Record "N Src"; Tgt: Record "X T LongCode";
    begin
        Source(Src); Tgt.TransferFields(Src); exit(Tgt."No.");
    end;

    procedure CrossRemovedBool(Mode: Integer): Text
    var Src: Record "N S RemovedBool"; Tgt: Record "X T LiveBool";
    begin
        Src."No." := 'A'; Tgt."No." := 'T'; Tgt.F7 := true;
        case Mode of
            1: Tgt.TransferFields(Src);
            2: Tgt.TransferFields(Src, false);
            3: Tgt.TransferFields(Src, true, true);
            4: Tgt.TransferFields(Src, false, true);
        end;
        exit(Tgt."No." + ' ' + Format(Tgt.F7));
    end;

    procedure CrossTypes(Mode: Integer): Text
    var Src: Record "N S Types"; Tgt: Record "X T Types";
    begin
        Src."No." := 'A'; Tgt."No." := 'T';
        Tgt.F11 := 5; Tgt.F12 := 'KEEP'; Tgt.F13 := 'keep'; Tgt.F14 := 5.5; Tgt.F15 := Tgt.F15::Beta;
        Tgt.F16 := "N Kind"::Beta; Tgt.F17 := 20250605D; Tgt.F18 := CreateDateTime(20250605D, 120000T);
        case Mode of
            1: Tgt.TransferFields(Src);
            2: Tgt.TransferFields(Src, false);
            3: Tgt.TransferFields(Src, true, true);
            4: Tgt.TransferFields(Src, false, true);
        end;
        exit(Tgt."No." + ' ' + Format(Tgt.F11) + ' ' + Tgt.F12 + ' ' + Tgt.F13 + ' ' + Format(Tgt.F14) + ' ' + Format(Tgt.F15) + ' ' +
            Format(Tgt.F16) + ' ' + Format(Tgt.F17, 0, 9) + ' ' + Format(Tgt.F18, 0, 9));
    end;

    procedure CrossUnrelatedBool(): Text
    var Src: Record "N S RemovedBool"; Tgt: Record "C T LiveBool";
    begin
        Src."No." := 'A'; Tgt.F7 := true; Tgt.TransferFields(Src, false, true); exit(Format(Tgt.F7));
    end;

    procedure TwoExtFields(): Text
    var Src: Record "N Two Src"; Tgt: Record "N Two Tgt";
    begin
        Src."No." := 'A'; Tgt.F9 := true; Tgt.TransferFields(Src, false, true); exit(Format(Tgt.F9));
    end;

    procedure TwoExtFieldsMode(Mode: Integer): Text
    var Src: Record "N Two Src"; Tgt: Record "N Two Tgt";
    begin
        Src."No." := 'A'; Tgt."No." := 'T'; Tgt.F9 := true;
        case Mode of
            1: Tgt.TransferFields(Src);
            2: Tgt.TransferFields(Src, false);
            3: Tgt.TransferFields(Src, true, true);
            4: Tgt.TransferFields(Src, false, true);
        end;
        exit(Tgt."No." + ' ' + Format(Tgt.F9));
    end;

    procedure TargetAppRemovedExtField(): Text
    var Src: Record "N Two Src"; Tgt: Record "X T Flag";
    begin
        Src."No." := 'A'; Tgt.F10 := true; Tgt.TransferFields(Src, false, true); exit(Format(Tgt.F10));
    end;

    procedure CrossRemovedBoolReverse(): Text
    var Src: Record "X S RemovedBool"; Tgt: Record "N T LiveBool";
    begin
        Src."No." := 'A'; Tgt.F7 := true; Tgt.TransferFields(Src); exit(Format(Tgt.F7));
    end;

    procedure CrossRemovedInt(): Text
    var Src: Record "X S RemovedInt"; Tgt: Record "N T Live";
    begin
        Src."No." := 'A'; Tgt.F5 := 7; Tgt.TransferFields(Src); exit(Format(Tgt.F5));
    end;
}
"#;

fn built() -> al_testkit::Built {
    let (a, b) = (A.replace("#R", REMOVED), B.replace("#R", REMOVED));
    al_testkit::Built::new(al_testkit::compile_apps(vec![
        app("a", &[], &a),
        app("c", &[], &C.replace("#R", REMOVED)),
        app("b", &["a", "c"], &b),
    ]))
}

const FLAG: Assumption = Assumption::TransferFieldsRemovedField;

/// The result of `routine` and whether it marked the assumption.
fn run(b: &mut al_testkit::Built, routine: &str, args: Vec<Value>) -> (String, bool) {
    let (oi, ri) = b.routine_in("T", routine);
    take_hits();
    let (v, _) = b.call(oi, ri, args).unwrap_or_else(|e| panic!("{routine}: {e:?}"));
    (al_testkit::text(Ok(v)), take_hits().contains(&FLAG))
}

fn refused(b: &mut al_testkit::Built, routine: &str) -> String {
    refused_with(b, routine, vec![])
}

fn refused_with(b: &mut al_testkit::Built, routine: &str, args: Vec<Value>) -> String {
    let (oi, ri) = b.routine_in("T", routine);
    match b.call(oi, ri, args) {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

/// Measured pairs of one app: Text into a removed Integer with and without SkipFieldsNotMatchingType
/// (TransferFieldsRemovedField.al:548-568), a 10 character Code value into a removed Code[5] (:608), a removed Integer
/// and a removed Boolean source into live Integer fields, which keep their values (:710-802).
#[test]
fn measured_pairs_of_one_app_skip_the_removed_field_flagged() {
    let mut b = built();
    for skip in [false, true] {
        assert_eq!(
            run(&mut b, "IntFromText", vec![Value::Boolean(skip)]),
            ("A".into(), true)
        );
        assert_eq!(
            run(&mut b, "RemovedIntoLive", vec![Value::Boolean(skip)]),
            ("A 8 7".into(), true),
            "skip {skip}"
        );
    }
    assert_eq!(run(&mut b, "LongCode", vec![]), ("A".into(), true));
}

/// A removed Integer source field into a live Integer field: the target keeps its value
/// (TransferFieldsRemovedField.al:779 RemovedSource_SameType_Default). Main copied the removed field's 0 over it.
#[test]
fn a_removed_integer_source_leaves_a_live_integer_target_as_it_was() {
    let mut b = built();
    assert_eq!(run(&mut b, "RemovedInt", vec![]), ("7".into(), true));
}

/// Out of the measured pairs, main's answer stays: a copy into a removed target field of the very same type
/// (Integer with SkipFieldsNotMatchingType true, Text[30]) cannot fail and no reader sees the field; a removed Boolean source
/// against a live Date field with SkipFieldsNotMatchingType true is skipped as any field of another type
/// (corpus:"Test Record TransferFields"); across apps a removed Code[5] target against a Boolean source is skipped
/// as any field of another kind (corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_NoKey, corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_NoKey_FalseFlag, corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_WithKey, corpus:"LT Y38 TF XApp Tests"/XA_TF_Kinds_Skip, corpus:"LT Y38 TF XApp Tests"/XA_TF_Kinds_Modify). None of them is flagged.
#[test]
fn unmeasured_shapes_keep_main_s_answer_unflagged() {
    let mut b = built();
    assert_eq!(run(&mut b, "IntSame", vec![Value::Boolean(true)]), ("A".into(), false));
    assert_eq!(run(&mut b, "TextFromText", vec![]), ("A".into(), false));
    assert_eq!(run(&mut b, "RemovedBoolSkip", vec![]), ("A 2024-01-31".into(), false));
    assert_eq!(run(&mut b, "CrossBoolToCode", vec![]), ("A".into(), false));
}

/// Out of the measured pairs, where main copied a removed source field or raised an error: refused. Integer into a
/// removed Decimal (main: DB:TypeMisMatch), a removed Decimal source into a live Decimal (main: copied 0), across apps a
/// 10 character Code value into a removed Code[5] (main: the length error) and a removed Integer source into a live Integer
/// (main: copied 0).
#[test]
fn unmeasured_shapes_that_main_copied_or_failed_are_refused() {
    let mut b = built();
    for routine in ["DecFromInt", "RemovedDec", "CrossLongCode", "CrossRemovedInt"] {
        let why = refused(&mut b, routine);
        assert!(why.contains("ObsoleteState = Removed"), "{routine}: {why}");
    }
}

/// InitPrimaryKeyFields is part of the measured cell: Text into a removed Integer was measured with it true only
/// (TransferFieldsRemovedField.al:548, :568). With it false, main's answer stays: main's refusal of the type mismatch stays, the skip is
/// kept unflagged. Boolean into a removed Code[10] is no measured length (:428 is Code[5]): main's error is refused.
#[test]
fn an_unmeasured_init_primary_key_or_length_is_not_answered_by_the_assumption() {
    let mut b = built();
    let why = refused_with(&mut b, "IntFromTextNoPk", vec![Value::Boolean(false)]);
    assert!(
        why.starts_with("TransferFields across fields of different types"),
        "{why}"
    );
    assert_eq!(
        run(&mut b, "IntFromTextNoPk", vec![Value::Boolean(true)]),
        ("T".into(), false)
    );
    assert!(refused(&mut b, "BoolToCode10").contains("ObsoleteState = Removed"));
}

/// A removed Boolean source field of the app the target table's app depends on, into a live Boolean field: the target
/// keeps its value, with default arguments, with InitPrimaryKeyFields false and with both arguments true (corpus PR 1796,
/// record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al:562-574), flagged transferfields-removed-source-other-app
/// (al-runner issue 6924). Main refused all three. SkipFieldsNotMatchingType true with InitPrimaryKeyFields false, and a
/// source table of the app that depends on the target's, are not measured: refused as on main.
#[test]
fn a_removed_boolean_source_of_the_dependency_app_leaves_a_live_boolean_target() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "CrossRemovedBool");
    for (mode, want) in [(1, "A Yes"), (2, "T Yes"), (3, "A Yes")] {
        take_hits();
        let (v, _) = b
            .call(oi, ri, vec![Value::Integer(mode)])
            .unwrap_or_else(|e| panic!("mode {mode}: {e:?}"));
        assert_eq!(al_testkit::text(Ok(v)), want, "mode {mode}");
        assert_eq!(
            take_hits(),
            vec![Assumption::TransferFieldsRemovedSourceOtherApp],
            "mode {mode}"
        );
    }
    // The fourth form is the probe of corpus PR 2026's cell, flagged by its own entry.
    take_hits();
    assert_eq!(served(&mut b, "CrossRemovedBool", vec![Value::Integer(4)]), "T Yes");
    assert_eq!(take_hits(), vec![Assumption::TransferFieldsRemovedSourceTypes]);
}

/// The cells of corpus PR 2026 (record/transferfields-cross-app/TransferFieldsRemovedCrossApp2.al), flagged
/// transferfields-removed-source-types, whose entry lists them: a removed field of each type into a live field of the same type
/// in the app that depends on the source's, with the four argument forms; a removed Boolean field with the source's app
/// depending on the target's, with neither app depending on the other, with the two fields of a table extension of another app,
/// and with the removed field of the target's own table extension on the source's table.
#[test]
fn the_cells_of_the_second_probe_leave_the_live_target_field_flagged() {
    let mut b = built();
    for mode in 1..=4 {
        take_hits();
        let got = served(&mut b, "CrossTypes", vec![Value::Integer(mode)]);
        let keep = "5 KEEP keep 5.5 Beta Beta 2025-06-05 2025-06-05T12:00:00Z";
        assert_eq!(
            got,
            format!("{} {keep}", if [1, 3].contains(&mode) { "A" } else { "T" }),
            "mode {mode}"
        );
        assert_eq!(
            take_hits(),
            vec![Assumption::TransferFieldsRemovedSourceTypes],
            "mode {mode}"
        );
    }
    for (routine, want) in [
        ("CrossRemovedBoolReverse", "Yes"),
        ("CrossUnrelatedBool", "Yes"),
        ("TwoExtFields", "Yes"),
        ("TargetAppRemovedExtField", "Yes"),
    ] {
        take_hits();
        assert_eq!(served(&mut b, routine, vec![]), want, "{routine}");
        assert!(
            take_hits().contains(&Assumption::TransferFieldsRemovedSourceTypes),
            "{routine}"
        );
    }
}

/// Corpus PR 2026, TransferFieldsRemovedCrossApp3.al `H1*`: the two tables of one app, the two fields of table extensions of
/// another app, in all four argument forms. The layout is one measured whole: the fields of the other app are served with
/// the tables of one app (a field of the tables' own app is another layout).
#[test]
fn two_tables_of_one_app_with_ext_fields_of_another_app_serve_every_argument_form() {
    let mut b = built();
    for (mode, want) in [(1, "A Yes"), (2, "T Yes"), (3, "A Yes"), (4, "T Yes")] {
        take_hits();
        assert_eq!(
            served(&mut b, "TwoExtFieldsMode", vec![Value::Integer(mode)]),
            want,
            "mode {mode}"
        );
        assert_eq!(
            take_hits(),
            vec![Assumption::TransferFieldsRemovedSourceTypes],
            "mode {mode}"
        );
    }
}

fn served(b: &mut al_testkit::Built, routine: &str, args: Vec<Value>) -> String {
    let (oi, ri) = b.routine_in("T", routine);
    let (v, _) = b.call(oi, ri, args).unwrap_or_else(|e| panic!("{routine}: {e:?}"));
    al_testkit::text(Ok(v))
}

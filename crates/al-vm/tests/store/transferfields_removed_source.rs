//! TransferFields from a source field declared ObsoleteState = Removed into a live target field of the same number, source
//! and target of one app (al-runner issue 9782). Corpus PR 1743 (record/TransferFieldsRemovedOption.al:347-916) measured on
//! BC 27.5, 28.5 and 29.0 that nothing raises and the target field keeps its value; the cells run on the assumption
//! transferfields-removed-source. A cell the probe did not measure keeps main's refusal.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::AppSource;

const A: &str = r#"
enum 95880 "RS Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
enum 95881 "RS Other Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
table 95880 "RS Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(6; Kind; Enum "RS Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 95881 "RS Tgt"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; } field(6; Kind; Enum "RS Kind") { } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
table 95882 "RS Tgt Fewer"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha; } field(6; Kind; Enum "RS Other Kind") { } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 95883 "RS Tgt Order"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Beta,Alpha; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
table 95884 "RS Tgt Overlap"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
table 95885 "RS Tgt First"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = Zero,Red,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
table 95886 "RS Tgt Other"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Red,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
enum 95882 "RS Open Kind" { Extensible = true; value(0; None) { } value(1; Alpha) { } }
enum 95883 "RS Default Kind" { value(0; None) { } value(1; Alpha) { } }
enumextension 95884 "RS Dep Open Ext" extends "RS Dep Open Kind" { value(10; Extra) { } }
table 95887 "RS Src Open" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Open Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 95888 "RS Tgt Open" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Open Kind") { } } keys { key(PK; "No.") { } } }
table 95889 "RS Src Default" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Default Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 95890 "RS Tgt Default" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Default Kind") { } } keys { key(PK; "No.") { } } }
table 95891 "RS Src Dep" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Dep Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 95892 "RS Tgt Dep" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Dep Kind") { } } keys { key(PK; "No.") { } } }
table 95893 "RS Src Extended" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Dep Open Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 95894 "RS Tgt Extended" { fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "RS Dep Open Kind") { } } keys { key(PK; "No.") { } } }

codeunit 95883 T
{
    procedure Lists(Which: Integer): Text
    var Src: Record "RS Src"; Order: Record "RS Tgt Order"; Overlap: Record "RS Tgt Overlap"; First: Record "RS Tgt First"; Other: Record "RS Tgt Other";
    begin
        case Which of
            0: begin Other.Opt := Other.Opt::Blue; Other.TransferFields(Src, false); exit(Format(Other.Opt)); end;
            1: begin Order.Opt := Order.Opt::Beta; Order.TransferFields(Src, false); exit(Format(Order.Opt)); end;
            2: begin Overlap.Opt := Overlap.Opt::Blue; Overlap.TransferFields(Src, false); exit(Format(Overlap.Opt)); end;
            3: begin First.Opt := First.Opt::Blue; First.TransferFields(Src, false); exit(Format(First.Opt)); end;
        end;
    end;

    procedure Enums(Which: Integer): Text
    var
        SOpen: Record "RS Src Open"; TOpen: Record "RS Tgt Open";
        SDefault: Record "RS Src Default"; TDefault: Record "RS Tgt Default";
        SDep: Record "RS Src Dep"; TDep: Record "RS Tgt Dep";
        SExt: Record "RS Src Extended"; TExt: Record "RS Tgt Extended";
    begin
        case Which of
            0: begin TOpen.Kind := TOpen.Kind::Alpha; TOpen.TransferFields(SOpen, false); exit(Format(TOpen.Kind)); end;
            1: begin TDefault.Kind := TDefault.Kind::Alpha; TDefault.TransferFields(SDefault, false); exit(Format(TDefault.Kind)); end;
            2: begin TDep.Kind := TDep.Kind::Alpha; TDep.TransferFields(SDep, false); exit(Format(TDep.Kind)); end;
            3: begin TExt.Kind := TExt.Kind::Alpha; TExt.TransferFields(SExt, false); exit(Format(TExt.Kind)); end;
        end;
    end;

    procedure Same(Mode: Integer): Text
    var Src: Record "RS Src"; Tgt: Record "RS Tgt";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.Keep := 3; Tgt.Opt := Tgt.Opt::Beta; Tgt.Kind := Tgt.Kind::Beta;
        case Mode of
            0: Tgt.TransferFields(Src);
            2: Tgt.TransferFields(Src, false);
            3: Tgt.TransferFields(Src, true, true);
            4: Tgt.TransferFields(Src, false, true);
        end;
        exit(Tgt."No." + ' ' + Format(Tgt.Keep) + ' ' + Format(Tgt.Opt) + ' ' + Format(Tgt.Kind));
    end;

    procedure Fewer(): Text
    var Src: Record "RS Src"; Tgt: Record "RS Tgt Fewer";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.Opt := Tgt.Opt::Alpha;
        Tgt.TransferFields(Src, false);
        exit(Tgt."No." + ' ' + Format(Tgt.Opt));
    end;
}
"#;

/// A dependency app with the enums of another app than the tables: one closed, one open that app `a` extends.
const B: &str = r#"
enum 95890 "RS Dep Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } }
enum 95891 "RS Dep Open Kind" { Extensible = true; value(0; None) { } value(1; Alpha) { } }
"#;

fn built() -> al_testkit::Built {
    al_testkit::Built::new(al_testkit::compile_apps(vec![
        AppSource {
            id: "b".into(),
            name: "App b".into(),
            dependencies: vec![],
            files: vec![("b.al".into(), B.into())],
        },
        AppSource {
            id: "a".into(),
            name: "App a".into(),
            dependencies: vec!["b".into()],
            files: vec![("a.al".into(), A.into())],
        },
    ]))
}

/// The NP shape (TransferFieldsRemovedOption.al:347, InitPrimaryKeyFields false) and the other forms of the same members
/// (:374, :401, :428), with a removed Enum field of the same Enum next to it (:766, :793): the target keeps Beta, Keep is
/// copied, the primary key only without InitPrimaryKeyFields false. Each call is flagged.
#[test]
fn a_removed_option_source_field_leaves_the_target_field_on_an_assumption() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Same");
    for (mode, pk) in [(0, "A"), (2, "T"), (3, "A"), (4, "T")] {
        take_hits();
        let (v, _) = b
            .call(oi, ri, vec![Value::Integer(mode)])
            .unwrap_or_else(|e| panic!("mode {mode}: {e:?}"));
        assert_eq!(al_testkit::text(Ok(v)), format!("{pk} 5 Beta Beta"), "mode {mode}");
        assert!(
            take_hits().contains(&Assumption::TransferFieldsRemovedSource),
            "mode {mode} not flagged"
        );
    }
}

/// A target with fewer members and a removed Enum source into another Enum: cells PR 1743 did not measure. Refused as on main.
#[test]
fn a_removed_source_field_into_fewer_members_or_another_enum_is_refused() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Fewer");
    match b.call(oi, ri, vec![]) {
        Err(Signal::Unsupported(why)) => assert!(why.contains("ObsoleteState = Removed"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// As many members of other names, the first the same (TransferFieldsRemovedOption.al:844, `None,Alpha,Beta` into
/// `None,Red,Blue`): served and flagged. The same names in another order, a partial overlap and another first member are
/// lists PR 1743 did not measure: refused as on main.
#[test]
fn only_the_measured_list_of_other_names_is_served() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Lists");
    take_hits();
    let v = b.call(oi, ri, vec![Value::Integer(0)]).map(|(v, _)| v);
    assert_eq!(al_testkit::text(v), "Blue");
    assert!(take_hits().contains(&Assumption::TransferFieldsRemovedSource));
    for which in [1, 2, 3] {
        match b.call(oi, ri, vec![Value::Integer(which)]) {
            Err(Signal::Unsupported(why)) => assert!(why.contains("ObsoleteState = Removed"), "{which}: {why}"),
            other => panic!("list {which}: expected a refusal, got {other:?}"),
        }
    }
}

/// The probe's Enum is declared `Extensible = false`, of the tables' app, and no enumextension extends it
/// (TransferFieldsRemovedOption.al:16-18). One an enumextension extends and one of another app are not measured: refused as
/// on main. An open or default-extensible Enum of the tables' app that no enumextension extends is the EE cell of corpus PR
/// 2026 (TransferFieldsRemovedOptionEnum.al): served, flagged transferfields-removed-source-types.
#[test]
fn a_removed_enum_source_field_of_an_unmeasured_enum_is_refused() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Enums");
    for which in [0, 1] {
        take_hits();
        let v = b.call(oi, ri, vec![Value::Integer(which)]).map(|(v, _)| v);
        assert_eq!(al_testkit::text(v), "Alpha", "enum {which}");
        assert!(
            take_hits().contains(&Assumption::TransferFieldsRemovedSourceTypes),
            "enum {which} not flagged"
        );
    }
    for which in [2, 3] {
        match b.call(oi, ri, vec![Value::Integer(which)]) {
            Err(Signal::Unsupported(why)) => assert!(why.contains("ObsoleteState = Removed"), "{which}: {why}"),
            other => panic!("enum {which}: expected a refusal, got {other:?}"),
        }
    }
}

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

codeunit 95883 T
{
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

fn built() -> al_testkit::Built {
    al_testkit::Built::new(al_testkit::compile_apps(vec![AppSource {
        id: "a".into(),
        name: "App a".into(),
        dependencies: vec![],
        files: vec![("a.al".into(), A.into())],
    }]))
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

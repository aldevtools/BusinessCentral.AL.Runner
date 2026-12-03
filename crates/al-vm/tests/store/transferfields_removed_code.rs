//! TransferFields from a removed Code[10] source field into a live Code or Text target field of the same number, source
//! and target fields of one app. A probe on a local DE container measured that nothing raises and the target
//! keeps its value, for Code[20], Code[10], Code[5] and Text[30] in every argument form, on two tables of one app and on
//! table extension fields of one app on two tables of another app (Base Application's Customer into Contact). The cells
//! run on the assumption transferfields-removed-code; others keep main's refusal.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::AppSource;

/// The tables of the dependency app, which app `a` extends.
const B: &str = r#"
table 95900 "RC Cust" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 95901 "RC Cont" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
"#;

const A: &str = r#"
table 95902 "RC Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Removed; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(6; Long; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 95903 "RC Tgt C20" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[20]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 95904 "RC Tgt C10" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[10]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 95905 "RC Tgt C5" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[5]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 95906 "RC Tgt T30" { fields { field(1; "No."; Code[20]) { } field(5; F; Text[30]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 95907 "RC Tgt Long" { fields { field(1; "No."; Code[20]) { } field(6; F; Code[20]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 95908 "RC Tgt T50" { fields { field(1; "No."; Code[20]) { } field(5; F; Text[50]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }

tableextension 95900 "RC Cust Ext" extends "RC Cust"
{
    fields { field(50000; "Company No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}
tableextension 95901 "RC Cont Ext" extends "RC Cont"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}

codeunit 95900 T
{
    procedure Into(Target: Integer; Mode: Integer): Text
    var
        Src: Record "RC Src"; C20: Record "RC Tgt C20"; C10: Record "RC Tgt C10"; C5: Record "RC Tgt C5"; T30: Record "RC Tgt T30";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        case Target of
            0: begin C20."No." := 'T'; C20.F := 'KEEP'; case Mode of 0: C20.TransferFields(Src); 1: C20.TransferFields(Src, false); 2: C20.TransferFields(Src, true, true); 3: C20.TransferFields(Src, false, true); end; exit(C20."No." + ' ' + C20.F + ' ' + Format(C20.Keep)); end;
            1: begin C10."No." := 'T'; C10.F := 'KEEP'; case Mode of 0: C10.TransferFields(Src); 1: C10.TransferFields(Src, false); 2: C10.TransferFields(Src, true, true); 3: C10.TransferFields(Src, false, true); end; exit(C10."No." + ' ' + C10.F + ' ' + Format(C10.Keep)); end;
            2: begin C5."No." := 'T'; C5.F := 'KEEP'; case Mode of 0: C5.TransferFields(Src); 1: C5.TransferFields(Src, false); 2: C5.TransferFields(Src, true, true); 3: C5.TransferFields(Src, false, true); end; exit(C5."No." + ' ' + C5.F + ' ' + Format(C5.Keep)); end;
            3: begin T30."No." := 'T'; T30.F := 'KEEP'; case Mode of 0: T30.TransferFields(Src); 1: T30.TransferFields(Src, false); 2: T30.TransferFields(Src, true, true); 3: T30.TransferFields(Src, false, true); end; exit(T30."No." + ' ' + T30.F + ' ' + Format(T30.Keep)); end;
        end;
    end;

    procedure CustToCont(): Text
    var Cust: Record "RC Cust"; Cont: Record "RC Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        exit(Cont."No." + ' ' + Cont.Name + ' ' + Cont."Prior No.");
    end;

    procedure Unmeasured(Which: Integer)
    var Src: Record "RC Src"; Long: Record "RC Tgt Long"; T50: Record "RC Tgt T50";
    begin
        case Which of
            0: Long.TransferFields(Src);
            1: T50.TransferFields(Src);
        end;
    end;
}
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

/// Code[20], Code[10], Code[5] and Text[30] targets in four argument forms (`Mode`: 0 the default, 1
/// InitPrimaryKeyFields false, 2 true with SkipFieldsNotMatchingType, 3 false with it): the target keeps KEEP, Keep is
/// copied, the primary key only with InitPrimaryKeyFields true. Each call is flagged.
#[test]
fn a_removed_code_source_field_leaves_a_code_or_text_target_on_an_assumption() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Into");
    for target in 0..4 {
        for (mode, pk) in [(0, "A"), (1, "T"), (2, "A"), (3, "T")] {
            take_hits();
            let (v, _) = b
                .call(oi, ri, vec![Value::Integer(target), Value::Integer(mode)])
                .unwrap_or_else(|e| panic!("target {target} mode {mode}: {e:?}"));
            assert_eq!(
                al_testkit::text(Ok(v)),
                format!("{pk} KEEP 5"),
                "target {target} mode {mode}"
            );
            assert!(
                take_hits().contains(&Assumption::TransferFieldsRemovedCode),
                "target {target} mode {mode} not flagged"
            );
        }
    }
}

/// Table extension fields of one app on two tables of another app, as Base Application's Customer into Contact.
#[test]
fn a_removed_extension_field_leaves_the_other_tables_extension_field() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "CustToCont");
    take_hits();
    let v = b.call(oi, ri, vec![]).map(|(v, _)| v);
    assert_eq!(al_testkit::text(v), "C1 Probe KEEP");
    assert!(take_hits().contains(&Assumption::TransferFieldsRemovedCode));
}

/// A removed Code[20] source and a Text[50] target are cells the probe did not measure: refused as on main.
#[test]
fn an_unmeasured_code_cell_is_refused() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Unmeasured");
    for which in [0, 1] {
        match b.call(oi, ri, vec![Value::Integer(which)]) {
            Err(Signal::Unsupported(why)) => assert!(why.contains("ObsoleteState = Removed"), "{which}: {why}"),
            other => panic!("cell {which}: expected a refusal, got {other:?}"),
        }
    }
}

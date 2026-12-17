//! TransferFields from a removed Code or Text source field into a live Code or Text target field of the same number, the cells
//! of corpus PR 2067 (corpus-pr2067:"TFX TransferFields Text Code", al-runner issues 10194, 10187 and 10001): nothing raises and
//! the target keeps its value, on the assumption transferfields-removed-text-code. Every other cell keeps main's refusal.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::AppSource;

/// The tables of the dependency app, which app `a` extends (as Base Application's Customer and Contact, or Sales Invoice
/// Header and Sales Header), and a table with a removed field of this app.
const B: &str = r#"
table 95900 "RT Cust" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 95901 "RT Cont" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 95909 "RT Other Src"
{
    fields { field(1; "No."; Code[20]) { } field(5; Removed; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}
"#;

const A: &str = r#"
table 95902 "RT Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(11; C10; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(12; C20; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(13; T30; Text[30]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(14; T140; Text[140]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 95903 "RT Tgt Code5"
{
    fields { field(1; "No."; Code[20]) { } field(11; F11; Code[5]) { } field(12; F12; Code[5]) { } field(13; F13; Code[5]) { } field(14; F14; Code[5]) { } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}
table 95904 "RT Tgt Text2048"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(11; F11; Text[2048]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(12; F12; Text[2048]) { }
        field(13; F13; Text[2048]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(14; F14; Text[2048]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 95908 "RT Tgt Code20" { fields { field(1; "No."; Code[20]) { } field(11; F11; Code[20]) { } } keys { key(PK; "No.") { } } }
table 95905 "RT Tgt Int" { fields { field(1; "No."; Code[20]) { } field(11; F11; Integer) { } } keys { key(PK; "No.") { } } }
table 95906 "RT Tgt Date" { fields { field(1; "No."; Code[20]) { } field(13; F13; Date) { } } keys { key(PK; "No.") { } } }
table 95907 "RT Tgt Other" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[20]) { } } keys { key(PK; "No.") { } } }

tableextension 95900 "RT Cust Ext" extends "RT Cust"
{
    fields { field(50000; "Company No."; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}
tableextension 95901 "RT Cont Ext" extends "RT Cont"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}

codeunit 95900 T
{
    procedure Into(Target: Integer; Mode: Integer): Text
    var
        Src: Record "RT Src"; TempSrc: Record "RT Src" temporary; C5: Record "RT Tgt Code5"; T2k: Record "RT Tgt Text2048";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        TempSrc."No." := 'A'; TempSrc.Keep := 5; TempSrc.Insert();
        case Target of
            0:
                begin
                    C5."No." := 'T'; C5.F11 := 'K11'; C5.F12 := 'K12'; C5.F13 := 'K13'; C5.F14 := 'K14';
                    case Mode of 0: C5.TransferFields(Src); 1: C5.TransferFields(Src, false); 2: C5.TransferFields(Src, true, true); 3: C5.TransferFields(Src, false, true); 4: C5.TransferFields(TempSrc); end;
                    exit(C5."No." + ' ' + C5.F11 + C5.F12 + C5.F13 + C5.F14 + ' ' + Format(C5.Keep));
                end;
            1:
                begin
                    T2k."No." := 'T'; T2k.F11 := 'K11'; T2k.F12 := 'K12'; T2k.F13 := 'K13'; T2k.F14 := 'K14';
                    case Mode of 0: T2k.TransferFields(Src); 1: T2k.TransferFields(Src, false); 2: T2k.TransferFields(Src, true, true); 3: T2k.TransferFields(Src, false, true); 4: T2k.TransferFields(TempSrc); end;
                    exit(T2k."No." + ' ' + T2k.F11 + T2k.F12 + T2k.F13 + T2k.F14 + ' ' + Format(T2k.Keep));
                end;
        end;
    end;

    procedure CustToCont(): Text
    var Cust: Record "RT Cust"; Cont: Record "RT Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false);
        exit(Cont."No." + ' ' + Cont.Name + ' ' + Cont."Prior No.");
    end;

    procedure Unmeasured(Which: Integer)
    var
        Src: Record "RT Src"; TempSrc: Record "RT Src" temporary; Int: Record "RT Tgt Int"; Dt: Record "RT Tgt Date";
        Other: Record "RT Other Src"; Tgt: Record "RT Tgt Other"; C5: Record "RT Tgt Code5"; C20: Record "RT Tgt Code20";
    begin
        TempSrc."No." := 'A'; TempSrc.Insert();
        case Which of
            0: Int.TransferFields(Src);
            1: Dt.TransferFields(Src);
            2: Tgt.TransferFields(Other);
            3: C20.TransferFields(Src);
            4: C5.TransferFields(TempSrc, false);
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

/// Code[10], Code[20], Text[30] and Text[140] removed sources into Code[5] targets and into Text[2048] targets (two Pending),
/// in the probe's argument forms (`Mode`: 0 the default, 1 InitPrimaryKeyFields false, 2 true with SkipFieldsNotMatchingType,
/// 3 false with it, 4 a temporary source): every target keeps its value, Keep is copied, the primary key only with
/// InitPrimaryKeyFields true. Each call is flagged.
#[test]
fn removed_code_and_text_sources_leave_code_and_text_targets_on_an_assumption() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Into");
    for target in 0..2 {
        for (mode, pk) in [(0, "A"), (1, "T"), (2, "A"), (3, "T"), (4, "A")] {
            take_hits();
            let (v, _) = b
                .call(oi, ri, vec![Value::Integer(target), Value::Integer(mode)])
                .unwrap_or_else(|e| panic!("target {target} mode {mode}: {e:?}"));
            assert_eq!(
                al_testkit::text(Ok(v)),
                format!("{pk} K11K12K13K14 5"),
                "target {target} mode {mode}"
            );
            assert!(
                take_hits().contains(&Assumption::TransferFieldsRemovedTextCode),
                "target {target} mode {mode} not flagged"
            );
        }
    }
}

/// Code[20] table extension fields of one app on two tables of another app (the probe's Sales Invoice Header into Sales
/// Header), InitPrimaryKeyFields false.
#[test]
fn a_removed_extension_field_leaves_the_other_tables_extension_field() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "CustToCont");
    take_hits();
    let v = b.call(oi, ri, vec![]).map(|(v, _)| v);
    assert_eq!(al_testkit::text(v), "K1 Probe KEEP");
    assert!(take_hits().contains(&Assumption::TransferFieldsRemovedTextCode));
}

/// An Integer or Date target, a removed field of another app than the target's, a Code[10] source into a Code[20] target between
/// own tables (not the Customer and Contact extension pair, which is the shape of al-runner issue 10194 and is served) and a temporary source with other than the default arguments: cells the probe did not
/// measure, refused as on main (Integer and Date by main's type check, before the removed-field one).
#[test]
fn an_unmeasured_cell_is_refused() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T", "Unmeasured");
    for (which, why_part) in [
        (0, "different types"),
        (1, "different types"),
        (2, "ObsoleteState = Removed"),
        (3, "ObsoleteState = Removed"),
        (4, "ObsoleteState = Removed"),
    ] {
        match b.call(oi, ri, vec![Value::Integer(which)]) {
            Err(Signal::Unsupported(why)) => assert!(why.contains(why_part), "{which}: {why}"),
            other => panic!("cell {which}: expected a refusal, got {other:?}"),
        }
    }
}

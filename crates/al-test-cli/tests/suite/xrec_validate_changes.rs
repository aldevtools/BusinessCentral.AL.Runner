//! The xRec of a table procedure that the helper of an OnAfterValidateEvent subscriber calls after the record changed in the
//! running Validate (al-runner issue 9498, assumption `xrec-validate-changes`, corpus PR 1855 not pinned yet): the change
//! sequences the probe measured run through the assumption with the before-image; a longer or other sequence keeps main's
//! refusal.

use al_builtins::assumptions::Assumption::XrecValidateChanges as A;
use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 50320 "Z Cfg" { SingleInstance = true; var Mode: Integer; procedure SetMode(M: Integer) begin Mode := M; end; procedure Take(): Integer var M: Integer; begin M := Mode; Mode := 0; exit(M); end; }
table 50321 "Z Line"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "No."; Code[20]) { trigger OnValidate() begin "Profile Code" := 'NEW'; end; }
        field(3; Qty; Integer) { trigger OnValidate() begin end; }
        field(4; "Profile Code"; Code[20]) { }
        field(5; Seen; Code[20]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
    procedure Proc() begin Seen := xRec."Profile Code"; end;
}
codeunit 50322 "Z Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"Z Line", 'OnAfterValidateEvent', 'No.', false, false)]
    local procedure OnAfterValidateNo(var Rec: Record "Z Line"; var xRec: Record "Z Line"; CurrFieldNo: Integer)
    begin
        Helper(Rec, xRec);
    end;

    local procedure Helper(var Line: Record "Z Line"; var xLine: Record "Z Line")
    var
        Cfg: Codeunit "Z Cfg";
    begin
        case Cfg.Take() of
            1:
                Line.Init();
            2:
                begin
                    Line.Delete();
                    Line.Insert();
                end;
            3:
                begin
                    Line.Validate(Qty, 1);
                    Line.Validate(Qty, 2);
                end;
            4:
                begin
                    Line.Init();
                    Line.Modify();
                end;
            5:
                begin
                    Line.Validate(Qty, 1);
                    Line.Modify();
                    Line.Get(Line."Entry No.");
                end;
            6:
                begin
                    Line.Delete();
                    Line.Insert();
                    Line.Modify();
                end;
            7:
                begin
                    Line.Validate(Qty, 1);
                    Line.Modify();
                    Line.Validate(Qty, 2);
                    Line.Modify();
                    Line.Get(Line."Entry No.");
                    Line.Modify();
                end;
            8:
                begin
                    Line.Validate(Qty, 1);
                    Line.Rename(2);
                end;
            9:
                begin
                    Line.Validate(Qty, 1);
                    Line.Validate("No.", 'Z');
                end;
            10:
                begin
                    Line.Init();
                    Line.Modify();
                    Line.Validate(Qty, 1);
                end;
            11:
                begin
                    Line.Modify();
                    Line.Init();
                    Line.Validate(Qty, 1);
                end;
            12:
                begin
                    Line.Validate(Qty, 1);
                    Line.Validate(Qty, 2);
                    Line.Validate(Qty, 3);
                    Line.Validate(Qty, 4);
                    Line.Validate(Qty, 5);
                    Line.Validate(Qty, 6);
                end;
            13:
                begin
                    Line.Validate(Qty, 1);
                    Line.Validate(Qty, 2);
                    Line.Validate(Qty, 3);
                end;
        end;
        Line.Proc();
    end;
}
codeunit 50323 "Z Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    [Test] procedure Init() begin Run(1); end;
    [Test] procedure DeleteInsert() begin Run(2); end;
    [Test] procedure ValidateTwice() begin Run(3); end;
    [Test] procedure InitModify() begin Run(4); end;
    [Test] procedure ValidateModifyGet() begin Run(5); end;
    [Test] procedure DeleteInsertModify() begin Run(6); end;
    [Test] procedure SixTouches() begin Run(7); end;
    [Test] procedure ValidateRename() begin Run(8); end;
    [Test] procedure ValidateNestedSame() begin Run(9); end;
    [Test] procedure InitModifyValidate() begin Run(10); end;
    [Test] procedure ModifyInitValidate() begin Run(11); end;
    [Test] procedure ValidateSix() begin Run(12); end;
    [Test] procedure ValidateThreeTimes() begin Run(13); end;

    local procedure Run(M: Integer)
    var
        Line: Record "Z Line";
        Cfg: Codeunit "Z Cfg";
    begin
        Line.DeleteAll();
        Line."Entry No." := 1; Line."No." := 'X'; Line."Profile Code" := 'OLD'; Line.Insert();
        Cfg.SetMode(M);
        Line.Validate("No.", 'Y');
        if Line.Seen <> 'OLD' then Error('xRec %1', Line.Seen);
    end;
}
"#;

fn run() -> Vec<(String, Outcome)> {
    let l = al_testkit::compile_apps(vec![al_testkit::app(SRC)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "Z Tests")
        .expect("Z Tests");
    let mut hits = Vec::new();
    let o = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    o.into_iter()
        .map(|(name, outcome)| {
            let flagged = hits.iter().any(|(n, h)| *n == name && h.contains(&A));
            let outcome = match outcome {
                Outcome::Pass if flagged => Outcome::Pass,
                Outcome::Pass => Outcome::Fail("a clean pass".into()),
                other => other,
            };
            (name, outcome)
        })
        .collect()
}

/// XRecTableProcAfterValidateChanges.al `Helper_Init`, `Helper_DeleteInsert`, `Helper_ValidateChain` (two Validates),
/// `Seq_Helper_InitModifyValidate` and `Seq_Helper_ValidateFour` (six Validates): the before-image, flagged. A sequence in
/// an order no cell measures (Init, Modify alone; Modify, Init, Validate; three Validates), Delete, Rename or a nested
/// Validate of the same field inside a sequence, and the unmeasured counts keep main's refusal.
#[test]
fn only_the_measured_change_sequences_read_the_before_image() {
    let got: Vec<(String, bool)> = run()
        .into_iter()
        .map(|(n, o)| {
            let served = matches!(o, Outcome::Pass);
            assert!(served || matches!(o, Outcome::NotRun(_)), "{n}: {o:?}");
            (n, served)
        })
        .collect();
    let want = [
        ("Init", true),
        ("DeleteInsert", true),
        ("ValidateTwice", true),
        ("InitModify", false),
        ("ValidateModifyGet", true),
        ("DeleteInsertModify", false),
        ("SixTouches", false),
        ("ValidateRename", false),
        ("ValidateNestedSame", false),
        ("InitModifyValidate", true),
        ("ModifyInitValidate", false),
        ("ValidateSix", true),
        ("ValidateThreeTimes", false),
    ];
    let want: Vec<(String, bool)> = want.iter().map(|(n, s)| (n.to_string(), *s)).collect();
    assert_eq!(got, want);
}

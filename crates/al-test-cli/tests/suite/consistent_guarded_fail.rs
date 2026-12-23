//! The guarded Codeunit.Run ends of corpus PR 1586 (ConsistentGuardedRunFail.al, codeunit 88974, section (2); al-runner
//! issue 8970) and their record-argument twins of corpus PR 1590 (ConsistentGuardedRunRecFail.al) that pass flagged with
//! `guarded-run-consistent-fail`, the filtered record arguments of corpus PR 1598 (ConsistentGuardedRunRecFiltered.al), and
//! the neighbors of each that stay refused.

use super::y48_platform_probes::outcomes_with_hits;
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 50130 "F X" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50131 "F Y" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50130 "F Steps" { SingleInstance = true; var S: Text;
    procedure Set(T: Text) begin S := T; end;
    procedure Get(): Text begin exit(S); end; }
codeunit 50131 "F Inner" { trigger OnRun() begin DoSteps(); end;
    var G: Record "F X";
    procedure DoSteps() var St: Codeunit "F Steps"; XA: Record "F X"; XB: Record "F X"; XC: Record "F X"; XD: Record "F X";
        YA: Record "F Y"; YC: Record "F Y"; T: Record "F X" temporary; I: Integer; Step: Text;
    begin
        foreach Step in St.Get().Split(',') do
            case Step of
                'startx': StartX();
                'fxa': XA.Consistent(false); 'fxc': XC.Consistent(false); 'txa': XA.Consistent(true);
                'txb': XB.Consistent(true); 'fxb': XB.Consistent(false); 'txd': XD.Consistent(true); 'txc': XC.Consistent(true); 'tya': YA.Consistent(true); 'fya': YA.Consistent(false); 'fyc': YC.Consistent(false);
                'fxg': G.Consistent(false); 'ftmp': T.Consistent(false);
                'err': Error('inner failed');
                'div': begin I := 0; I := 1 div I; end;
                'fielderr': begin YA.Init(); YA.FieldError(Id, 'must be set'); end;
                'commit': Commit();
                'nested': if Codeunit.Run(Codeunit::"F Wrap") then;
            end;
    end;
    local procedure StartX() var X: Record "F X"; begin X.Consistent(false); end; }
codeunit 50132 "F Rec Inner" { TableNo = "F Y"; trigger OnRun() var I: Codeunit "F Inner"; begin I.DoSteps(); end; }
table 50132 "F Z" { fields { field(1; Id; Integer) { } field(2; "Date Filter"; Date) { FieldClass = FlowFilter; } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50135 "F Z Inner" { TableNo = "F Z"; trigger OnRun() var I: Codeunit "F Inner"; begin I.DoSteps(); end; }
codeunit 50137 "F Zf Inner" { TableNo = "F Z"; trigger OnRun() var I: Codeunit "F Inner"; begin Rec.SetRange(Id, 2); I.DoSteps(); end; }
codeunit 50138 "F Zg Inner" { TableNo = "F Z"; trigger OnRun() var I: Codeunit "F Inner"; begin Rec.FilterGroup(2); I.DoSteps(); end; }
codeunit 50140 "F X Mark Inner" { TableNo = "F X"; trigger OnRun() var I: Codeunit "F Inner"; begin Rec.Consistent(false); I.DoSteps(); end; }
codeunit 50136 "F X Inner" { TableNo = "F X"; trigger OnRun() var I: Codeunit "F Inner"; begin I.DoSteps(); end; }
codeunit 50133 "F Wrap" { trigger OnRun() var St: Codeunit "F Steps"; begin St.Set('startx,fya,fyc,err'); Codeunit.Run(Codeunit::"F Inner"); end; }
codeunit 50000 T { Subtype = Test;
  local procedure Fails(Steps: Text) var St: Codeunit "F Steps"; begin
    Commit(); St.Set(Steps); if Codeunit.Run(Codeunit::"F Inner") then Error('run succeeded'); Commit(); end;
  local procedure Ends(Steps: Text) var St: Codeunit "F Steps"; Ok: Boolean; begin
    Commit(); St.Set(Steps); asserterror Ok := Codeunit.Run(Codeunit::"F Inner"); Error(GetLastErrorCode()); end;
  [Test] procedure HeldAgainFails() begin Fails('startx,fya,fyc,err'); end;
  [Test] procedure ReleasedHeldFails() begin Fails('startx,txb,fya,err'); end;
  [Test] procedure AgainHeldFails() begin Fails('fxa,txb,fxc,fya,err'); end;
  [Test] procedure FieldErrorFails() var St: Codeunit "F Steps"; begin
    Commit(); St.Set('fxg,fielderr'); if Codeunit.Run(Codeunit::"F Inner") then Error('run succeeded');
    if GetLastErrorCode() <> 'NCLCSRTS:TableErrorStr' then Error(GetLastErrorCode()); Commit(); end;
  [Test] procedure HeldAgainEnds() begin Ends('startx,fya,fyc'); end;
  [Test] procedure AgainHeldEnds() begin Ends('fxa,txb,fxc,fya'); end;
  [Test] procedure AgainLiftedByTrueEnds() begin Ends('fxa,txb,fxc,fya,txa,tya'); end;
  [Test] procedure AgainLiftedByAgainTrueEnds() begin Ends('fxa,txb,fxc,fya,txc,tya'); end;
  local procedure RecFails(Kind: Text; Steps: Text) var St: Codeunit "F Steps"; Z: Record "F Z"; X: Record "F X"; TX: Record "F X" temporary; TY: Record "F Y" temporary; Y: Record "F Y"; Ok: Boolean; begin
    Commit(); St.Set(Steps);
    case Kind of
      'z': Ok := Codeunit.Run(Codeunit::"F Z Inner", Z);
      'zfilter': begin Z.SetRange(Id, 1); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'zgroup2': begin Z.FilterGroup(2); Z.SetRange(Id, 1); Z.FilterGroup(0); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'zor': begin Z.SetFilter(Id, '1|2'); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'zinnerfilter': Ok := Codeunit.Run(Codeunit::"F Zf Inner", Z);
      'zinnergroup': Ok := Codeunit.Run(Codeunit::"F Zg Inner", Z);
      'zflowfilter': begin Z.SetRange("Date Filter", 20260101D); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'zmarked': begin Z.Id := 1; Z.Insert(); Commit(); Z.Mark(true); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'tmpyfilter': begin TY.Id := 1; TY.Insert(); TY.SetRange(Id, 1); Ok := Codeunit.Run(Codeunit::"F Rec Inner", TY); end;
      'ysetrange': begin Y.SetRange(Id, 1); Ok := Codeunit.Run(Codeunit::"F Rec Inner", Y); end;
      'xmarked': begin X.Id := 1; X.Insert(); Commit(); X.Mark(true); X.MarkedOnly(true); Ok := Codeunit.Run(Codeunit::"F X Inner", X); end;
      'x': Ok := Codeunit.Run(Codeunit::"F X Inner", X);
      'xmark': Ok := Codeunit.Run(Codeunit::"F X Mark Inner", X);
      'zgroup2nofilter': begin Z.FilterGroup(2); Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'tmp': begin TX.Id := 1; TX.Insert(); Ok := Codeunit.Run(Codeunit::"F X Inner", TX); end;
    end;
    if Ok then Error('run succeeded'); Commit(); end;
  local procedure RecEnds(Kind: Text; Steps: Text) var St: Codeunit "F Steps"; Z: Record "F Z"; X: Record "F X"; TX: Record "F X" temporary; Ok: Boolean; begin
    Commit(); St.Set(Steps);
    case Kind of
      'z': asserterror Ok := Codeunit.Run(Codeunit::"F Z Inner", Z);
      'zfilter': begin Z.SetRange(Id, 1); asserterror Ok := Codeunit.Run(Codeunit::"F Z Inner", Z); end;
      'x': asserterror Ok := Codeunit.Run(Codeunit::"F X Inner", X);
      'tmp': begin TX.Id := 1; TX.Insert(); asserterror Ok := Codeunit.Run(Codeunit::"F X Inner", TX); end;
    end;
    Error(GetLastErrorCode()); end;
  [Test] procedure RecUnmarkedHeldAgainFails() begin RecFails('z', 'startx,fya,fyc,err'); end;
  [Test] procedure RecUnmarkedAgainHeldEnds() begin RecEnds('z', 'fxa,txb,fxc,fya'); end;
  [Test] procedure RecMarkedHeldAgainFails() begin RecFails('x', 'startx,fya,fyc,err'); end;
  [Test] procedure RecMarkedReleasedHeldFails() begin RecFails('x', 'startx,txb,fya,err'); end;
  [Test] procedure RecMarkedAgainLiftedEnds() begin RecEnds('x', 'fxa,txb,fxc,fya,txa,tya'); end;
  [Test] procedure RecTemporaryHeldAgainFails() begin RecFails('tmp', 'startx,fya,fyc,err'); end;
  [Test] procedure RecTemporaryHeldAgainEnds() begin RecEnds('tmp', 'startx,fya,fyc'); end;
  [Test] procedure RecFilteredHeldHeldEnds() begin RecEnds('zfilter', 'fxa,fya'); end;
  [Test] procedure ReleasedAloneFails() begin Fails('startx,txb,err'); end;
  [Test] procedure AgainAloneFails() begin Fails('fya,fyc,err'); end;
  [Test] procedure HeldAgainOtherCode() begin Fails('startx,fya,fyc,div'); end;
  [Test] procedure FieldErrorTwoMarks() begin Fails('fxg,fya,fielderr'); end;
  [Test] procedure HeldHeldEndsAfterTemporary() begin Ends('fxa,ftmp,fya'); end;
  [Test] procedure AgainThenCommit() begin Fails('fya,fyc,commit'); end;
  [Test] procedure HeldAgainNested() begin Fails('nested,err'); end;
  [Test] procedure HeldAgainRecordArgument() var St: Codeunit "F Steps"; Y: Record "F Y"; Ok: Boolean; begin
    Commit(); St.Set('startx,fya,fyc,err'); Ok := Codeunit.Run(Codeunit::"F Rec Inner", Y); end;
  [Test] procedure HeldAgainCallerMark() var St: Codeunit "F Steps"; Y: Record "F Y"; Ok: Boolean; begin
    Commit(); Y.Consistent(false); St.Set('startx,fya,fyc,err'); asserterror Ok := Codeunit.Run(Codeunit::"F Inner"); end;
  [Test] procedure RecTemporaryAgainHeldFails() begin RecFails('tmp', 'fxa,txb,fxc,fya,err'); end;
  [Test] procedure RecFilteredHeldAgainFails() begin RecFails('zfilter', 'startx,fya,fyc,err'); end;
  [Test] procedure RecUnmarkedFieldError() begin RecFails('z', 'fxg,fielderr'); end;
  [Test] procedure RecFilteredHeldHeldFails() begin RecFails('zfilter', 'fxa,fya,err'); end;
  [Test] procedure RecFilteredHeldHeldCommit() begin RecFails('zfilter', 'fxa,fya,commit'); end;
  [Test] procedure RecMarkedOnlyHeldAgainFails() begin RecFails('xmarked', 'startx,fya,fyc,err'); end;
  [Test] procedure RecSecondSetRangeHeldAgainFails() begin RecFails('ysetrange', 'startx,fya,fyc,err'); end;
  [Test] procedure RecFilterGroup2HeldAgainFails() begin RecFails('zgroup2', 'startx,fya,fyc,err'); end;
  [Test] procedure RecFilterOrValuesHeldAgainFails() begin RecFails('zor', 'startx,fya,fyc,err'); end;
  [Test] procedure RecFilterSetByInnerHeldAgainFails() begin RecFails('zinnerfilter', 'startx,fya,fyc,err'); end;
  [Test] procedure RecFilteredTemporarySecondHeldAgainFails() begin RecFails('tmpyfilter', 'startx,fya,fyc,err'); end;
  [Test] procedure RecMarkedByOtherVariableFails() begin RecFails('x', 'fxa,err'); end;
  [Test] procedure RecFilteredFieldError() begin RecFails('zfilter', 'fxg,fielderr'); end;
  [Test] procedure HeldHeldCommitNoRecord() begin Fails('fxa,fya,commit'); end;
  // Fix round 1: a mark a temporary variable set; the releaser marking again; Consistent(true) on a mark marked again by a
  // variable other than the setter and the one that marked it again; a FlowFilter range; marked rows without MarkedOnly; a
  // filter group the inner codeunit leaves changed.
  [Test] procedure TemporarySetterHeldAgainFails() begin Fails('ftmp,fya,fyc,err'); end;
  [Test] procedure TemporarySetterMarkedAgainFails() begin Fails('ftmp,fxa,fya,err'); end;
  [Test] procedure ReleaserMarksAgainFails() begin Fails('fxa,txb,fxb,fya,err'); end;
  [Test] procedure RecFlowFilterSingleValueHeldAgainFails() begin RecFails('zflowfilter', 'startx,fya,fyc,err'); end;
  [Test] procedure RecMarkedRowNoMarkedOnlyHeldAgainFails() begin RecFails('zmarked', 'startx,fya,fyc,err'); end;
  [Test] procedure RecFilterGroupLeftByInnerHeldAgainFails() begin RecFails('zinnergroup', 'startx,fya,fyc,err'); end;
  // Fix round 2: the argument marks its own table and a second mark follows (the probe measures it only alone); the caller's
  // filter group is 2 with no filter.
  [Test] procedure RecXArgMarksThenHeldFails() begin RecFails('xmark', 'fya,err'); end;
  [Test] procedure RecXArgMarksThenHeldAgainFails() begin RecFails('xmark', 'fya,fyc,err'); end;
  [Test] procedure RecCallerGroupTwoNoFilterHeldAgainFails() begin RecFails('zgroup2nofilter', 'startx,fya,fyc,err'); end;
}
// The successful runs of fix round 1, in a codeunit of their own: an earlier refused test of a codeunit turns a later
// failing one into not run.
codeunit 50001 T2 { Subtype = Test;
  local procedure Ends(Steps: Text) var St: Codeunit "F Steps"; Ok: Boolean; begin
    Commit(); St.Set(Steps); asserterror Ok := Codeunit.Run(Codeunit::"F Inner"); Error(GetLastErrorCode()); end;
  [Test] procedure TemporarySetterHeldAgainEnds() begin Ends('ftmp,fya,fyc'); end;
  [Test] procedure ReleaserTrueOnAgainEnds() begin Ends('fxa,txb,fxc,fya,txb,tya'); end;
  [Test] procedure OtherTrueOnAgainEnds() begin Ends('fxa,txb,fxc,fya,txd,tya'); end;
}
"#;

#[test]
fn guarded_run_fail_probe_shapes() {
    let o = outcomes_with_hits(SRC, "T");
    let get = |name: &str| {
        o.iter()
            .find(|(n, _, _)| n == name)
            .map(|(_, out, hits)| (out.clone(), hits.contains(&Assumption::GuardedRunConsistentFail)))
            .unwrap_or_else(|| panic!("{name} in {o:?}"))
    };
    // A failed run drops its marks: held then marked again (Inner_StartX_MarkYByA_MarkYByC_Fails), released then held
    // (Inner_StartX_TrueXByB_MarkYByA_Fails), marked again then held (Inner_MarkXByA_TrueXByB_MarkXByC_MarkYByA_Fails), a
    // FieldError after a global's mark (Inner_MarkGlobal_FieldError).
    for name in [
        "HeldAgainFails",
        "ReleasedHeldFails",
        "AgainHeldFails",
        "FieldErrorFails",
        // The same with a record argument of corpus PR 1590 (ConsistentGuardedRunRecFail.al RecZ_StartX_MarkYByA_MarkYByC_Fails,
        // RecX_StartX_MarkYByA_MarkYByC_Fails, RecX_StartX_TrueXByB_MarkYByA_Fails, RecTemp_StartX_MarkYByA_MarkYByC_Fails).
        "RecUnmarkedHeldAgainFails",
        "RecMarkedHeldAgainFails",
        "RecMarkedReleasedHeldFails",
        "RecTemporaryHeldAgainFails",
        // Record arguments of corpus PR 1598 (ConsistentGuardedRunRecFiltered.al): RecY_NoFilter_StartX_MarkYByA_MarkYByC_Fails
        // (the table marked second), RecZ_SetRangeKey_StartX_MarkYByA_MarkYByC_Fails, RecZ_SetRangeKey_StartX_MarkYByA_Fails,
        // RecZ_SetRangeKey_MarkXByA_MarkYByA_PlainCommit (a Commit inside the run fails it),
        // RecX_MarkedOnly_StartX_MarkYByA_MarkYByC_Fails, RecY_SetRangeKey_StartX_MarkYByA_MarkYByC_Fails.
        "HeldAgainRecordArgument",
        "RecFilteredHeldAgainFails",
        "RecFilteredHeldHeldCommit",
        "RecMarkedOnlyHeldAgainFails",
        "RecSecondSetRangeHeldAgainFails",
    ] {
        assert_eq!(get(name), (Outcome::Pass, true), "{name}");
    }
    // A successful run with a mark marked again raises (Inner_StartX_MarkYByA_MarkYByC_Ends,
    // Inner_MarkXByA_TrueXByB_MarkXByC_MarkYByA_Ends, Inner_MarkXByA_TrueXByB_MarkXByC_TrueXByA_TrueYByA_Ends, _TrueXByC_TrueYByA_Ends).
    for name in [
        "HeldAgainEnds",
        "AgainHeldEnds",
        "AgainLiftedByTrueEnds",
        "AgainLiftedByAgainTrueEnds",
        // RecZ_MarkXByA_TrueXByB_MarkXByC_MarkYByA_Ends, RecX_MarkXByA_TrueXByB_MarkXByC_TrueXByA_TrueYByA_Ends,
        // RecTemp_StartX_MarkYByA_MarkYByC_Ends.
        "RecUnmarkedAgainHeldEnds",
        "RecMarkedAgainLiftedEnds",
        "RecTemporaryHeldAgainEnds",
    ] {
        assert_eq!(
            get(name),
            (Outcome::Fail("DB:TableInConsistent".into()), true),
            "{name}"
        );
    }
    // Two held marks and a record argument of a table no mark names, filtered: main's guarded-run-consistent-end shapes, which
    // corpus PR 1598 now measures with a filter too (RecZ_SetRangeKey_StartX_MarkYByA_Fails, RecZ_SetRangeKey_StartX_MarkYByA_Ends).
    assert_eq!(get("RecFilteredHeldHeldFails").0, Outcome::Pass);
    assert_eq!(
        get("RecFilteredHeldHeldEnds").0,
        Outcome::Fail("DB:TableInConsistent".into())
    );
    // The argument marks its table and one other database variable marks a second table, no re-mark: corpus
    // errors/ConsistentGuardedRunRecFail.al RecX_ModifyRec_MarkRec_MarkYByA_Fails (steps `modrec,frec,fya,err`); the Modify of
    // the argument is not tracked, so this runs as that shape, also through guarded-run-consistent-arg (al-runner issue 9157).
    assert_eq!(get("RecXArgMarksThenHeldFails").0, Outcome::Pass);
    // A caller mark held as the guarded run starts: the run raises before OnRun runs, a pass of the asserterror with no
    // id of its own (errors/ConsistentGuardedRunRecArg.al NoRec_CallerMarks_Fails :3393); an earlier refused test of this
    // codeunit adds `ran-after-refused-step`.
    let (_, out, hits) = o.iter().find(|(n, _, _)| n == "HeldAgainCallerMark").unwrap();
    assert_eq!(out, &Outcome::Pass);
    assert_eq!(hits, &vec![Assumption::RanAfterRefusedStep], "HeldAgainCallerMark");
    let refused = |name: &str, text: &str| match get(name).0 {
        Outcome::NotRun(why) => assert!(why.contains(text), "{name}: {why}"),
        other => panic!("{name}: {other:?}"),
    };
    // One fact flipped from a cell each: the list of marks, the error code, the record argument (a temporary record in a
    // shape PR 1590 does not measure with one, a record with the FieldError, a filter in filter group 2, another SetFilter
    // pattern, a filter the inner codeunit sets, a filtered temporary record of the table marked second, a mark on the
    // argument's table by another variable), nesting, a temporary variable in the sequence, a Commit inside a
    // run without a record argument.
    for name in [
        "ReleasedAloneFails",
        "AgainAloneFails",
        "HeldAgainOtherCode",
        "FieldErrorTwoMarks",
        "HeldHeldEndsAfterTemporary",
        "HeldAgainNested",
        "RecTemporaryAgainHeldFails",
        "RecUnmarkedFieldError",
        "RecFilterGroup2HeldAgainFails",
        "RecFilterOrValuesHeldAgainFails",
        "RecFilterSetByInnerHeldAgainFails",
        "RecFilteredTemporarySecondHeldAgainFails",
        "RecMarkedByOtherVariableFails",
        "RecFilteredFieldError",
        "HeldHeldCommitNoRecord",
        // A mark a temporary variable set, outside the argument-marks-its-own-table cells; the releaser marking again;
        // Consistent(true) on a mark marked again by a third database variable or by the releaser; a single-value range on a
        // FlowFilter field; marked rows without MarkedOnly; a filter group the inner codeunit changes.
        "TemporarySetterHeldAgainFails",
        "TemporarySetterMarkedAgainFails",
        "RecFlowFilterSingleValueHeldAgainFails",
        "RecMarkedRowNoMarkedOnlyHeldAgainFails",
        "RecFilterGroupLeftByInnerHeldAgainFails",
        // Fix round 2: the argument marks its own table, then a second mark; a caller filter group 2 without a filter.
        "RecXArgMarksThenHeldAgainFails",
        "RecCallerGroupTwoNoFilterHeldAgainFails",
    ] {
        refused(name, "in a shape no probe measured");
    }
    // The releaser marking again: not measured.
    refused("ReleaserMarksAgainFails", "in a shape no probe measured");
    // A Commit inside the run while a mark is marked again raises (corpus PR 2622, M_ff_u); that run's end is not measured.
    refused("AgainThenCommit", "in a shape no probe measured");
}

/// The successful runs of fix round 1, each refused: a mark a temporary variable set, Consistent(true) on a mark marked again
/// from the releaser or from a third database variable. Their own codeunit: a refused test turns the later failing tests of
/// its codeunit into not run, so the first refusal names the shape and the others follow it.
#[test]
fn guarded_run_fail_unmeasured_success_shapes() {
    let o = outcomes_with_hits(SRC, "T2");
    let names: Vec<&str> = o.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(
        names,
        [
            "TemporarySetterHeldAgainEnds",
            "ReleaserTrueOnAgainEnds",
            "OtherTrueOnAgainEnds"
        ]
    );
    for (name, out, _) in &o {
        assert!(matches!(out, Outcome::NotRun(_)), "{name}: {out:?}");
    }
    assert!(
        matches!(&o[0].1, Outcome::NotRun(why) if why.contains("in a shape no probe measured")),
        "{o:?}"
    );
}

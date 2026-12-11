//! What the OnAfterGetRecord of a ListPart's page extension does while the part reads its rows again after its host asked
//! `CurrPage.Update(false)`, at the refill and at the host's close read (`part_refill_from_host.rs` `extension_reads_watched`,
//! `pages/watched_calls.rs`): what probe PR 2155 measures runs as anywhere; an error, and a call BC's client answers that it
//! does not measure, refuse (al-runner PR 10521, review round 3).

use super::part_refill_extension_gates::with_part_extension;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

const EFFECTS: &str = r##"
codeunit 50168 "Wide Day Effect"
{
    SingleInstance = true;

    var
        EffectMode: Integer;

    procedure SetMode(NewMode: Integer)
    begin
        EffectMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(EffectMode);
    end;
}

report 50171 "Wide Day Effect Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Log.Add('XP');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

codeunit 50169 T6
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";
        Effect: Codeunit "Wide Day Effect";

    // The refill on the Trap route, the extension's trigger doing what Effect mode Mode says once: at the refill, or at the
    // close read when AtClose.
    procedure RefillEffect(Mode: Integer; AtClose: Boolean): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Ext Refill Host";
        Observed: Text;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"Wide Day Ext Refill Host", HostRow);
        Log.Take();
        if not AtClose then
            Effect.SetMode(Mode);
        Host.RefillCode.SetValue('R');
        if AtClose then
            Effect.SetMode(Mode);
        Observed := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Effect.SetMode(0);
        exit(Observed + ' close=' + Log.Take());
    end;
}
"##;

/// The extension's trigger: mode 0 logs only (the cells); any other runs once, then logs `XE`: 1 raises an error, 2 commits,
/// 3 asks `CurrPage.Update(false)`, 4 raises an error a TryFunction catches (`XT`), 5 reads `CurrPage.Editable()` (`XG0` or
/// `XG1`), 6 runs `Report.Run(Id, false)`, 7 runs `Report.RunModal(Id, false)`, 8 reads `CurrPage.ObjectId(false)`.
const EFFECT_TRIGGER: &str = r##"    trigger OnAfterGetRecord()
    var
        Mode: Integer;
    begin
        Mode := Effect.Mode();
        if Mode <> 0 then begin
            Effect.SetMode(0);
            case Mode of
                1:
                    Error('Effect error');
                2:
                    Commit();
                3:
                    CurrPage.Update(false);
                4:
                    if not TryFail() then
                        Log.Add('XT');
                5:
                    if CurrPage.Editable() then
                        Log.Add('XG1')
                    else
                        Log.Add('XG0');
                6:
                    Report.Run(Report::"Wide Day Effect Report", false);
                7:
                    Report.RunModal(Report::"Wide Day Effect Report", false);
                8:
                    if CurrPage.ObjectId(false) = '' then;
            end;
            Log.Add('XE');
        end;
        Log.Add('XR');
    end;

    [TryFunction]
    local procedure TryFail()
    begin
        Error('Caught');
    end;

    var
        Log: Codeunit "Wide Day Log";
        Effect: Codeunit "Wide Day Effect";
}"##;

fn refill_effect(mode: i32, at_close: bool) -> Result<Value, Signal> {
    let mut b = Built::from_source(&format!("{}{EFFECTS}", with_part_extension(EFFECT_TRIGGER)));
    let (oi, ri) = b.routine_in("T6", "RefillEffect");
    b.call(oi, ri, vec![Value::Integer(mode), Value::Boolean(at_close)])
        .map(|(v, _)| v)
}

/// The refill's reads up to the first find of the part, the cells' `R30;` and the trigger's own `XR;` around what the effect
/// logged (`effect`).
fn refill_start(effect: &str) -> String {
    format!("30|U(R):10;R30;{effect}XR;F(=>)=Y:30;")
}

// The logging trigger of the cells refills (probe PR 2064 WD_DayReadHost_Trap_Refill_NoMove_Close).
#[test]
fn an_extension_trigger_that_only_logs_refills() {
    let observed = text(refill_effect(0, false));
    assert!(observed.starts_with(&refill_start("")), "{observed}");
}

// What probe PR 2155 measures at the refill runs as anywhere: a Commit, `CurrPage.Update(false)`, a caught error, a read of
// `CurrPage.Editable()` and `Report.Run(Id, false)` (`WD_DayEffectHost_Trap_{Commit,Update,CaughtError,EditableRead,Report}
// Once_AtRefill_Close`), and the close reads the row the part stands on.
#[test]
fn an_extension_trigger_with_a_measured_effect_runs_it_in_the_refill() {
    for (mode, effect) in [(2, "XE;"), (3, "XE;"), (4, "XT;XE;"), (5, "XG0;XE;"), (6, "XP;XE;")] {
        let observed = text(refill_effect(mode, false));
        assert!(observed.starts_with(&refill_start(effect)), "{mode}: {observed}");
        assert!(observed.ends_with(" close=R30;XR;"), "{mode}: {observed}");
    }
}

// The same effects at the host's close read (`..._AtClose_Close`): the refill reads as the cells' and the close read runs them.
#[test]
fn an_extension_trigger_with_a_measured_effect_runs_it_in_the_close_read() {
    for (mode, effect) in [(2, "XE;"), (3, "XE;"), (4, "XT;XE;"), (5, "XG0;XE;"), (6, "XP;XE;")] {
        let observed = text(refill_effect(mode, true));
        assert!(observed.starts_with(&refill_start("")), "{mode}: {observed}");
        assert!(
            observed.ends_with(&format!(" close=R30;{effect}XR;")),
            "{mode}: {observed}"
        );
    }
}

// An error of the trigger is not served: BC closes the host when it comes at the refill, so a later read of the host raises
// `The TestPage is not open.` (probe PR 2155 `WD_DayEffectHost_{OpenEdit,Trap,RunModal}_ErrorOnce_AtRefill_*`, BC 29.0 of run
// 48774759509), and at the close BC raises it wrapped in the close's error (`..._ErrorOnce_AtClose_*`
// `One or more errors occurred while closing the page.\\WD effect error on day 30`). The runner does neither, so it refuses
// at the refill and at the close read.
#[test]
fn an_extension_trigger_that_errs_refuses_at_the_refill_and_at_the_close() {
    for at_close in [false, true] {
        match refill_effect(1, at_close) {
            Err(Signal::Unsupported(why)) => {
                let why = why.to_string();
                assert!(
                    why.contains("raised an error") && why.contains("al-runner issue 10515"),
                    "{at_close}: {why}"
                );
            }
            other => panic!("{at_close}: {other:?}"),
        }
    }
}

// A report run no cell measures (a static `Report.RunModal`) and a page method no cell measures (`CurrPage.ObjectId`) refuse,
// at the refill and at the close read, the call named.
#[test]
fn an_extension_trigger_with_an_unmeasured_call_refuses_at_the_refill_and_at_the_close() {
    for (mode, call) in [
        (7, "a report run other than Report.Run(Id, false)"),
        (8, "the page method Page.ObjectId"),
    ] {
        for at_close in [false, true] {
            match refill_effect(mode, at_close) {
                Err(Signal::Unsupported(why)) => {
                    let why = why.to_string();
                    assert!(
                        why.contains(call) && why.contains("al-runner issue 10515"),
                        "{mode} {at_close}: {why}"
                    );
                }
                other => panic!("{mode} {at_close}: {other:?}"),
            }
        }
    }
}

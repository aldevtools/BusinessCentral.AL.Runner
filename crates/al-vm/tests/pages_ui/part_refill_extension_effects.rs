//! What the OnAfterGetRecord of a ListPart's page extension does while the part reads its rows again after its host asked
//! `CurrPage.Update(false)`, at the refill and at the host's close read (`part_refill_from_host.rs` `extension_reads_watched`,
//! `pages/watched_calls.rs`): what probe PR 2155 measures runs as BC runs it, and a call BC's client answers that it does not
//! measure refuses (al-runner PR 10521, review rounds 3 and 4).

use super::part_refill_extension_gates::with_part_extension;
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, error_message, text};

const EFFECTS: &str = r##"
// A stored table left empty, for the failed calls of modes 10 to 15; Ref relates to Name, a field outside the key, CondRef to
// the key under a condition.
table 50175 "Wide Day Empty"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Integer) { }
        field(3; Ref; Integer) { TableRelation = "Wide Day Empty".Name; }
        field(4; CondRef; Integer) { TableRelation = if (Id = const(7)) "Wide Day Empty"; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// The platform table Company, declared as `store/delete_all_descending.rs` declares it, for the failed Get of mode 16.
table 2000000006 Company
{
    DataPerCompany = false;
    fields
    {
        field(1; Name; Text[30]) { }
        field(2; "Evaluation Company"; Boolean) { }
        field(3; "Display Name"; Text[250]) { }
        field(8000; Id; Guid) { }
        field(8005; "Business Profile Id"; Text[250]) { }
    }
    keys { key(PK; Name) { } }
}

// A stored table left empty with an OnDelete trigger, for the failed Delete of mode 17.
table 50176 "Wide Day Guarded"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnDelete()
    begin
    end;
}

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

// A report with a TransactionType: no cell measures one in the trigger.
report 50172 "Wide Day Snapshot Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Snapshot;

    trigger OnPreReport()
    begin
        Log.Add('XS');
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

    // The error effect (Mode) at the refill, caught; then the host's Close, caught: both errors.
    procedure ErrorThenClose(Mode: Integer): Text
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
        Effect.SetMode(Mode);
        if not TrySetRefill(Host) then
            Observed := GetLastErrorText();
        Effect.SetMode(0);
        if not TryClose(Host) then
            Observed += '|' + GetLastErrorText();
        exit(Observed);
    end;

    [TryFunction]
    local procedure TrySetRefill(var Host: TestPage "Wide Day Ext Refill Host")
    begin
        Host.RefillCode.SetValue('R');
    end;

    [TryFunction]
    local procedure TryClose(var Host: TestPage "Wide Day Ext Refill Host")
    begin
        Host.Close();
    end;
}
"##;

/// The extension's trigger: mode 0 logs only (the cells); any other runs once, then logs `XE`: 1 raises an error, 2 commits,
/// 3 asks `CurrPage.Update(false)`, 4 raises an error a TryFunction catches (`XT`), 5 reads `CurrPage.Editable()` (`XG0` or
/// `XG1`), 6 runs `Report.Run(Id, false)`, 7 runs `Report.RunModal(Id, false)`, 8 reads `CurrPage.ObjectId(false)`, 9 runs
/// `Report.Run(Id, false)` of a report with a TransactionType, and on the empty table "Wide Day Empty" 10 a failed `Get`, 11 a
/// `Find('=')` of the blank key, 12 a failed `RecordRef.FindFirst`, 13 a failed `Validate` of a relation to a field outside
/// the key, 14 a failed `Get` of a temporary record, 15 a failed `Validate` of a conditional relation, 16 a failed `Get` of the
/// system table Company, and 17 a failed `Delete` on "Wide Day Guarded", a table with an OnDelete trigger.
const EFFECT_TRIGGER: &str = r##"    trigger OnAfterGetRecord()
    var
        Empty: Record "Wide Day Empty";
        TempEmpty: Record "Wide Day Empty" temporary;
        EmptyRef: RecordRef;
        Company: Record Company;
        Guarded: Record "Wide Day Guarded";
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
                9:
                    Report.Run(Report::"Wide Day Snapshot Report", false);
                10:
                    Empty.Get(-7);
                11:
                    begin
                        Empty.Init();
                        Empty.Find('=');
                    end;
                12:
                    begin
                        EmptyRef.Open(Database::"Wide Day Empty");
                        EmptyRef.Field(1).SetRange(-7);
                        EmptyRef.FindFirst();
                    end;
                13:
                    begin
                        Empty.Init();
                        Empty.Id := 7;
                        Empty.Validate(Ref, 999);
                    end;
                14:
                    TempEmpty.Get(-7);
                15:
                    begin
                        Empty.Init();
                        Empty.Id := 7;
                        Empty.Validate(CondRef, 999);
                    end;
                16:
                    Company.Get('WIDE DAY NO COMPANY');
                17:
                    begin
                        Guarded.Id := -7;
                        Guarded.Delete();
                    end;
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

fn error_then_close(mode: i32) -> Result<Value, Signal> {
    let mut b = Built::from_source(&format!("{}{EFFECTS}", with_part_extension(EFFECT_TRIGGER)));
    let (oi, ri) = b.routine_in("T6", "ErrorThenClose");
    b.call(oi, ri, vec![Value::Integer(mode)]).map(|(v, _)| v)
}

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

// An error of the trigger at the refill: the SetValue raises it and the host is closed after it, so its Close raises `The
// TestPage is not open.` (probe PR 2155 `WD_DayEffectHost_{OpenEdit,Trap,RunModal}_ErrorOnce_AtRefill_*`). At the close read
// the Close raises it wrapped in the close's error (`..._ErrorOnce_AtClose_*`
// `One or more errors occurred while closing the page.\\WD effect error on day 30`).
#[test]
fn an_extension_trigger_that_errs_closes_the_host_at_the_refill_and_wraps_the_close() {
    assert_eq!(error_message(refill_effect(1, false)), "Effect error");
    assert_eq!(text(error_then_close(1)), "Effect error|The TestPage is not open.");
    assert_eq!(
        error_message(refill_effect(1, true)),
        "One or more errors occurred while closing the page.\\\\Effect error"
    );
}

// A report run no cell measures (a static `Report.RunModal`, a report with a TransactionType) and a page method no cell
// measures (`CurrPage.ObjectId`) refuse, at the refill and at the close read, the call named.
#[test]
fn an_extension_trigger_with_an_unmeasured_call_refuses_at_the_refill_and_at_the_close() {
    for (mode, call) in [
        (7, "a report run other than Report.Run(Id, false)"),
        // The report's own transaction rules refuse this one before the watch names it.
        (9, "TransactionType = snapshot on report \"Wide Day Snapshot Report\""),
        (8, "the page method Page.ObjectId"),
    ] {
        for at_close in [false, true] {
            match refill_effect(mode, at_close) {
                Err(Signal::Unsupported(why)) => {
                    let why = why.to_string();
                    assert!(
                        why.contains(call) && (mode == 9 || why.contains("al-runner issue 10515")),
                        "{mode} {at_close}: {why}"
                    );
                }
                other => panic!("{mode} {at_close}: {other:?}"),
            }
        }
    }
}

// Review round 9 of al-runner PR 10521: at the close read an error is served by its code only from a call the cells raise it
// from. A failed `Get` is one: the Close raises it wrapped (probe PR 2155 `WD_DayEffectHost_Trap_FailedGetOnce_AtClose_Close`).
// The same code from a `Find('=')` of a blank key on an empty table, and `DB:NothingInsideFilter` from a `RecordRef.FindFirst`
// and from the `Validate` of a relation to a field outside the key, are raised by calls no cell measures there; a failed `Get` of
// a temporary record and the `Validate` of a conditional relation raise a measured code from a measured call on a record state
// or relation shape no cell runs: they all refuse. Review round 10: so do a failed `Get` of the system table Company and a failed
// `Delete` on a table with an OnDelete trigger, tables unlike the cells' table 73870 (no trigger, a table of the app).
#[test]
fn an_error_at_the_close_read_is_served_only_from_a_call_the_cells_raise_it_from() {
    assert_eq!(
        error_message(refill_effect(10, true)),
        "One or more errors occurred while closing the page.\\\\The Wide Day Empty does not exist. Identification fields and values: Id='-7'"
    );
    for mode in [11, 12, 13, 14, 15, 16, 17] {
        match refill_effect(mode, true) {
            Err(Signal::Unsupported(why)) => {
                let why = why.to_string();
                assert!(
                    why.contains("raised an error") && why.contains("al-runner issue 10515"),
                    "{mode}: {why}"
                );
            }
            other => panic!("{mode}: {other:?}"),
        }
    }
}

/// A host action that logs `A` and leaves the host open, and a codeunit that invokes it after the refill on the Trap route.
const HOST_ACTION: &str = r##"    actions
    {
        area(Processing)
        {
            action(LogOnly)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    ActionLog.Add('A');
                end;
            }
        }
    }

    var
        ActionLog: Codeunit "Wide Day Log";

    // Asks mode 0 (the cells)"##;

const INVOKE_AFTER_REFILL: &str = r##"
codeunit 50173 T7
{
    procedure InvokeAfterRefill()
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Ext Refill Host";
        Walker: Codeunit "Wide Day Walker";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"Wide Day Ext Refill Host", HostRow);
        Host.RefillCode.SetValue('R');
        Host.LogOnly.Invoke();
    end;
}
"##;

// Review round 6 of al-runner PR 10521, LOW 1: every action of the host after the refill refuses, also one that leaves the host
// open. Probe PR 2155's `WD_DayEffectHost_*_ErrorOnce_AtClose_ByCloseAction` cells measure only the host's own
// `CurrPage.Close()` action, where BC reads no row of the host before it (`refuse_action_after_extension_refill`).
#[test]
fn a_host_action_after_the_refill_refuses_also_one_that_leaves_the_host_open() {
    let src = with_part_extension(EFFECT_TRIGGER).replacen("    // Asks mode 0 (the cells)", HOST_ACTION, 1);
    assert!(src.contains("action(LogOnly)"));
    let mut b = Built::from_source(&format!("{src}{EFFECTS}{INVOKE_AFTER_REFILL}"));
    let (oi, ri) = b.routine_in("T7", "InvokeAfterRefill");
    match b.call(oi, ri, vec![]) {
        Err(Signal::Unsupported(why)) => {
            let why = why.to_string();
            assert!(
                why.contains("an action of a page whose ListPart with a page extension's OnAfterGetRecord it refilled"),
                "{why}"
            );
        }
        other => panic!("{other:?}"),
    }
}

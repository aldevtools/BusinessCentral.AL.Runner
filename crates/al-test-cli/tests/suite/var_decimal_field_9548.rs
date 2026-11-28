//! A Decimal field handed to a `var` Decimal parameter and set past the field range in the callee (al-runner issue 9548,
//! assumption `decimal-var-field-range`, open corpus pull request 1669, DecimalOverflowMore.al VarArgument_Cells). The
//! measured shape raises, flagged. Each shape next to it keeps main's store, unflagged: a test per caller, record and
//! statement fact the cells measure, and the field that already held a value past the range. The neighbor app
//! `tests/neighbors/fix-decimal-var-range-9548` runs every neighbor on a main and a head binary.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50100 "VD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50101 "VD Probe"
{
    var
        GRow: Record "VD Row";

    [TryFunction]
    local procedure TryCell(Cell: Text; var Row: Record "VD Row")
    begin
        case Cell of
            'back': SetPastAndBack(Row.Amount);
            'set': SetTo(Row.Amount, 10000000000000000.0);
            'add': AddTo(Row.Amount, 10000000000000000.0);
            'neg': SetTo(Row.Amount, -10000000000000000.0);
            'justpast': SetTo(Row.Amount, 999999999999999.995);
            'event': OnSet(Row.Amount);
        end;
    end;

    local procedure SetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure SetPastAndBack(var X: Decimal) begin X := 10000000000000000.0; X := 5; end;
    local procedure AddTo(var X: Decimal; V: Decimal) begin X += V; end;
    local procedure LeaveIt(var X: Decimal) begin if X = 0 then Error('not reached'); end;

    [IntegrationEvent(false, false)]
    local procedure OnSet(var X: Decimal) begin end;

    procedure Cell(Name: Text): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        if TryCell(Name, Row) then
            exit('ok');
        exit(GetLastErrorCode() + '; after ' + Format(Row.Amount));
    end;

    // The TryFunction's result is discarded: the error is not trapped. Main raises the range error at the Format.
    procedure Discarded(): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        TryCell('set', Row);
        exit(Format(Row.Amount));
    end;

    procedure InAssertError()
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        asserterror TryCell('set', Row);
    end;

    // The record is a global of the codeunit, not a local of the TryFunction's caller.
    procedure UsedGlobal(): Text
    begin
        GRow.Amount := 1;
        if TryCell('set', GRow) then
            exit('ok');
        exit(GetLastErrorCode());
    end;

    // The field already holds a value past the range from a builtin write-back; the callee only reads it.
    procedure HeldLeave(): Boolean
    var
        Row: Record "VD Row";
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0);
        L.Get(1, Row.Amount);
        LeaveIt(Row.Amount);
        exit(Row.Amount = 10000000000000000.0);
    end;
}

codeunit 50102 "VD Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VD Probe", 'OnSet', '', false, false)]
    local procedure SetOnEvent(var X: Decimal) begin X := 10000000000000000.0; end;
}

codeunit 50103 "VD Tests"
{
    Subtype = Test;
    var Probe: Codeunit "VD Probe";

    [Test] procedure Back() begin if Probe.Cell('back') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('back')); end;
    [Test] procedure Add() begin if Probe.Cell('add') <> 'ok' then Error('%1', Probe.Cell('add')); end;
    [Test] procedure Neg() begin if Probe.Cell('neg') <> 'ok' then Error('%1', Probe.Cell('neg')); end;
    [Test] procedure JustPast() begin if Probe.Cell('justpast') <> 'ok' then Error('%1', Probe.Cell('justpast')); end;
    [Test] procedure Event() begin if Probe.Cell('event') <> 'ok' then Error('%1', Probe.Cell('event')); end;
    [Test] procedure Discarded() begin asserterror Probe.Discarded(); end;
    [Test] procedure InAssertError() begin Probe.InAssertError(); end;
    [Test] procedure UsedGlobal() begin if Probe.UsedGlobal() <> 'ok' then Error('%1', Probe.UsedGlobal()); end;
    [Test] procedure HeldLeave() begin if not Probe.HeldLeave() then Error('changed'); end;
}
"#;

fn outcome(test: &str) -> (Outcome, Vec<Assumption>) {
    al_testkit::outcomes_and_marks_in(SRC, "VD Tests")
        .into_iter()
        .find(|(n, ..)| n == test)
        .map(|(_, o, m)| (o, m))
        .unwrap_or_else(|| panic!("no test {test}"))
}

/// The shape keeps main's answer: the test passes and carries no `decimal-var-field-range` mark.
fn keeps_main(test: &str) {
    let (o, marks) = outcome(test);
    assert_eq!(o, Outcome::Pass, "{test}");
    assert!(!marks.contains(&Assumption::DecimalVarFieldRange), "{test}: {marks:?}");
}

#[test]
fn the_measured_set_back_raises_at_the_first_assignment_flagged() {
    let (o, marks) = outcome("Back");
    assert_eq!(o, Outcome::Pass);
    assert!(marks.contains(&Assumption::DecimalVarFieldRange), "{marks:?}");
}

#[test]
fn unmeasured_statements_and_values_keep_mains_store() {
    for test in ["Add", "Neg", "JustPast", "Event"] {
        keeps_main(test);
    }
}

#[test]
fn a_discarded_try_function_result_keeps_main() {
    keeps_main("Discarded");
}

#[test]
fn a_try_function_inside_asserterror_keeps_main() {
    // Main stores the value, so the asserterror body raises nothing.
    match outcome("InAssertError") {
        (Outcome::Fail(m), marks) => {
            assert!(
                m.contains("An error was expected inside an ASSERTERROR statement"),
                "{m}"
            );
            assert!(!marks.contains(&Assumption::DecimalVarFieldRange), "{marks:?}");
        }
        other => panic!("expected main's failure, got {other:?}"),
    }
}

#[test]
fn a_global_record_keeps_main() {
    keeps_main("UsedGlobal");
}

#[test]
fn a_field_that_already_held_the_value_is_handed_back_unchanged() {
    keeps_main("HeldLeave");
}

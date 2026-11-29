//! A Decimal field handed to a `var` Decimal parameter and set past the field range in the callee (al-runner issue 9548,
//! assumption `decimal-var-field-range`, corpus pull request 1669, merged, not yet pinned: DecimalOverflowMore.al
//! VarArgument_Cells and codeunit 73116). The measured shapes raise, flagged, until the pin includes 1669. Shapes no cell
//! measures keep main's store, unflagged: a negative literal, `-=`, a caller or callee with an attribute no cell has, a
//! by-value Record parameter, the field that already held a value past the range. The neighbor apps `tests/neighbors/fix-decimal-var-range-9548*` run every cell on a main and a head binary.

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
            'negliteral': SetNegative(Row.Amount);
            'sub': SubFrom(Row.Amount, 10000000000000000.0);
            'nondebuggable': SetToNonDebuggable(Row.Amount, 10000000000000000.0);
        end;
    end;

    local procedure SetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure SetPastAndBack(var X: Decimal) begin X := 10000000000000000.0; X := 5; end;
    local procedure AddTo(var X: Decimal; V: Decimal) begin X += V; end;
    local procedure SubFrom(var X: Decimal; V: Decimal) begin X -= V; end;
    local procedure SetNegative(var X: Decimal) begin X := -10000000000000000.0; end;
    [NonDebuggable]
    local procedure SetToNonDebuggable(var X: Decimal; V: Decimal) begin X := V; end;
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

    // The caller of the setter has an attribute no cell has.
    [NonDebuggable]
    procedure CallerNonDebuggable(): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        SetTo(Row.Amount, 10000000000000000.0);
        exit('ok');
    end;

    // The record is a by-value Record parameter of the caller.
    procedure ByValueRecord(Row: Record "VD Row"): Text
    begin
        Row.Amount := 1;
        SetTo(Row.Amount, 10000000000000000.0);
        exit('ok');
    end;

    procedure Temporary(): Text
    var
        TempRow: Record "VD Row" temporary;
    begin
        TempRow.Amount := 1;
        if TryCell('set', TempRow) then
            exit('ok');
        exit(GetLastErrorCode());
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
    [Test] procedure Add() begin if Probe.Cell('add') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('add')); end;
    [Test] procedure Neg() begin if Probe.Cell('neg') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('neg')); end;
    [Test] procedure JustPast() begin if Probe.Cell('justpast') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('justpast')); end;
    [Test] procedure Event() begin if Probe.Cell('event') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('event')); end;
    [Test] procedure Discarded() begin asserterror Probe.Discarded(); end;
    [Test] procedure InAssertError() begin Probe.InAssertError(); end;
    [Test] procedure UsedGlobal() begin if Probe.UsedGlobal() <> 'OutsidePermittedRange' then Error('%1', Probe.UsedGlobal()); end;
    [Test] procedure NegLiteral() begin if Probe.Cell('negliteral') <> 'ok' then Error('%1', Probe.Cell('negliteral')); end;
    [Test] procedure Sub() begin if Probe.Cell('sub') <> 'ok' then Error('%1', Probe.Cell('sub')); end;
    [Test] procedure Temporary() begin if Probe.Temporary() <> 'OutsidePermittedRange' then Error('%1', Probe.Temporary()); end;
    [Test] procedure CalleeNonDebuggable() begin if Probe.Cell('nondebuggable') <> 'ok' then Error('%1', Probe.Cell('nondebuggable')); end;
    [Test] procedure CallerNonDebuggable() begin if Probe.CallerNonDebuggable() <> 'ok' then Error('%1', Probe.CallerNonDebuggable()); end;
    [Test] procedure ByValueRecord() var R: Record "VD Row"; begin if Probe.ByValueRecord(R) <> 'ok' then Error('not ok'); end;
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

/// The shape raises through the assumption: the test passes and carries the `decimal-var-field-range` mark.
fn served(test: &str) {
    let (o, marks) = outcome(test);
    assert_eq!(o, Outcome::Pass, "{test}");
    assert!(marks.contains(&Assumption::DecimalVarFieldRange), "{test}: {marks:?}");
}

#[test]
fn the_measured_writes_raise_at_the_write_flagged() {
    // `field_varset_back`, `field_plusassign_1e16`, `field_varset_neg1e16`, `field_varset_995`, `field_event_1e16`.
    for test in ["Back", "Add", "Neg", "JustPast", "Event"] {
        served(test);
    }
}

#[test]
fn the_measured_callers_and_records_raise_flagged() {
    // `discard_field_varset_1e16_error`, `asserterror_field_varset_1e16`, `globalrow_field_varset_1e16`, `temp_varset_1e16`.
    for test in ["Discarded", "InAssertError", "UsedGlobal", "Temporary"] {
        served(test);
    }
}

#[test]
fn unmeasured_writes_and_records_keep_mains_store() {
    for test in ["NegLiteral", "Sub", "HeldLeave"] {
        keeps_main(test);
    }
}

#[test]
fn a_caller_or_callee_attribute_or_record_origin_no_cell_has_keeps_main() {
    for test in ["CalleeNonDebuggable", "CallerNonDebuggable", "ByValueRecord"] {
        keeps_main(test);
    }
}

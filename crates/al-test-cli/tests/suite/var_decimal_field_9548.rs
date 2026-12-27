//! A Decimal field handed to a `var` Decimal parameter and set past the field range in the callee (al-runner issue 9548,
//! assumption `decimal-var-field-range`, corpus pull request 1669, merged, not yet pinned: DecimalOverflowMore.al
//! VarArgument_Cells and codeunit 73116). The measured shapes raise, flagged, until the pin includes 1669. Shapes no cell
//! measures keep main's store, unflagged: a negative literal, `-=`, a caller or callee with an attribute no cell has, a
//! by-value Record parameter, the field that already held a value past the range, a TryFunction callee whose result is
//! used, `L.Get` at another index, and a write past the range after an earlier write changed the parameter (in the callee,
//! the caller that passes it on, or an earlier subscriber). The neighbor apps `fix-decimal-var-range-9548*` of runner PR 9564 run every cell on a main and a head binary.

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
            'inthenpast': SetInThenPast(Row.Amount, 10000000000000000.0);
            'samethenpast': SetSameThenPast(Row.Amount, 10000000000000000.0);
            'passoninthenpast': PassOnInThenPast(Row.Amount);
            'samecheckedthenpast': SetCheckedThenPast(Row.Amount, 1, 10000000000000000.0);
            'evaluatesamethenpast': EvaluateSameThenPast(Row.Amount, 10000000000000000.0);
            'passonsamethenpast': PassOnSameThenPast(Row.Amount);
            'foreachsamethenpast': ForeachSameThenPast(Row.Amount, 10000000000000000.0);
            'clearthenpast': ClearThenPast(Row.Amount, 10000000000000000.0);
            'twosubscriberssame': OnSetSameTwo(Row.Amount);
            'twosubscribers': OnSetTwo(Row.Amount);
            'listget1': ListGetAt(Row.Amount, 1);
            'listget2': ListGetAt(Row.Amount, 2);
        end;
    end;

    local procedure SetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure SetPastAndBack(var X: Decimal) begin X := 10000000000000000.0; X := 5; end;
    local procedure AddTo(var X: Decimal; V: Decimal) begin X += V; end;
    local procedure SubFrom(var X: Decimal; V: Decimal) begin X -= V; end;
    local procedure SetNegative(var X: Decimal) begin X := -10000000000000000.0; end;
    [NonDebuggable]
    local procedure SetToNonDebuggable(var X: Decimal; V: Decimal) begin X := V; end;
    // A write in range before the raising write: no cell measures the field after the error (round-3 review follow-up).
    local procedure SetInThenPast(var X: Decimal; V: Decimal) begin X := 5; X := V; end;
    // An earlier write of the value the field has (1), by each write path: no cell measures a write before the raising one.
    local procedure SetSameThenPast(var X: Decimal; V: Decimal) begin X := 1; X := V; end;
    local procedure SetCheckedThenPast(var X: Decimal; W: Decimal; V: Decimal) begin X := W; X := V; end;
    local procedure EvaluateSameThenPast(var X: Decimal; V: Decimal) begin Evaluate(X, '1'); X := V; end;
    local procedure PassOnSameThenPast(var X: Decimal) begin SetTo(X, 1); SetTo(X, 10000000000000000.0); end;
    local procedure ClearThenPast(var X: Decimal; V: Decimal) begin Clear(X); X := V; end;
    local procedure ForeachSameThenPast(var X: Decimal; V: Decimal)
    var
        L: List of [Decimal];
    begin
        L.Add(1);
        foreach X in L do;
        X := V;
    end;
    local procedure PassOnInThenPast(var X: Decimal) begin X := 5; SetTo(X, 10000000000000000.0); end;
    local procedure ListGetAt(var X: Decimal; I: Integer)
    var
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0);
        L.Add(10000000000000000.0);
        if I = 1 then
            L.Get(1, X)
        else
            L.Get(2, X);
    end;
    [TryFunction]
    local procedure TrySetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure LeaveIt(var X: Decimal) begin if X = 0 then Error('not reached'); end;

    [IntegrationEvent(false, false)]
    local procedure OnSet(var X: Decimal) begin end;

    [IntegrationEvent(false, false)]
    local procedure OnSetTwo(var X: Decimal) begin end;

    [IntegrationEvent(false, false)]
    local procedure OnSetSameTwo(var X: Decimal) begin end;

    // A TryFunction callee whose result is used: no cell measures it (field_trycallee_1e16 calls it as a statement).
    procedure TryCalleeUsed(): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        if TrySetTo(Row.Amount, 10000000000000000.0) then
            exit('ok');
        exit('trapped');
    end;

    procedure Cell(Name: Text): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        if Name = 'clearthenpast' then
            Row.Amount := 0;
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

    // Two subscribers of one event: the first writes in range, the second past it.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VD Probe", 'OnSetTwo', '', false, false)]
    local procedure SetFiveOnEvent(var X: Decimal) begin if X = 1 then X := 5; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VD Probe", 'OnSetTwo', '', false, false)]
    local procedure SetPastOnEvent(var X: Decimal) begin if X = 5 then X := 10000000000000000.0; end;
}

// Two subscribers of one event, in either order: the first to run writes the value the field has, the second past the range.
codeunit 50104 "VD Same Subscribers"
{
    SingleInstance = true;
    var Calls: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VD Probe", 'OnSetSameTwo', '', false, false)]
    local procedure SameOrPastA(var X: Decimal) begin Calls += 1; if Calls mod 2 = 1 then X := 1 else X := 10000000000000000.0; end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VD Probe", 'OnSetSameTwo', '', false, false)]
    local procedure SameOrPastB(var X: Decimal) begin Calls += 1; if Calls mod 2 = 1 then X := 1 else X := 10000000000000000.0; end;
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
    [Test] procedure TryCalleeUsed() begin if Probe.TryCalleeUsed() <> 'ok' then Error('%1', Probe.TryCalleeUsed()); end;
    [Test] procedure ListGet1() begin if Probe.Cell('listget1') <> 'OutsidePermittedRange; after 1' then Error('%1', Probe.Cell('listget1')); end;
    [Test] procedure ListGet2() begin if Probe.Cell('listget2') <> 'ok' then Error('%1', Probe.Cell('listget2')); end;
    [Test] procedure SameThenPast() begin if Probe.Cell('samethenpast') <> 'ok' then Error('%1', Probe.Cell('samethenpast')); end;
    [Test] procedure SameCheckedThenPast() begin if Probe.Cell('samecheckedthenpast') <> 'ok' then Error('%1', Probe.Cell('samecheckedthenpast')); end;
    [Test] procedure EvaluateSameThenPast() begin if Probe.Cell('evaluatesamethenpast') <> 'ok' then Error('%1', Probe.Cell('evaluatesamethenpast')); end;
    [Test] procedure ClearThenPast() begin if Probe.Cell('clearthenpast') <> 'ok' then Error('%1', Probe.Cell('clearthenpast')); end;
    [Test] procedure ForeachSameThenPast() begin if Probe.Cell('foreachsamethenpast') <> 'ok' then Error('%1', Probe.Cell('foreachsamethenpast')); end;
    [Test] procedure PassOnSameThenPast() begin if Probe.Cell('passonsamethenpast') <> 'ok' then Error('%1', Probe.Cell('passonsamethenpast')); end;
    [Test] procedure TwoSubscribersSame() begin if Probe.Cell('twosubscriberssame') <> 'ok' then Error('%1', Probe.Cell('twosubscriberssame')); end;
    [Test] procedure InThenPast() begin Probe.Cell('inthenpast'); end;
    [Test] procedure PassOnInThenPast() begin Probe.Cell('passoninthenpast'); end;
    [Test] procedure TwoSubscribers() begin Probe.Cell('twosubscribers'); end;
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
fn a_used_tryfunction_callee_and_another_list_index_keep_main() {
    // `field_trycallee_1e16` calls the TryFunction as a statement; `field_listget_1e16` reads index 1.
    for test in ["TryCalleeUsed", "ListGet2"] {
        keeps_main(test);
    }
    served("ListGet1");
}

#[test]
fn a_write_past_the_range_after_an_earlier_write_keeps_main() {
    // No cell measures the field after the error when the parameter no longer holds the field's value: the callee, the
    // passing-on caller or an earlier subscriber wrote it first.
    for test in ["InThenPast", "PassOnInThenPast", "TwoSubscribers"] {
        keeps_main(test);
    }
}

#[test]
fn a_write_past_the_range_after_an_earlier_write_of_the_fields_value_keeps_main() {
    // No cell writes the parameter before the raising write: an earlier write that leaves the field's value (an unchecked
    // `:=`, a checked `:=`, a builtin's write-back, a loop variable, a callee it was passed on to, an earlier subscriber)
    // keeps main too.
    for test in [
        "SameThenPast",
        "SameCheckedThenPast",
        "EvaluateSameThenPast",
        "ForeachSameThenPast",
        "ClearThenPast",
        "PassOnSameThenPast",
        "TwoSubscribersSame",
    ] {
        keeps_main(test);
    }
}

#[test]
fn a_caller_or_callee_attribute_or_record_origin_no_cell_has_keeps_main() {
    for test in ["CalleeNonDebuggable", "CallerNonDebuggable", "ByValueRecord"] {
        keeps_main(test);
    }
}

/// A DotNet member writes the parameter by reference (`System.Decimal.TryParse` through the sidecar), leaving the field's
/// value, before a `:=` past the range (round-6 review): no cell writes the parameter before the raising write, so it keeps
/// main's store. Neighbor app `fix-decimal-var-range-9548-review-r6` of runner PR 9564.
const DOTNET_SRC: &str = r#"
dotnet { assembly("mscorlib") { type("System.Decimal"; VdDnDecimal) { } } }

table 50100 "VD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50101 "VD DotNet"
{
    local procedure DotNetSameThenPast(var X: Decimal; V: Decimal)
    var
        D: DotNet VdDnDecimal;
    begin
        D.TryParse('1', X);
        X := V;
    end;

    procedure Cell(): Boolean
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        DotNetSameThenPast(Row.Amount, 10000000000000000.0);
        exit(Row.Amount = 10000000000000000.0);
    end;
}
"#;

#[test]
fn a_write_past_the_range_after_a_dotnet_by_reference_write_of_the_fields_value_keeps_main() {
    let Some(h) = super::dotnet_typed_values::host() else {
        return;
    };
    let l = al_testkit::compile(DOTNET_SRC);
    let cfg = al_vm::dotnet::DotNetConfig {
        host: h,
        ..Default::default()
    };
    let oi = l.program.objects.iter().position(|o| o.name == "VD DotNet").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "Cell")
        .unwrap();
    let engine = al_vm::Engine::with_dotnet(l.program.clone(), al_testkit::blocked(&l), cfg);
    let mut s = al_vm::Session::new(engine);
    let inst = s.instance(oi);
    let got = s.call(oi, ri, inst, vec![]).map(|(v, _)| v);
    assert!(matches!(got, Ok(al_builtins::value::Value::Boolean(true))), "{got:?}");
}

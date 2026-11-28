//! A Decimal field handed to a `var` Decimal parameter and set past the field range in the callee (al-runner issue 9548,
//! assumption `decimal-var-field-range`, open corpus pull request 1669, DecimalOverflowMore.al VarArgument_Cells). The
//! measured shape raises, flagged; the store refusal (`var_decimal_field::var_decimal_store`) and the hand-back refusal
//! (`var_decimal_field::field_handed_back`) each have a test. The neighbor app `tests/neighbors/fix-decimal-var-range-9548`
//! runs every neighbor on a main and a head binary.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 50100 "VD Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 50101 "VD Probe"
{
    [TryFunction]
    local procedure TryCell(Cell: Text; var Row: Record "VD Row")
    begin
        case Cell of
            'back': SetPastAndBack(Row.Amount);
            'add': AddTo(Row.Amount, 10000000000000000.0);
            'neg': SetTo(Row.Amount, -10000000000000000.0);
            'justpast': SetTo(Row.Amount, 999999999999999.995);
            'event': OnSet(Row.Amount);
        end;
    end;

    local procedure SetTo(var X: Decimal; V: Decimal) begin X := V; end;
    local procedure SetPastAndBack(var X: Decimal) begin X := 10000000000000000.0; X := 5; end;
    local procedure AddTo(var X: Decimal; V: Decimal) begin X += V; end;

    [IntegrationEvent(false, false)]
    local procedure OnSet(var X: Decimal) begin end;

    procedure Cell(Name: Text): Text
    var
        Row: Record "VD Row";
    begin
        Row.Amount := 1;
        if TryCell(Name, Row) then
            exit('ok: ' + Format(Row.Amount));
        exit(GetLastErrorCode() + '; after ' + Format(Row.Amount));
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
    [Test] procedure Add() begin Probe.Cell('add'); end;
    [Test] procedure Neg() begin Probe.Cell('neg'); end;
    [Test] procedure JustPast() begin Probe.Cell('justpast'); end;
    [Test] procedure Event() begin Probe.Cell('event'); end;
}
"#;

fn outcome(test: &str) -> (Outcome, Vec<Assumption>) {
    al_testkit::outcomes_and_marks_in(SRC, "VD Tests")
        .into_iter()
        .find(|(n, ..)| n == test)
        .map(|(_, o, m)| (o, m))
        .unwrap_or_else(|| panic!("no test {test}"))
}

fn refused_with(test: &str, text: &str) {
    match outcome(test).0 {
        Outcome::NotRun(why) => assert!(why.contains(text), "{test}: {why}"),
        other => panic!("{test}: expected a refusal, got {other:?}"),
    }
}

#[test]
fn the_measured_set_back_raises_at_the_first_assignment_flagged() {
    let (o, marks) = outcome("Back");
    assert_eq!(o, Outcome::Pass);
    assert!(marks.contains(&Assumption::DecimalVarFieldRange), "{marks:?}");
}

#[test]
fn a_compound_assignment_to_a_bound_parameter_refuses() {
    refused_with(
        "Add",
        "a `var` Decimal parameter bound to a record field given 10000000000000001",
    );
}

#[test]
fn a_negative_value_refuses() {
    refused_with("Neg", "-10000000000000000");
}

#[test]
fn a_value_whose_range_text_no_pin_shows_refuses() {
    refused_with("JustPast", "below 1,000,000,000,000,000 when kept to 18 digits");
}

#[test]
fn a_subscriber_handing_the_value_back_refuses() {
    refused_with("Event", "a Decimal field given 10000000000000000");
}

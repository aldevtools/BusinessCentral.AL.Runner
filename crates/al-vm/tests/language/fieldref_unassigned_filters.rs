//! Filter members of a FieldRef that holds no field (al-runner issue 7964 item 2; recordref-fieldref/fieldref/
//! corpus:"LT FrU Unassigned Filters"/Unassigned_SetRange_Forms, corpus:"LT FrU Unassigned Filters"/Unassigned_SetFilter_GetFilter_Range, corpus:"LT FrU Unassigned Filters"/Cleared_Filter_Members,
//! corpus:"LT PnD Unassigned FieldRef"/Unassigned_OtherMembers_B). The forms measured only on a FieldRef never
//! assigned keep the refusal on a cleared one, and so do the forms no corpus test runs.

use al_builtins::assumptions::take_hits;
use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
table 69981 "FU Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 69982 "FU C"
{
    procedure F(State: Integer; Member: Integer): Text
    var
        RecRef: RecordRef;
        Fld: FieldRef;
        R: Text;
    begin
        if State = 1 then begin
            RecRef.Open(Database::"FU Row");
            Fld := RecRef.Field(2);
            Clear(Fld);
        end;
        case Member of
            1: Fld.SetRange();
            2: Fld.SetRange('A');
            3: Fld.SetRange(1);
            4: Fld.SetRange('A', 'B');
            5: Fld.SetFilter('A');
            6: Fld.SetFilter('');
            7: R := Fld.GetFilter();
            8: R := Format(Fld.GetRangeMin());
            9: R := Format(Fld.GetRangeMax());
            10: Fld.SetFilter('%1', 'A');
            11: Fld.SetRange(1, 2);
            12: Fld.SetFilter('>%1', 1);
        end;
        exit('no error ' + R);
    end;
}
"#;

fn call(state: i32, member: i32) -> Result<Value, Signal> {
    take_hits();
    al_testkit::run_with(SRC, "FU C", "F", vec![Value::Integer(state), Value::Integer(member)]).map(|(v, _)| v)
}

fn raises_not_initialized_clean(state: i32, member: i32) {
    let r = call(state, member);
    let Err(Signal::Error(e)) = &r else {
        panic!("state {state} member {member}: {r:?}")
    };
    assert_eq!(
        e.message,
        "Microsoft.Dynamics.Nav.Runtime.NavFieldRef variable not initialized."
    );
    assert_eq!(e.code, "NotInitialized");
    assert!(take_hits().is_empty(), "state {state} member {member}");
}

fn refused(state: i32, member: i32) {
    let r = call(state, member);
    assert!(
        matches!(r, Err(Signal::Unsupported(_))),
        "state {state} member {member}: {r:?}"
    );
}

#[test]
fn the_measured_members_raise_not_initialized_clean() {
    for state in [0, 1] {
        for member in [1, 2, 5, 7, 8] {
            raises_not_initialized_clean(state, member);
        }
    }
}

#[test]
fn the_forms_measured_only_never_assigned_raise_there_and_are_refused_after_clear() {
    for member in [3, 4, 6, 9, 11, 12] {
        raises_not_initialized_clean(0, member);
        refused(1, member);
    }
}

#[test]
fn a_placeholder_filter_with_a_text_value_keeps_the_refusal() {
    refused(0, 10);
    refused(1, 10);
}

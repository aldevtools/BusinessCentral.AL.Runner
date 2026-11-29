//! The Decimal field range check tells an explicit `Rec.Field := Rec.Field op x` from the compound `Rec.Field op= x`
//! (assumption `decimal-field-assign-range`, al-builtins `ops/decimal_overflow/field_range.rs`): the explicit form is an
//! ordinary assignment, measured on a temporary record and for both signs on a normal record (`temp_assign_1e15`,
//! `field_assign_1e15`, `field_minusassign_negmax_max`), where the compound forms keep main's store. And a field whose
//! InitValue is a Decimal literal at the limit marks `decimal-limit-rounds-down` in every test that builds the record, not
//! only in the first one of the session.

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_in;
use al_testrun::Outcome;

const OBJECTS: &str = r#"
table 69970 "DFR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { } }
}
table 69971 "DFR Limit"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { InitValue = 79228162514264337593543950335.0; }
    }
    keys { key(PK; Id) { } }
}
"#;

const TESTS: &str = r#"
codeunit 69972 "DFR Tests"
{
    Subtype = Test;

    [Test]
    procedure A_TempExplicitTimes()
    var Row: Record "DFR Row" temporary;
    begin
        Row.Amount := 900000000000000.0;
        asserterror Row.Amount := Row.Amount * 2;
        if StrPos(GetLastErrorText(), 'outside of the permitted range') = 0 then Error('no range error: %1', GetLastErrorText());
        if Row.Amount <> 900000000000000.0 then Error('stored %1', Row.Amount);
    end;

    [Test]
    procedure B_NormalExplicitPlusNegative()
    var Row: Record "DFR Row";
    begin
        Row.Amount := -900000000000000.0;
        asserterror Row.Amount := Row.Amount + -200000000000000.0;
        if StrPos(GetLastErrorText(), 'outside of the permitted range') = 0 then Error('no range error: %1', GetLastErrorText());
        if Row.Amount <> -900000000000000.0 then Error('stored %1', Row.Amount);
    end;

    [Test]
    procedure C_TempCompoundTimesKeepsMain()
    var Row: Record "DFR Row" temporary;
    begin
        Row.Amount := 900000000000000.0;
        Row.Amount *= 2;
        if Row.Amount <> 1800000000000000.0 then Error('stored %1', Row.Amount);
    end;

    [Test]
    procedure D_LimitInitFirst()
    var Row: Record "DFR Limit";
    begin
        if Row.Amount <= 0 then Error('init %1', Row.Amount);
    end;

    [Test]
    procedure E_LimitInitSecond()
    var Row: Record "DFR Limit";
    begin
        if Row.Amount <= 0 then Error('init %1', Row.Amount);
    end;
}
"#;

fn run() -> Vec<(String, Outcome, Vec<Assumption>)> {
    outcomes_and_marks_in(&format!("{OBJECTS}{TESTS}"), "DFR Tests")
}

fn of<'a>(all: &'a [(String, Outcome, Vec<Assumption>)], name: &str) -> &'a (String, Outcome, Vec<Assumption>) {
    all.iter()
        .find(|(n, ..)| n == name)
        .unwrap_or_else(|| panic!("no test {name}: {all:?}"))
}

#[test]
fn an_explicit_assignment_reading_its_destination_is_range_checked_as_an_assignment() {
    let all = run();
    for name in ["A_TempExplicitTimes", "B_NormalExplicitPlusNegative"] {
        let (_, outcome, marks) = of(&all, name);
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(
            marks.contains(&Assumption::DecimalFieldAssignRange),
            "{name}: {marks:?}"
        );
    }
    // `*=` on a temporary record: no cell, main's store.
    let (_, outcome, marks) = of(&all, "C_TempCompoundTimesKeepsMain");
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert!(!marks.contains(&Assumption::DecimalFieldAssignRange), "{marks:?}");
}

#[test]
fn a_limit_init_value_marks_its_assumption_in_every_test() {
    let all = run();
    for name in ["D_LimitInitFirst", "E_LimitInitSecond"] {
        let (_, outcome, marks) = of(&all, name);
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.contains(&Assumption::DecimalLimitRoundsDown), "{name}: {marks:?}");
    }
}

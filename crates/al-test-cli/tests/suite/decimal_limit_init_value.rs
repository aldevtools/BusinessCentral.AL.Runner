//! A field whose InitValue is a Decimal literal at the limit marks `decimal-limit-rounds-down` in every test that builds the
//! record, not only in the first one of the session.

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_in;
use al_testrun::Outcome;

const OBJECTS: &str = r#"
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
fn a_limit_init_value_marks_its_assumption_in_every_test() {
    let all = run();
    for name in ["D_LimitInitFirst", "E_LimitInitSecond"] {
        let (_, outcome, marks) = of(&all, name);
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.contains(&Assumption::DecimalLimitRoundsDown), "{name}: {marks:?}");
    }
}

//! Where the unmeasured AutoIncrement restart of `Truncate` is flagged (`al-vm` autoinc.rs `Counter`): at the insert
//! that takes a number the restart changed, not at the `Truncate`. A report-format check the corpus cannot reach.

use crate::outside_fb_8637::outcomes;
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 50100 "Counted Row"
{
    fields { field(1; "No."; Integer) { AutoIncrement = true; } }
    keys { key(PK; "No.") { } }
}

codeunit 50101 "Counter Flag Tests"
{
    Subtype = Test;

    local procedure Seed(var Row: Record "Counted Row")
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row."No." := 0;
            Row.Insert();
        end;
    end;

    [Test]
    procedure TruncateWithoutInsert()
    var
        Row: Record "Counted Row";
    begin
        Seed(Row);
        Row.Truncate();
    end;

    [Test]
    procedure TruncateThenInsert()
    var
        Row: Record "Counted Row";
        Assert: Codeunit Assert;
    begin
        Seed(Row);
        Row.Truncate();
        Row."No." := 0;
        Row.Insert();
        Assert.AreEqual(1, Row."No.", 'the counter restarted');
    end;

    [Test]
    procedure TruncateThenExplicitKeyAboveBoth()
    var
        Row: Record "Counted Row";
        Assert: Codeunit Assert;
    begin
        // The tests of a codeunit share the counter: an explicit key above it puts both readings together first.
        Row."No." := 100;
        Row.Insert();
        Seed(Row);
        Row.Truncate();
        Row."No." := 200;
        Row.Insert();
        Row."No." := 0;
        Row.Insert();
        Assert.AreEqual(201, Row."No.", 'both counters follow the explicit key');
    end;
}
"#;

#[test]
fn only_an_insert_that_takes_a_changed_number_is_flagged() {
    let o = outcomes(SRC, "Counter Flag Tests");
    let marks = |test: &str| {
        let (_, r, marks) = o.iter().find(|(n, _, _)| n == test).expect("the test");
        assert!(matches!(r, Outcome::Pass), "{test}: {r:?}");
        marks.clone()
    };
    assert_eq!(marks("TruncateWithoutInsert"), []);
    assert_eq!(
        marks("TruncateThenInsert"),
        [Assumption::TruncateReseedsCounter]
    );
    assert_eq!(marks("TruncateThenExplicitKeyAboveBoth"), []);
}

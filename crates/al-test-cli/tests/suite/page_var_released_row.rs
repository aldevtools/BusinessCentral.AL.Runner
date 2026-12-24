//! A Page variable's second `Run()` after SetRecord starts on the first row (BC 28.5, probe cell P6_Co_2: `shows 2` then
//! `shows 1`). The row is the assumption `dialog-close-refused`'s, so a handler that only reads a control of it flags the test.

use al_builtins::assumptions::Assumption::DialogCloseRefused;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 50100 "PVR Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "PVR Card"
{
    PageType = Card;
    SourceTable = "PVR Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

codeunit 50100 "PVR Tests"
{
    Subtype = Test;

    var
        Shown: Text;

    local procedure Seed(var Row: Record "PVR Row")
    var
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 2 do begin
            Row.Id := i;
            Row.Insert();
        end;
        Row.Get(2);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure FirstRunOnly()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        Shown := '';
        P.SetRecord(Row);
        P.Run();
        if Shown <> '2;' then
            Error(Shown);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure SecondRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        Shown := '';
        P.SetRecord(Row);
        P.Run();
        P.Run();
        if Shown <> '2;1;' then
            Error(Shown);
    end;

    [PageHandler]
    procedure H(var P: TestPage "PVR Card")
    begin
        Shown += P.Id.Value() + ';';
    end;
}
"#;

#[test]
fn a_control_read_of_the_released_row_flags_the_test() {
    let outcomes = al_testkit::outcomes_and_marks_alone_in(SRC, "PVR Tests");
    let of = |name: &str| {
        let (_, outcome, marks) = outcomes.iter().find(|(n, ..)| n == name).unwrap();
        (outcome.clone(), marks.contains(&DialogCloseRefused))
    };
    assert_eq!(of("FirstRunOnly"), (Outcome::Pass, false));
    assert_eq!(of("SecondRun"), (Outcome::Pass, true));
}

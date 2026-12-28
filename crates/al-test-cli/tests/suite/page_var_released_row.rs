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

    procedure Ping(): Integer
    begin
        exit(1);
    end;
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

    [Test]
    [HandlerFunctions('H')]
    procedure CallAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        if P.Ping() <> 1 then Error('ping');
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure RunAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.Run();
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure CaptionAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        if P.Caption() = 'x' then Error('x');
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure EditableAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        if P.Editable() then;
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure LookupModeAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.LookupMode(true);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure GetRecordAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.GetRecord(Row);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure SetRecordAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.SetRecord(Row);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure SetTableViewAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.SetTableView(Row);
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure SelectionAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.SetSelectionFilter(Row);
    end;

    [Test]
    [HandlerFunctions('H,M')]
    procedure RunModalAfterRun()
    var
        Row: Record "PVR Row";
        P: Page "PVR Card";
    begin
        Seed(Row);
        P.Run();
        P.RunModal();
    end;

    [ModalPageHandler]
    procedure M(var P: TestPage "PVR Card")
    begin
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

/// The corpus measures a procedure call and a Run as the next use (corpus:"W2 Init Tests"/PageVariable_RunThenGetter,
/// PageVariable_RunTwice). Every other next use of the released variable is the assumption's.
#[test]
fn only_a_call_and_a_run_of_a_released_variable_stay_clean() {
    let outcomes = al_testkit::outcomes_and_marks_alone_in(SRC, "PVR Tests");
    let flagged = |name: &str| {
        let (_, outcome, marks) = outcomes.iter().find(|(n, ..)| n == name).unwrap();
        assert_eq!(*outcome, Outcome::Pass, "{name}");
        marks.contains(&DialogCloseRefused)
    };
    for name in ["CallAfterRun", "RunAfterRun"] {
        assert!(!flagged(name), "{name}");
    }
    for name in [
        "CaptionAfterRun",
        "EditableAfterRun",
        "LookupModeAfterRun",
        "GetRecordAfterRun",
        "SetRecordAfterRun",
        "SetTableViewAfterRun",
        "SelectionAfterRun",
        "RunModalAfterRun",
    ] {
        assert!(flagged(name), "{name}");
    }
}

//! An interface argument is read after the later arguments of the call (al-vm `exec/compile/late_interface_args.rs`,
//! assumption `unassigned-interface-read`): the rows `Later_TrySetsTheVariable` and `Later_TryDividesByZero` of
//! `tests/neighbors/try-argument-interface`, until the corpus cases are pinned.

use al_builtins::assumptions::Assumption;

const SRC: &str = r#"
interface IShape { procedure Sides(): Integer; }
codeunit 50737 Square implements IShape { procedure Sides(): Integer begin exit(4); end; }

codeunit 50738 C
{
    var
        GlobalShape: Interface IShape;
        Seen: Text;

    [TryFunction]
    local procedure TryShape(Shape: Interface IShape; N: Integer)
    begin
        Seen += Format(Shape.Sides()) + ';';
    end;

    local procedure Sets(): Integer
    var
        Square: Codeunit Square;
    begin
        GlobalShape := Square;
        Seen += 'set;';
    end;

    procedure SetByLaterArgument(): Text
    var
        Ok: Boolean;
    begin
        Ok := TryShape(GlobalShape, Sets());
        exit(Format(Ok) + '|' + Seen);
    end;

    [TryFunction]
    local procedure TryValue(Value: Integer)
    begin
    end;

    procedure SearchesAListOfCodeunits(): Text
    var
        Squares: List of [Codeunit Square];
        Square: Codeunit Square;
        Ok: Boolean;
    begin
        Ok := TryValue(Squares.LastIndexOf(Square));
        Seen := Format(Ok) + '|' + GetLastErrorText();
        asserterror if Squares.Remove(Square) then;
        exit(Seen + '|' + GetLastErrorText());
    end;

    procedure SearchesInTheBodyOfATryFunction(): Text
    var
        Ok: Boolean;
    begin
        Ok := TrySearch();
        Seen := Format(Ok) + '|' + GetLastErrorText();
        asserterror TrySearch();
        exit(Seen + '|' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TrySearch()
    var
        Squares: List of [Codeunit Square];
        Square: Codeunit Square;
        Found: Integer;
    begin
        Found := Squares.IndexOf(Square);
    end;

    procedure LaterArgumentDivides(): Text
    var
        Shape: Interface IShape;
        Zero: Integer;
    begin
        asserterror if TryShape(Shape, 1 div Zero) then;
        exit(GetLastErrorText());
    end;
}
"#;

fn run(proc: &str) -> (String, bool) {
    al_builtins::assumptions::clear_hits();
    let got = al_testkit::text(al_testkit::run_in(SRC, "C", proc));
    let flagged = al_builtins::assumptions::hit_bits().has(Assumption::UnassignedInterfaceRead);
    (got, flagged)
}

/// corpus-pr3226:"TAE Codeunit Search Tests"/LastIndexOf_Empty_Argument and Remove_Empty_Alone, until they are pinned.
#[test]
fn a_list_of_codeunits_supports_no_search() {
    let error = "The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.NavCodeunitHandle'.";
    assert_eq!(run("SearchesAListOfCodeunits"), (format!("No|{error}|{error}"), true));
}

/// corpus-pr3226:"TAE Codeunit Search Tests"/IndexOf_Empty_Body and IndexOf_Empty_BodyDropped, until they are pinned.
#[test]
fn a_search_in_the_body_of_a_try_function_raises_the_same() {
    let error = "The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.NavCodeunitHandle'.";
    assert_eq!(
        run("SearchesInTheBodyOfATryFunction"),
        (format!("No|{error}|{error}"), true)
    );
}

#[test]
fn the_variable_a_later_argument_sets_is_the_one_the_call_gets() {
    assert_eq!(run("SetByLaterArgument"), ("Yes|set;4;".to_string(), true));
}

#[test]
fn the_error_of_a_later_argument_wins_over_the_read() {
    let (got, _) = run("LaterArgumentDivides");
    assert_eq!(got, "Attempted to divide by zero.");
}

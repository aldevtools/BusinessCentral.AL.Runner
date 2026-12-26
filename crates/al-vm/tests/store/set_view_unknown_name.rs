//! SetView with a WHERE condition on a name the table has no field of drops that condition, and a SORTING of one such name
//! gives the primary key (corpus:"LT SetView Caption"/SetView_UnknownField_ErrorText; format-evaluate/
//! corpus:"LT P86 SetView"/SetView_Sorting, corpus:"LT P86 SetView"/SetView_Malformed). `Field0` (the timestamp column) stays refused.

use al_builtins::native::Signal;
use al_testkit::{refusal, text};

fn run(view: &str) -> Result<al_builtins::value::Value, Signal> {
    let src = format!(
        r#"
table 69980 "SVU Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Name; Code[10]) {{ }} }} keys {{ key(PK; Id) {{ }} key(N; Name) {{ }} }} }}
codeunit 69981 C
{{
    procedure F(): Text
    var A: Record "SVU Row";
    begin
        A.Id := 1; A.Insert();
        A.Id := 2; A.Insert();
        A.SetCurrentKey(Name);
        A.SetRange(Id, 1);
        A.SetView('{view}');
        exit(Format(A.HasFilter()) + '|' + Format(A.Count()) + '|' + A.GetView(false));
    end;
}}
"#
    );
    al_testkit::run_in(&src, "C", "F")
}

#[test]
fn an_unknown_name_in_where_is_dropped() {
    assert_eq!(
        text(run("WHERE(Nothing Here=CONST(5))")),
        "No|2|VERSION(1) SORTING(Field1)"
    );
    assert_eq!(text(run("WHERE(Type=FILTER(Item))")), "No|2|VERSION(1) SORTING(Field1)");
}

#[test]
fn an_unknown_name_in_sorting_gives_the_primary_key() {
    assert_eq!(text(run("SORTING(Nonexistent)")), "No|2|VERSION(1) SORTING(Field1)");
}

#[test]
fn an_unknown_name_beside_a_known_one_is_dropped() {
    assert_eq!(
        text(run("WHERE(Nope=CONST(1),Id=CONST(1))")),
        "Yes|1|VERSION(1) SORTING(Field1) WHERE(Field1=1(1))"
    );
    assert_eq!(
        text(run("SORTING(Name,Nonexistent)")),
        "No|2|VERSION(1) SORTING(Field2)"
    );
}

#[test]
fn a_name_of_the_timestamp_is_refused() {
    for (view, name) in [("WHERE(Field0=FILTER(A))", "Field0"), ("WHERE(time=FILTER(1))", "time")] {
        assert_eq!(
            refusal(run(view)),
            format!("SetView with the name `{name}`, the column timestamp"),
            "{view}"
        );
    }
}

#[test]
fn the_start_or_the_number_of_a_field_names_it() {
    for (view, condition) in [
        ("WHERE(Na=FILTER(X))", "0|VERSION(1) SORTING(Field1) WHERE(Field2=1(X))"),
        ("where(NA=const(X))", "0|VERSION(1) SORTING(Field1) WHERE(Field2=1(X))"),
        (
            "SORTING(Id) WHERE(I=FILTER(1))",
            "1|VERSION(1) SORTING(Field1) WHERE(Field1=1(1))",
        ),
        ("WHERE(1=FILTER(1))", "1|VERSION(1) SORTING(Field1) WHERE(Field1=1(1))"),
    ] {
        assert_eq!(text(run(view)), format!("Yes|{condition}"), "{view}");
    }
}

#[test]
fn a_condition_without_a_name_is_an_invalid_view() {
    for view in ["WHERE(=FILTER(X..Y))", "WHERE(=FILTER(X|Y))"] {
        assert_eq!(
            al_testkit::error_message(run(view)),
            format!("Invalid expression of type: table view.\\{view}")
        );
    }
}

#[test]
fn an_empty_sorting_is_an_invalid_view() {
    // corpus:"LT SetView Sorting NonKey"/SetView_SortingWithFieldNumbersAndErrors `empty_sorting`.
    assert_eq!(
        al_testkit::error_message(run("SORTING()")),
        "Invalid expression of type: table view.\\SORTING()"
    );
}

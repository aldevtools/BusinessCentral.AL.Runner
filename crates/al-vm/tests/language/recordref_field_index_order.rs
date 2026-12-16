//! The order of `RecordRef.FieldIndex` on a table of an app (al-runner issue 10886; corpus PR 2321,
//! recordref-fieldref/recordref/FieldIndexKeyOrder.al, the same on every supported major): the fields of the primary key in the order of
//! the key, then the others in the order they are declared, then the FlowFilters and the FlowFields.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::text;

const SRC: &str = r#"
table 69890 "FIO Key Last"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
tableextension 69890 "FIO Key Last Ext" extends "FIO Key Last"
{
    fields { field(69891; Added2; Integer) { } field(69890; Added1; Integer) { } }
}
table 69891 "FIO Two Keys"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } field(4; D; Integer) { } }
    keys { key(PK; D, B) { } }
}
table 69892 "FIO Declared"
{
    fields { field(5; E; Integer) { } field(1; A; Integer) { } field(3; C; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; C) { } }
}
table 69893 "FIO Flow"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; AFilter; Integer) { FieldClass = FlowFilter; }
        field(3; Rows; Integer) { FieldClass = FlowField; CalcFormula = count("FIO Key Last" where(A = field(AFilter))); }
        field(4; D; Integer) { }
        field(5; E; Integer) { }
    }
    keys { key(PK; D) { } }
}
table 69894 "FIO Clustered Second"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; B) { Clustered = false; } key(ByC; C) { Clustered = true; } }
}
table 69895 "FIO Key First"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; A) { } key(ByC; C) { } }
}
table 69896 "FIO Flow Declared"
{
    fields
    {
        field(6; F; Integer) { }
        field(5; Rows2; Integer) { FieldClass = FlowField; CalcFormula = count("FIO Key Last"); }
        field(1; A; Integer) { }
        field(3; Rows1; Integer) { FieldClass = FlowField; CalcFormula = count("FIO Key Last"); }
    }
    keys { key(PK; A) { } }
}
table 69897 "FIO Two Extensions"
{
    fields { field(1; A; Integer) { } }
    keys { key(PK; A) { } }
}
tableextension 69892 "FIO Second" extends "FIO Two Extensions"
{
    fields { field(69892; SecondAdded; Integer) { } }
}
tableextension 69891 "FIO First" extends "FIO Two Extensions"
{
    fields { field(69893; FirstAdded; Integer) { } }
}
codeunit 69890 C
{
    procedure Order(Table: Integer; Temp: Boolean): Text
    var RR: RecordRef; I: Integer; Numbers: Text;
    begin
        RR.Open(Table, Temp);
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
        exit(Numbers);
    end;

    procedure KeyLast(): Text begin exit(Order(Database::"FIO Key Last", false)); end;
    procedure KeyLastTemporary(): Text begin exit(Order(Database::"FIO Key Last", true)); end;
    procedure TwoKeys(): Text begin exit(Order(Database::"FIO Two Keys", false)); end;
    procedure Declared(): Text begin exit(Order(Database::"FIO Declared", false)); end;
    procedure Flow(): Text begin exit(Order(Database::"FIO Flow", false)); end;
    procedure ClusteredSecond(): Text begin exit(Order(Database::"FIO Clustered Second", false)); end;
    procedure TwoExtensions(): Text begin exit(Order(Database::"FIO Two Extensions", false)); end;
    procedure KeyFirst(): Text begin exit(Order(Database::"FIO Key First", false)); end;
    procedure FlowDeclared(): Text begin exit(Order(Database::"FIO Flow Declared", false)); end;

    procedure ClusteredSecondAt3(): Text
    var RR: RecordRef;
    begin
        RR.Open(Database::"FIO Clustered Second");
        exit(Format(RR.FieldIndex(3).Number(), 0, 9));
    end;

    procedure CountOnly(): Text
    var RR: RecordRef;
    begin
        RR.Open(Database::"FIO Declared");
        exit(Format(RR.FieldCount(), 0, 9));
    end;
}
"#;

/// The answer of `procedure`, and whether it ran through the assumption.
fn order(procedure: &str) -> (String, bool) {
    assumptions::clear_hits();
    let got = text(al_testkit::run_in(SRC, "C", procedure));
    (
        got,
        assumptions::take_hits().contains(&Assumption::RecordRefFieldIndexOrder),
    )
}

#[test]
fn the_key_fields_come_first_and_then_the_declared_order() {
    for (procedure, want) in [
        ("KeyLast", "3 1 2 69891 69890 "),
        ("KeyLastTemporary", "3 1 2 69891 69890 "),
        ("TwoKeys", "4 2 1 3 "),
        ("Declared", "3 5 1 2 "),
        ("Flow", "4 1 5 2 3 "),
        ("ClusteredSecond", "2 1 3 "),
        ("FlowDeclared", "1 6 5 3 "),
        // The extension with the lower id first, wherever it is in the source.
        ("TwoExtensions", "1 69893 69892 "),
    ] {
        assert_eq!(order(procedure), (want.to_string(), true), "{procedure}");
    }
}

/// A table whose order is the order by number either way, and FieldCount, do not need the assumption.
#[test]
fn an_order_by_number_is_no_assumption() {
    assert_eq!(order("KeyFirst"), ("1 2 3 ".to_string(), false));
    assert_eq!(order("CountOnly"), ("4".to_string(), false));
    // The table has another order, but not at this index.
    assert_eq!(order("ClusteredSecondAt3"), ("3".to_string(), false));
}

/// No cell has table extensions of two apps: their fields stay by number, as before.
#[test]
fn extensions_of_two_apps_stay_by_number() {
    let app = |id: &str, deps: &[&str], src: &str| al_testkit::AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![("f.al".into(), src.into())],
    };
    let mut b = al_testkit::Built::new(al_testkit::compile_apps(vec![
        app(
            "base",
            &[],
            r#"table 69890 "FIO Base" { fields { field(1; A; Integer) { } } keys { key(PK; A) { } } }"#,
        ),
        app(
            "one",
            &["base"],
            r#"tableextension 69891 "FIO One" extends "FIO Base" { fields { field(69899; Nine; Integer) { } field(69898; Eight; Integer) { } } }"#,
        ),
        app(
            "two",
            &["base", "one"],
            r#"
tableextension 69892 "FIO Two" extends "FIO Base" { fields { field(69897; Seven; Integer) { } } }
codeunit 69890 C
{
    procedure Order() Numbers: Text
    var RR: RecordRef; I: Integer;
    begin
        RR.Open(Database::"FIO Base");
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;
}"#,
        ),
    ]));
    assumptions::clear_hits();
    assert_eq!(text(b.run_in("C", "Order")), "1 69897 69898 69899 ");
    assert!(!assumptions::take_hits().contains(&Assumption::RecordRefFieldIndexOrder));
}

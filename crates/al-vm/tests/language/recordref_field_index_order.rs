//! The order of `RecordRef.FieldIndex` on a table of an app (al-runner issue 10886; corpus PR 2321,
//! recordref-fieldref/recordref/FieldIndexKeyOrder.al, the same on every supported major): the fields of the primary key in the order of
//! the key, then the others in the order they are declared, then the FlowFilters and the FlowFields.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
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
table 69898 "FIO Extension Key"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
tableextension 69893 "FIO Extension Key Ext" extends "FIO Extension Key"
{
    fields { field(69894; Keyed; Integer) { } }
    keys { key(ByKeyed; Keyed) { } }
}
table 69899 "FIO Table Type Temporary"
{
    TableType = Temporary;
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
table 69910 "FIO Type CRM"
{
    TableType = CRM; ExternalName = 'fio';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
table 69911 "FIO Type ExternalSQL"
{
    TableType = ExternalSQL; ExternalName = 'fio'; ExternalSchema = 'dbo';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
table 69912 "FIO Type Exchange"
{
    TableType = Exchange; ExternalName = 'fio';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
table 69913 "FIO Type MicrosoftGraph"
{
    TableType = MicrosoftGraph; ExternalName = 'fio';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
table 69914 "FIO Type CDS"
{
    TableType = CDS; ExternalName = 'fio';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
table 69915 "FIO Type Normal"
{
    TableType = Normal;
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
codeunit 69890 C
{
    procedure Order(Table: Integer; Temp: Boolean): Text
    var RR: RecordRef;
    begin
        RR.Open(Table, Temp);
        exit(Numbers(RR));
    end;

    local procedure Numbers(var RR: RecordRef) Listed: Text
    var I: Integer;
    begin
        for I := 1 to RR.FieldCount() do
            Listed += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;

    procedure KeyLast(): Text begin exit(Order(Database::"FIO Key Last", false)); end;
    procedure KeyLastTemporary(): Text begin exit(Order(Database::"FIO Key Last", true)); end;
    procedure TwoKeys(): Text begin exit(Order(Database::"FIO Two Keys", false)); end;
    procedure Declared(): Text begin exit(Order(Database::"FIO Declared", false)); end;
    procedure Flow(): Text begin exit(Order(Database::"FIO Flow", false)); end;
    procedure ClusteredSecond(): Text begin exit(Order(Database::"FIO Clustered Second", false)); end;
    procedure TwoExtensions(): Text begin exit(Order(Database::"FIO Two Extensions", false)); end;
    procedure ExtensionKey(): Text begin exit(Order(Database::"FIO Extension Key", false)); end;
    procedure KeyFirst(): Text begin exit(Order(Database::"FIO Key First", false)); end;
    procedure TableTypeTemporary(): Text begin exit(Order(Database::"FIO Table Type Temporary", true)); end;
    procedure TypeCRM(): Text begin exit(Order(Database::"FIO Type CRM", true)); end;
    procedure TypeExternalSQL(): Text var Row: Record "FIO Type ExternalSQL" temporary; RR: RecordRef; begin RR.GetTable(Row); exit(Numbers(RR)); end;
    procedure TypeExchange(): Text var Row: Record "FIO Type Exchange" temporary; RR: RecordRef; begin RR.GetTable(Row); exit(Numbers(RR)); end;
    procedure TypeMicrosoftGraph(): Text var Row: Record "FIO Type MicrosoftGraph" temporary; RR: RecordRef; begin RR.GetTable(Row); exit(Numbers(RR)); end;
    procedure TypeCDS(): Text var Row: Record "FIO Type CDS" temporary; RR: RecordRef; begin RR.GetTable(Row); exit(Numbers(RR)); end;
    procedure TypeNormal(): Text begin exit(Order(Database::"FIO Type Normal", true)); end;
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
        // A key of an extension is not the primary key.
        ("ExtensionKey", "3 1 2 69894 "),
    ] {
        assert_eq!(order(procedure), (want.to_string(), true), "{procedure}");
    }
}

/// A table whose order is the order by number either way, and FieldCount, do not need the assumption.
#[test]
fn an_order_by_number_is_no_assumption() {
    assert_eq!(order("KeyFirst"), ("1 2 3 ".to_string(), false));
    assert_eq!(order("CountOnly"), ("4".to_string(), false));
    // Two extensions: BC goes by their place in the source (Order_ThreeExtensions), and no cell has them in two files.
    assert_eq!(order("TwoExtensions"), ("1 69892 69893 ".to_string(), false));
    // TableType = Temporary: no cell has it yet (Order_TableTypeTemporary is to come), so main's order (review of PR 10891, HIGH 1).
    assert_eq!(order("TableTypeTemporary"), ("1 2 3 ".to_string(), false));
    // TableType = CRM: no cell reads one either (review of PR 10891, round 1, HIGH 1).
    assert_eq!(order("TypeCRM"), ("1 2 3 ".to_string(), false));
    // The tables of the other types are refused before a RecordRef is on them.
    for kind in ["ExternalSQL", "Exchange", "MicrosoftGraph", "CDS"] {
        let got = al_testkit::run_in(SRC, "C", &format!("Type{kind}"));
        assert!(
            matches!(got, Err(Signal::Unsupported(_))),
            "TableType = {kind}: {got:?}"
        );
    }
    // TableType = Normal is what a table without the property has.
    assert_eq!(order("TypeNormal"), ("2 3 1 ".to_string(), true));
    // The table has another order, but not at this index.
    assert_eq!(order("ClusteredSecondAt3"), ("3".to_string(), false));
}

/// An extension of another app than its table, and the FlowFields and FlowFilters of an extension, keep the declared order
/// (Order_ExtensionOfOtherApp and Order_ExtensionFlow). A table with two extensions, here of two apps, stays by number, without the
/// assumption.
#[test]
fn extensions_of_another_app_and_with_flow_fields() {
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
            r#"
table 69890 "FIO Base" { fields { field(5; E; Integer) { } field(1; A; Integer) { } field(3; C; Integer) { } } keys { key(PK; C) { } } }
table 69891 "FIO Base Two" { fields { field(5; E; Integer) { } field(1; A; Integer) { } } keys { key(PK; E) { } } }"#,
        ),
        app(
            "one",
            &["base"],
            r#"tableextension 69891 "FIO One" extends "FIO Base Two" { fields { field(69899; Nine; Integer) { } field(69898; Eight; Integer) { } } }"#,
        ),
        app(
            "two",
            &["base", "one"],
            r#"
tableextension 69892 "FIO Two" extends "FIO Base Two" { fields { field(69897; Seven; Integer) { } } }
tableextension 69893 "FIO Other" extends "FIO Base" { fields { field(69896; Six; Integer) { } field(69895; Five; Integer) { } } }
table 69892 "FIO Own" { fields { field(5; E; Integer) { } field(1; A; Integer) { } } keys { key(PK; E) { } } }
tableextension 69894 "FIO Own Flow" extends "FIO Own"
{
    fields
    {
        field(69894; Rows2; Integer) { FieldClass = FlowField; CalcFormula = count("FIO Base"); }
        field(69893; Filter2; Integer) { FieldClass = FlowFilter; }
        field(69892; Rows1; Integer) { FieldClass = FlowField; CalcFormula = count("FIO Base"); }
        field(69891; Filter1; Integer) { FieldClass = FlowFilter; }
        field(69890; Plain; Integer) { }
    }
}
codeunit 69890 C
{
    procedure Order(Table: Integer) Numbers: Text
    var RR: RecordRef; I: Integer;
    begin
        RR.Open(Table);
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;

    procedure OtherApp(): Text begin exit(Order(Database::"FIO Base")); end;
    procedure TwoApps(): Text begin exit(Order(Database::"FIO Base Two")); end;
    procedure OwnFlow(): Text begin exit(Order(Database::"FIO Own")); end;
}"#,
        ),
    ]));
    for (procedure, want, assumed) in [
        ("OtherApp", "3 5 1 69896 69895 ", true),
        ("TwoApps", "1 5 69897 69898 69899 ", false),
        ("OwnFlow", "5 1 69890 69893 69891 69894 69892 ", true),
    ] {
        assumptions::clear_hits();
        assert_eq!(text(b.run_in("C", procedure)), want, "{procedure}");
        let hits = assumptions::take_hits();
        assert_eq!(
            hits.contains(&Assumption::RecordRefFieldIndexOrder),
            assumed,
            "{procedure}"
        );
    }
}

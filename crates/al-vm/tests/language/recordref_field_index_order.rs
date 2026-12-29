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
table 69916 "FIO Temporary Extended"
{
    TableType = Temporary;
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
tableextension 69895 "FIO Temporary Extension" extends "FIO Temporary Extended"
{
    fields { field(69895; X; Integer) { } }
}
table 69917 "FIO Temporary Procedure"
{
    TableType = Temporary;
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
tableextension 69896 "FIO Temporary Procedure Ext" extends "FIO Temporary Procedure"
{
    procedure Nothing() begin end;
}
table 69919 "FIO Temporary Key"
{
    TableType = Temporary;
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } }
    keys { key(PK; C) { } }
}
tableextension 69898 "FIO Temporary Key Ext" extends "FIO Temporary Key"
{
    keys { key(ByB; B) { } }
}
table 69918 "FIO CRM Procedure"
{
    TableType = CRM; ExternalName = 'fio';
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; B) { } }
}
tableextension 69897 "FIO CRM Procedure Ext" extends "FIO CRM Procedure"
{
    procedure Nothing() begin end;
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
    procedure TemporaryWithExtension(): Text begin exit(Order(Database::"FIO Temporary Extended", true)); end;
    procedure TemporaryWithProcedureExtension(): Text begin exit(Order(Database::"FIO Temporary Procedure", true)); end;
    procedure TemporaryWithKeyExtension(): Text begin exit(Order(Database::"FIO Temporary Key", true)); end;
    procedure CrmWithProcedureExtension(): Text begin exit(Order(Database::"FIO CRM Procedure", true)); end;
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
        // A TableType changes nothing (Order_TableTypeTemporary and Order_TableTypeCRM of corpus PR 2415).
        ("TableTypeTemporary", "3 1 2 "),
        ("TypeCRM", "2 3 1 "),
        // Nor does an extension that adds no field (Order_ProcedureExtensionTemporary_KeyFirst, Order_ProcedureExtensionCRM_KeyFirst and
        // Order_KeyExtensionTemporary_KeyFirst of corpus PR 2479).
        ("TemporaryWithProcedureExtension", "3 1 2 "),
        ("CrmWithProcedureExtension", "2 3 1 "),
        ("TemporaryWithKeyExtension", "3 1 2 "),
    ] {
        assert_eq!(order(procedure), (want.to_string(), true), "{procedure}");
    }
}

/// A table whose order is the order by number either way, and FieldCount, do not need the assumption.
#[test]
fn an_order_by_number_is_no_assumption() {
    assert_eq!(order("KeyFirst"), ("1 2 3 ".to_string(), false));
    assert_eq!(order("CountOnly"), ("4".to_string(), false));
    // Two extensions whose place in the file gives the order by number too.
    assert_eq!(order("TwoExtensions"), ("1 69892 69893 ".to_string(), false));
    // No cell has a field of a table extension on a table of another TableType, so main's order.
    assert_eq!(order("TemporaryWithExtension"), ("1 2 3 69895 ".to_string(), false));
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
/// (Order_ExtensionOfOtherApp and Order_ExtensionFlow). A table with extensions of two apps stays by number, without the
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

/// The extensions of one app go by the name of their file and then by their place in it (Order_ThreeFiles of corpus PR 2321), not by
/// their ids, names or field numbers: each of these gives another order here.
#[test]
fn the_extensions_of_one_app_go_by_file_and_place() {
    let mut b = al_testkit::Built::new(al_testkit::compile_apps(vec![al_testkit::AppSource {
        id: "app".into(),
        name: "app".into(),
        dependencies: vec![],
        files: [
            (
                "Ext1.al",
                r#"
tableextension 69896 "FIO D" extends "FIO Files" { fields { field(69897; D; Integer) { } } }
tableextension 69894 "FIO C" extends "FIO Files" { fields { field(69896; C; Integer) { } } }"#,
            ),
            (
                "Ext2.al",
                r#"tableextension 69895 "FIO A" extends "FIO Files" { fields { field(69899; A; Integer) { } } }"#,
            ),
            (
                "Ext3.al",
                r#"tableextension 69893 "FIO B" extends "FIO Files" { fields { field(69898; B; Integer) { } } }"#,
            ),
            (
                "Table.al",
                r#"
table 69890 "FIO Files" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 69890 C
{
    procedure Order() Numbers: Text
    var RR: RecordRef; I: Integer;
    begin
        RR.Open(Database::"FIO Files");
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;
}"#,
            ),
        ]
        .map(|(file, src)| (file.into(), src.into()))
        .to_vec(),
    }]));
    assumptions::clear_hits();
    assert_eq!(text(b.run_in("C", "Order")), "1 69897 69896 69899 69898 ");
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefFieldIndexOrder));
}

/// The order of FieldIndex(1) to FieldIndex(FieldCount) on a table with one extension per file of `files` (path, extension id, name, field),
/// compiled in the order a folder is read in: by the bytes of the path.
fn order_of_files(mut files: Vec<(&str, u32, &str, u32)>) -> String {
    files.sort();
    let mut sources = vec![(
        "Table.al".to_string(),
        r#"
table 69890 "FIO Files" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 69890 C
{
    procedure Order() Numbers: Text
    var RR: RecordRef; I: Integer;
    begin
        RR.Open(Database::"FIO Files");
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;
}"#
        .to_string(),
    )];
    for (path, id, name, field) in files {
        let src = format!(
            r#"tableextension {id} "FIO {name}" extends "FIO Files" {{ fields {{ field({field}; {name}; Integer) {{ }} }} }}"#
        );
        sources.push((path.to_string(), src));
    }
    sources.sort();
    let mut b = al_testkit::Built::new(al_testkit::compile_apps(vec![al_testkit::AppSource {
        id: "app".into(),
        name: "app".into(),
        dependencies: vec![],
        files: sources,
    }]));
    text(b.run_in("C", "Order"))
}

/// The files go by their whole path as one string, upper and lower case alike (Order_Folders and Order_FileCase of corpus PR 2336). The
/// ids, the names and the field numbers give other orders, and so do the bytes of the path in the second case: Beta, alpha, gamma.
#[test]
fn the_files_go_by_their_path_without_case() {
    let folders = vec![
        ("a/Ext3.al", 69895, "D", 69899),
        ("a/sub/Ext2.al", 69893, "A", 69898),
        ("aa.al", 69896, "B", 69897),
        ("b/Ext1.al", 69894, "C", 69896),
    ];
    assert_eq!(order_of_files(folders), "1 69899 69898 69897 69896 ");
    let case = vec![
        ("case/Beta.al", 69895, "B", 69896),
        ("case/alpha.al", 69894, "C", 69898),
        ("case/gamma.al", 69893, "A", 69897),
    ];
    assert_eq!(order_of_files(case), "1 69898 69896 69897 ");
}

/// The path is compared by the codes of its characters with the letters as capitals, so `_` comes after `a` (Order_Characters of corpus
/// PR 2336); small letters put it before.
#[test]
fn the_characters_of_a_file_name_go_by_their_codes() {
    let files = vec![
        ("N-a.al", 69893, "F", 69899),
        ("N.a.al", 69898, "B", 69894),
        ("N.al", 69892, "D", 69897),
        ("N1.al", 69896, "E", 69893),
        ("Na.al", 69894, "A", 69898),
        ("N_a.al", 69897, "C", 69895),
    ];
    assert_eq!(order_of_files(files), "1 69899 69894 69897 69893 69898 69895 ");
}

/// The path is one string with `/` between the folders, not compared part by part (Order_PathParts of corpus PR 2336). A host that
/// writes `\` gives the same order: as it stands, `\` comes after the digits and would put a1 before a.
#[test]
fn the_folders_are_parts_of_one_string_on_every_host() {
    let files = [
        ("a-b/X.al", 69896, "D", 69898),
        ("a.al", 69897, "A", 69896),
        ("a/X.al", 69894, "C", 69899),
        ("a1/X.al", 69895, "B", 69897),
    ];
    let order = "1 69898 69896 69899 69897 ";
    assert_eq!(order_of_files(files.to_vec()), order);
    let windows = files.map(|(path, ..)| path.replace('/', "\\"));
    let files = (windows.iter().zip(files)).map(|(path, (_, id, name, field))| (path.as_str(), id, name, field));
    assert_eq!(order_of_files(files.collect()), order);
}

/// One app of a test: its id, its dependencies and its files (path, source).
type TestApp<'a> = (&'a str, Vec<&'a str>, Vec<(&'a str, String)>);

/// FieldIndex(1) to FieldIndex(FieldCount) of the table "FIO Shapes" of `apps`, and whether it was marked.
fn order_of_apps(apps: Vec<TestApp>) -> (String, bool) {
    let apps = apps
        .into_iter()
        .map(|(id, deps, files)| al_testkit::AppSource {
            id: id.into(),
            name: id.into(),
            dependencies: deps.iter().map(|d| d.to_string()).collect(),
            files: files.into_iter().map(|(path, src)| (path.to_string(), src)).collect(),
        })
        .collect();
    let mut b = al_testkit::Built::new(al_testkit::compile_apps(apps));
    assumptions::clear_hits();
    let order = text(b.run_in("C", "Order"));
    (
        order,
        assumptions::take_hits().contains(&Assumption::RecordRefFieldIndexOrder),
    )
}

const SHAPES: &str = r#"
table 69890 "FIO Shapes" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 69890 C
{
    procedure Order() Numbers: Text
    var RR: RecordRef; I: Integer;
    begin
        RR.Open(Database::"FIO Shapes");
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9) + ' ';
    end;
}"#;

/// A table extension of "FIO Shapes" with id `id` that adds field `field`, or no field.
fn shape_ext(id: u32, field: Option<u32>) -> String {
    let fields = field.map_or(String::new(), |f| {
        format!("fields {{ field({f}; F{f}; Integer) {{ }} }}")
    });
    format!(r#"tableextension {id} "FIO Shape {id}" extends "FIO Shapes" {{ {fields} }}"#)
}

/// Shapes no cell measures keep main's order, by number, without a mark (al-runner pull request 10899, review round 1; the owner's
/// decision for unmeasured shapes): two extensions of one app on a table of another app (HIGH 1), an extension of a second app that adds
/// no field (MED 1), and a path with a character the cells of corpus PR 2336 do not have (HIGH 2). Each shape by file would give 69899
/// before 69898: the first file of each pair holds 69899 and comes first by the codes of the capital letters (ß as SS).
#[test]
fn unmeasured_shapes_keep_the_order_by_number() {
    let by_number = ("1 69898 69899 ".to_string(), false);
    let other_app = order_of_apps(vec![
        ("base", vec![], vec![("Table.al", SHAPES.to_string())]),
        (
            "ext",
            vec!["base"],
            vec![
                ("Beta.al", shape_ext(69891, Some(69898))),
                ("alpha.al", shape_ext(69892, Some(69899))),
            ],
        ),
    ]);
    assert_eq!(other_app, by_number, "a table of another app");
    let fieldless = order_of_apps(vec![
        (
            "app",
            vec![],
            vec![
                ("Beta.al", shape_ext(69891, Some(69898))),
                ("Table.al", SHAPES.to_string()),
                ("alpha.al", shape_ext(69892, Some(69899))),
            ],
        ),
        ("other", vec!["app"], vec![("Ext.al", shape_ext(69893, None))]),
    ]);
    assert_eq!(fieldless, by_number, "an extension of a second app without fields");
    for (first, second) in [
        ("a b.al", "b.al"),
        ("b.al", "\u{e4}.al"),
        ("Stra\u{df}e.al", "Strasse1.al"),
    ] {
        let files = order_of_apps(vec![(
            "app",
            vec![],
            vec![
                ("Table.al", SHAPES.to_string()),
                (first, shape_ext(69892, Some(69899))),
                (second, shape_ext(69891, Some(69898))),
            ],
        )]);
        assert_eq!(files, by_number, "{first} and {second}");
    }
}

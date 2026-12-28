//! Where Api Web Service (2000000193) is not served (review of PR 12288): install code keeps the answer of a table without
//! a provider, and a read that can reach a page or query of a package without AL source is refused.

use al_ir::{ObjKind, UnsourcedObject, UnsourcedObjects, UnsourcedPackage};
use al_testkit::{Built, refusal, text};
use std::sync::Arc;

const SRC: &str = r#"
table 2000000193 "Api Web Service"
{
    fields
    {
        field(3; "Object Type"; Option) { OptionMembers = ,,,,,Codeunit,,,Page,Query; }
        field(6; "Object ID"; Integer) { }
        field(9; "Service Name"; Text[240]) { }
        field(12; Published; Boolean) { }
        field(14; Publisher; Text[40]) { }
        field(15; Group; Text[40]) { }
        field(18; Version; Text[10]) { }
        field(21; "Package ID"; Guid) { }
    }
    keys { key(PK; "Object Type", "Object ID", "Service Name", Publisher, Group, Version, "Package ID") { } }
}
table 50100 Row { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
page 50101 "One"
{
    PageType = API;
    SourceTable = Row;
    APIPublisher = 'own';
    APIGroup = 'grp';
    APIVersion = 'v1.0';
    EntityName = 'one';
    EntitySetName = 'ones';
    ODataKeyFields = SystemId;
    layout { area(Content) { repeater(R) { field(id; Rec.SystemId) { } } } }
}
codeunit 50110 C
{
    var A: Record "Api Web Service";

    procedure Count_(): Text begin exit(Format(A.Count())); end;
    procedure Empty(): Text begin exit(Format(A.IsEmpty())); end;
    procedure First(): Text begin exit(Format(A.FindFirst())); end;
    procedure GetRow(): Text begin exit(Format(A.Get(A."Object Type"::Page, 50101, 'ones', 'own', 'grp', 'v1.0'))); end;
    procedure InsertRow(): Text begin A.Init(); A.Insert(); exit('ok'); end;
    procedure ModifyRow(): Text begin A.Modify(); exit('ok'); end;
    procedure DeleteRow(): Text begin A.Delete(); exit('ok'); end;
    procedure DeleteAllRows(): Text begin A.DeleteAll(); exit('ok'); end;
    procedure ModifyAllRows(): Text begin A.ModifyAll(Published, false); exit('ok'); end;
    procedure RenameRow(): Text begin A.Rename(A."Object Type", 1, '', '', '', '', A."Package ID"); exit('ok'); end;

    procedure OwnPage(): Text
    begin
        A.SetRange("Object Type", A."Object Type"::Page);
        A.SetRange("Object ID", 50101);
        exit(Format(A.Count()));
    end;

    procedure OwnId(): Text
    begin
        A.SetRange("Object ID", 50101);
        exit(Format(A.Count()));
    end;

    procedure Queries(): Text
    begin
        A.SetRange("Object Type", A."Object Type"::Query);
        exit(Format(A.Count()));
    end;

    procedure ByPublisher(): Text
    begin
        A.SetRange(Publisher, 'own');
        exit(Format(A.Count()));
    end;

    procedure ByServiceName(): Text
    begin
        A.SetRange("Service Name", 'ones');
        exit(Format(A.Count()));
    end;

    procedure PackagePage(): Text
    begin
        A.SetRange("Object Type", A."Object Type"::Page);
        A.SetRange("Object ID", 50300);
        exit(Format(A.Count()));
    end;

    procedure PackagePageKey(): Text
    begin
        exit(Format(A.Get(A."Object Type"::Page, 50300, 'x', 'y', 'z', 'v1.0')));
    end;

    procedure CodeunitOfPackage(): Text
    begin
        A.SetRange("Object ID", 50301);
        exit(Format(A.Count()));
    end;
}
"#;

fn package(objects: &[(ObjKind, i32)]) -> UnsourcedObjects {
    UnsourcedObjects {
        unlisted: Vec::new(),
        packages: vec![UnsourcedPackage {
            app_id: "22222222-0000-0000-0000-000000000031".into(),
            name: "Sym Lib".into(),
            publisher: "Test".into(),
            objects: (objects.iter())
                .map(|&(kind, id)| UnsourcedObject {
                    kind,
                    namespace: String::new(),
                    name: format!("Sym {id}"),
                    id,
                })
                .collect(),
        }],
    }
}

fn built(objects: &[(ObjKind, i32)]) -> Built {
    Built::with(al_testkit::compile(SRC), |e| {
        e.unsourced_objects = Arc::new(package(objects))
    })
}

/// Install code was not measured for this table: every read and write there keeps the refusal of a table that nothing
/// provides, which is what main answers in every session.
#[test]
fn install_code_keeps_the_refusal_of_a_table_without_a_provider() {
    for cell in [
        "Count_",
        "Empty",
        "First",
        "GetRow",
        "InsertRow",
        "ModifyRow",
        "DeleteRow",
        "DeleteAllRows",
        "ModifyAllRows",
        "RenameRow",
    ] {
        let mut b = built(&[]);
        b.session.set_install_scope(true);
        let why = refusal(b.run_in("C", cell));
        assert!(
            why.contains("platform table 'Api Web Service' (2000000193) has no provider"),
            "{cell}: {why}"
        );
    }
}

#[test]
fn the_test_session_reads_the_rows_before_and_after_install_code() {
    let mut b = built(&[]);
    assert_eq!(text(b.run_in("C", "Count_")), "1");
    b.session.set_install_scope(true);
    refusal(b.run_in("C", "Count_"));
    b.session.set_install_scope(false);
    assert_eq!(text(b.run_in("C", "Count_")), "1");
}

/// A package without source can declare API pages and API queries the listing does not know: a read that can reach one is
/// refused. Its symbol file gives no PageType (ADR-013, amendment 2026-12-26), so every page and query of it counts.
#[test]
fn a_read_that_can_reach_a_page_or_query_of_a_package_without_source_is_refused() {
    for cell in [
        "Count_",
        "Empty",
        "ByPublisher",
        "ByServiceName",
        "PackagePage",
        "PackagePageKey",
    ] {
        let mut b = built(&[(ObjKind::Page, 50300)]);
        let why = refusal(b.run_in("C", cell));
        assert!(why.contains("page object 50300 \"Sym 50300\""), "{cell}: {why}");
        assert!(
            why.contains("the skipped dependency `Sym Lib` by Test declares it"),
            "{cell}: {why}"
        );
    }
}

/// FindFirst reads the first row in key order: it is refused only when the package's object sorts before every listed one.
#[test]
fn find_first_is_refused_only_when_the_package_object_sorts_first() {
    let mut b = built(&[(ObjKind::Page, 50300)]);
    assert_eq!(text(b.run_in("C", "First")), "Yes");
    let mut b = built(&[(ObjKind::Page, 50000)]);
    let why = refusal(b.run_in("C", "First"));
    assert!(why.contains("page object 50000 \"Sym 50000\""), "{why}");
}

#[test]
fn a_read_that_cannot_reach_an_object_of_a_package_without_source_is_answered() {
    for (cell, expected) in [
        ("OwnPage", "1"),
        ("OwnId", "1"),
        ("Queries", "0"),
        ("GetRow", "Yes"),
        ("CodeunitOfPackage", "0"),
    ] {
        let mut b = built(&[
            (ObjKind::Page, 50300),
            (ObjKind::Codeunit, 50301),
            (ObjKind::Table, 50302),
        ]);
        assert_eq!(text(b.run_in("C", cell)), expected, "{cell}");
    }
    // A package that declares no page and no query hides no row.
    let mut b = built(&[(ObjKind::Codeunit, 50301), (ObjKind::Table, 50302)]);
    assert_eq!(text(b.run_in("C", "Count_")), "1");
}

/// Searches that start at a key of page 50300, of which only Object Type and Object ID are known: its unmeasured rows
/// can sort on either side of any such position.
const SCANS: &str = r#"
    procedure At(Id: Integer; Name: Text; Which: Text): Text
    begin
        A.Init();
        A."Object Type" := A."Object Type"::Page;
        A."Object ID" := Id;
        A."Service Name" := Name;
        exit(Format(A.Find(Which)));
    end;

    procedure AfterBlankKey(): Text
    begin
        A.SetRange("Object Type", A."Object Type"::Page);
        A.SetRange("Object ID", 50300);
        exit(At(50300, '', '>'));
    end;

    procedure AfterNamedKey(): Text
    begin
        A.SetRange("Object ID", 50300);
        exit(At(50300, 'x', '>'));
    end;

    procedure BeforeBlankKey(): Text
    begin
        A.SetRange("Object ID", 50300);
        exit(At(50300, '', '<'));
    end;

    procedure AfterByName(): Text
    begin
        A.SetCurrentKey("Service Name");
        A.SetRange("Object ID", 50300);
        exit(At(50300, 'x', '>'));
    end;

    procedure BeforeOwnKey(): Text
    begin
        A.SetRange("Object ID", 50101);
        exit(At(50101, '', '<'));
    end;

    procedure AfterPackage(): Text
    begin
        A.SetRange("Object ID", 50101);
        exit(At(50300, '', '>'));
    end;
"#;

/// Every kind and direction of search over the rows of page 50101 and query 50120. `From` stands before ('') or after
/// ('zz') the row of an object, without a read.
const SEARCHES: &str = r#"
query 50120 "Two"
{
    QueryType = API;
    APIPublisher = 'own';
    APIGroup = 'grp';
    APIVersion = 'v1.0';
    EntityName = 'two';
    EntitySetName = 'twos';
    elements { dataitem(R; Row) { column(Id; Id) { } } }
}
codeunit 50112 E
{
    var A: Record "Api Web Service";

    local procedure Found(Ok: Boolean): Text
    begin
        if not Ok then exit('none');
        exit(Format(A."Object ID"));
    end;

    local procedure From(Id: Integer; Name: Text)
    begin
        A."Object Type" := A."Object Type"::Page;
        if Id = 50120 then A."Object Type" := A."Object Type"::Query;
        A."Object ID" := Id;
        A."Service Name" := Name;
    end;

    local procedure Pages() begin A.SetRange("Object Type", A."Object Type"::Page); end;

    procedure First(): Text begin exit(Found(A.FindFirst())); end;
    procedure Last(): Text begin exit(Found(A.FindLast())); end;
    procedure FirstPage(): Text begin Pages(); exit(Found(A.FindFirst())); end;
    procedure LastPage(): Text begin Pages(); exit(Found(A.FindLast())); end;
    procedure SetUp(): Text begin exit(Found(A.FindSet())); end;
    procedure SetDown(): Text begin A.Ascending(false); exit(Found(A.FindSet())); end;
    procedure FirstDown(): Text begin A.Ascending(false); exit(Found(A.FindFirst())); end;
    procedure LastDown(): Text begin A.Ascending(false); exit(Found(A.FindLast())); end;
    procedure PageToQuery(): Text begin From(50101, 'zz'); exit(Found(A.Next() <> 0)); end;
    procedure QueryToPage(): Text begin From(50120, ''); exit(Found(A.Next(-1) <> 0)); end;
    procedure QueryToPageFiltered(): Text begin Pages(); From(50120, ''); exit(Found(A.Next(-1) <> 0)); end;
    procedure PageToStart(): Text begin From(50101, ''); exit(Found(A.Next(-1) <> 0)); end;
    procedure QueryToEnd(): Text begin From(50120, 'zz'); exit(Found(A.Next() <> 0)); end;
    procedure FindUp(): Text begin From(50101, 'zz'); exit(Found(A.Find('>'))); end;
    procedure FindDown(): Text begin From(50120, ''); exit(Found(A.Find('<'))); end;
    procedure NameLast(): Text begin A.SetCurrentKey("Service Name"); exit(Found(A.FindLast())); end;
    procedure IdFirst(): Text begin A.SetCurrentKey("Object ID"); exit(Found(A.FindFirst())); end;
    procedure IdLast(): Text begin A.SetCurrentKey("Object ID"); exit(Found(A.FindLast())); end;
    procedure CountAll(): Text begin exit(Format(A.Count())); end;
    procedure CountPages(): Text begin Pages(); exit(Format(A.Count())); end;
    procedure EmptyPages(): Text begin Pages(); exit(Format(A.IsEmpty())); end;
}
"#;

/// The rows of API objects nobody measured, on a build that declares the newer columns.
const SHAPES: &str = r#"
page 50102 "No Publisher"
{
    PageType = API;
    SourceTable = Row;
    EntityName = 'nopub';
    EntitySetName = 'nopubs';
    ODataKeyFields = SystemId;
    layout { area(Content) { repeater(R) { field(id; Rec.SystemId) { } } } }
}
page 50103 "Old Pending"
{
    PageType = API;
    SourceTable = Row;
    APIPublisher = 'own';
    APIGroup = 'grp';
    APIVersion = 'v1.0';
    EntityName = 'pending';
    EntitySetName = 'pendings';
    ODataKeyFields = SystemId;
    ObsoleteState = Pending;
    layout { area(Content) { repeater(R) { field(id; Rec.SystemId) { } } } }
}
page 50104 "Old No"
{
    PageType = API;
    SourceTable = Row;
    APIPublisher = 'own';
    APIGroup = 'grp';
    APIVersion = 'v1.0';
    EntityName = 'kept';
    EntitySetName = 'kepts';
    ODataKeyFields = SystemId;
    ObsoleteState = No;
    layout { area(Content) { repeater(R) { field(id; Rec.SystemId) { } } } }
}
codeunit 50111 D
{
    var A: Record "Api Web Service";

    local procedure One(Id: Integer): Text
    begin
        A.Reset();
        A.SetRange("Object ID", Id);
        exit(Format(A.Count()));
    end;

    procedure Plain(): Text begin exit(One(50101)); end;
    procedure NoPublisher(): Text begin exit(One(50102)); end;
    procedure Pending(): Text begin exit(One(50103)); end;
    procedure ExplicitNo(): Text begin exit(One(50104)); end;

    local procedure Without(Id: Integer; FieldNo: Integer): Text
    var R: RecordRef; F: FieldRef; G: FieldRef;
    begin
        R.Open(2000000193);
        F := R.Field(6);
        F.SetRange(Id);
        G := R.Field(FieldNo);
        if FieldNo >= 24 then G.SetRange(false) else G.SetRange('nothing');
        exit(Format(R.Count()));
    end;

    procedure ByObjectName(): Text begin exit(Without(50102, 22)); end;
    procedure ByNamespace(): Text begin exit(Without(50102, 23)); end;
    procedure ByInsert(): Text begin exit(Without(50102, 24)); end;
    procedure ByModify(): Text begin exit(Without(50102, 25)); end;
    procedure ByDelete(): Text begin exit(Without(50102, 26)); end;
}
"#;

const NEW_COLUMNS: &str = r#"field(22; "Object Name"; Text[30]) { }
        field(23; "AL Namespace"; Text[500]) { }
        field(24; "Insert Allowed"; Boolean) { }
        field(25; "Modify Allowed"; Boolean) { }
        field(26; "Delete Allowed"; Boolean) { }
    }
    keys {"#;

fn scans(objects: &[(ObjKind, i32)]) -> Built {
    let at = SRC.rfind('}').expect("the codeunit ends");
    let src = format!("{}{SCANS}}}\n", &SRC[..at]);
    Built::with(al_testkit::compile(&src), |e| {
        e.unsourced_objects = Arc::new(package(objects))
    })
}

fn shapes(bc: &str) -> Built {
    let src = SRC.replacen("}\n    keys {", NEW_COLUMNS, 1);
    let src = format!("{src}{SHAPES}");
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    Built::with(al_testkit::compile(&src), |e| e.target = Some(target))
}

#[test]
fn a_positioned_search_from_inside_the_keys_of_an_unmeasured_object_is_refused() {
    for cell in ["AfterBlankKey", "AfterNamedKey", "BeforeBlankKey", "AfterByName"] {
        refusal(scans(&[(ObjKind::Page, 50300)]).run_in("C", cell));
    }
    // Keys of another object decide: nothing of page 50300 is before page 50101 or after its own keys.
    for (cell, expected) in [("BeforeOwnKey", "No"), ("AfterPackage", "No")] {
        let got = scans(&[(ObjKind::Page, 50300)]).run_in("C", cell);
        assert_eq!(text(got), expected, "{cell}");
    }
}

/// One row of the table of searches: the search, its answer, and the unknown objects that refuse it, by their place next
/// to page 50101 and query 50120 (page 50000, page 50300, query 50050, query 50300 in key order).
type Search = (&'static str, &'static str, [bool; 4]);

const SEARCHES_REFUSED: &[Search] = &[
    ("First", "50101", [true, false, false, false]),
    ("SetUp", "50101", [true, false, false, false]),
    ("LastDown", "50101", [true, false, false, false]),
    ("Last", "50120", [false, false, false, true]),
    ("SetDown", "50120", [false, false, false, true]),
    ("FirstDown", "50120", [false, false, false, true]),
    ("FirstPage", "50101", [true, false, false, false]),
    ("LastPage", "50101", [false, true, false, false]),
    ("PageToQuery", "50120", [false, true, true, false]),
    ("FindUp", "50120", [false, true, true, false]),
    ("QueryToPage", "50101", [false, true, true, false]),
    ("FindDown", "50101", [false, true, true, false]),
    ("QueryToPageFiltered", "50101", [false, true, false, false]),
    ("PageToStart", "none", [true, false, false, false]),
    ("QueryToEnd", "none", [false, false, false, true]),
    // The place in an order by a column nobody knows can be any; the object ID is known.
    ("NameLast", "50120", [true, true, true, true]),
    ("IdFirst", "50101", [true, false, true, false]),
    ("IdLast", "50120", [false, true, false, true]),
    ("CountAll", "2", [true, true, true, true]),
    ("CountPages", "1", [true, true, false, false]),
    ("EmptyPages", "No", [true, true, false, false]),
];

fn searches(unsourced: UnsourcedObjects) -> Built {
    Built::with(al_testkit::compile(&format!("{SRC}{SEARCHES}")), |e| {
        e.unsourced_objects = Arc::new(unsourced)
    })
}

fn unlisted() -> UnsourcedObjects {
    UnsourcedObjects {
        packages: Vec::new(),
        unlisted: vec!["`Lost Lib` by Test".into()],
    }
}

/// A search of any kind and direction is answered only when no unknown row can lie in the part of the key it passed.
#[test]
fn a_search_is_refused_exactly_when_an_unknown_row_can_lie_where_it_passed() {
    let places = [
        (ObjKind::Page, 50000),
        (ObjKind::Page, 50300),
        (ObjKind::Query, 50050),
        (ObjKind::Query, 50300),
    ];
    let mut wrong = Vec::new();
    for &(cell, answer, refused) in SEARCHES_REFUSED {
        assert_eq!(text(searches(package(&[])).run_in("E", cell)), answer, "{cell}");
        for (place, refused) in places.iter().zip(refused) {
            let got = searches(package(&[*place])).run_in("E", cell);
            let right = match &got {
                Ok(_) => !refused && text(got) == answer,
                Err(_) => refused && refusal(got).contains("the skipped dependency `Sym Lib` by Test"),
            };
            if !right {
                wrong.push(format!("{cell} with {} {}", place.0, place.1));
            }
        }
        // The objects of a dependency that cannot be listed can have any ID.
        let got = searches(unlisted()).run_in("E", cell);
        if got.is_ok() || !refusal(got).contains("`Lost Lib` by Test") {
            wrong.push(format!("{cell} with a dependency that cannot be listed"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn a_package_whose_objects_are_not_known_hides_an_unknown_number_of_rows() {
    let unlisted = || Built::with(al_testkit::compile(SRC), |e| e.unsourced_objects = Arc::new(unlisted()));
    for cell in [
        "Count_",
        "Empty",
        "First",
        "OwnPage",
        "OwnId",
        "Queries",
        "PackagePageKey",
        "GetRow",
    ] {
        let why = refusal(unlisted().run_in("C", cell));
        assert!(why.contains("`Lost Lib` by Test"), "{cell}: {why}");
    }
}

#[test]
fn a_column_nobody_measured_for_an_object_cannot_leave_its_row_out() {
    for cell in ["ByObjectName", "ByNamespace", "ByInsert", "ByModify", "ByDelete"] {
        let why = refusal(shapes("29.0").run_in("D", cell));
        assert!(why.contains("'No Publisher'"), "{cell}: {why}");
    }
}

#[test]
fn obsolete_state_is_served_as_far_as_it_was_measured() {
    for bc in ["27.5", "28.5", "29.0"] {
        let mut b = shapes(bc);
        assert_eq!(text(b.run_in("D", "Plain")), "1", "{bc}");
        let why = refusal(b.run_in("D", "ExplicitNo"));
        assert!(why.contains("ObsoleteState"), "{bc}: {why}");
    }
    assert_eq!(text(shapes("28.5").run_in("D", "Pending")), "1");
    for bc in ["27.5", "29.0"] {
        refusal(shapes(bc).run_in("D", "Pending"));
    }
}

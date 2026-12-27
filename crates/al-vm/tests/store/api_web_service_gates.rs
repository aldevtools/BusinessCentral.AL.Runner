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

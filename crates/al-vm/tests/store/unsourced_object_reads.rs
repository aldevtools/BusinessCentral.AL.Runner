//! A virtual table that lists objects or their parts, in a run with a package without AL source (runner issue 8099, review
//! of PR 12147): BC has that app installed, so a read that names one of its objects is refused. Every other read is
//! answered as before.

use al_ir::{ObjKind, UnsourcedObject, UnsourcedObjects, UnsourcedPackage};
use al_testkit::{Built, refusal, text};
use std::sync::Arc;

const SRC: &str = r#"
table 2000000038 AllObj
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
table 2000000058 AllObjWithCaption
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
        field(20; "Object Caption"; Text[249]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
table 2000000041 Field
{
    fields
    {
        field(1; TableNo; Integer) { }
        field(2; "No."; Integer) { }
        field(3; TableName; Text[30]) { }
    }
    keys { key(PK; TableNo, "No.") { } }
}
table 50100 Held { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
codeunit 130450 T130450 { }
codeunit 130451 T130451 { }
codeunit 130452 T130452 { }
codeunit 130453 T130453 { }
codeunit 130454 T130454 { }
codeunit 130455 T130455 { }
codeunit 50101 C
{
    procedure AllGet() var O: Record AllObj; begin O.Get(O."Object Type"::Codeunit, 50300); end;
    procedure AllEmpty() var O: Record AllObj; b: Boolean; begin
        O.SetRange("Object Type", O."Object Type"::Codeunit); O.SetRange("Object ID", 50300); b := O.IsEmpty(); end;
    procedure AllCount() var O: Record AllObj; i: Integer; begin O.SetRange("Object ID", 50300); i := O.Count(); end;
    procedure AllName() var O: Record AllObj; b: Boolean; begin O.SetRange("Object Name", 'Sym Cu'); b := O.IsEmpty(); end;
    procedure AllList() var O: Record AllObj; b: Boolean; begin O.SetFilter("Object ID", '1|50300'); b := O.FindSet(); end;
    procedure AllData() var O: Record AllObj; begin O.Get(O."Object Type"::TableData, 50333); end;
    procedure CaptionGet() var O: Record AllObjWithCaption; begin O.Get(O."Object Type"::Table, 50333); end;
    procedure CaptionEmpty() var O: Record AllObjWithCaption; b: Boolean; begin O.SetRange("Object ID", 50333); b := O.IsEmpty(); end;
    procedure CaptionCount() var O: Record AllObjWithCaption; i: Integer; begin O.SetRange("Object ID", 50333); i := O.Count(); end;
    procedure FieldGet() var F: Record Field; begin F.Get(50333, 1); end;
    procedure FieldEmpty() var F: Record Field; b: Boolean; begin F.SetRange(TableNo, 50333); b := F.IsEmpty(); end;
    procedure FieldCount() var F: Record Field; i: Integer; begin F.SetRange(TableNo, 50333); i := F.Count(); end;
    procedure FieldName() var F: Record Field; b: Boolean; begin F.SetRange(TableName, 'Sym Table'); b := F.FindFirst(); end;

    // FILTERGROUP(-1): its filters are alternatives, and one of them names the object.
    procedure GroupOne() var O: Record AllObj; b: Boolean; begin
        O.FilterGroup(-1); O.SetRange("Object ID", 50300); b := O.IsEmpty(); end;
    procedure GroupTwo() var O: Record AllObj; i: Integer; begin
        O.FilterGroup(-1); O.SetRange("Object ID", 50300); O.SetRange("Object Name", 'Other'); i := O.Count(); end;
    procedure GroupType() var O: Record AllObj; b: Boolean; begin
        O.SetRange("Object Type", O."Object Type"::Codeunit);
        O.FilterGroup(-1); O.SetRange("Object ID", 50300); b := O.FindSet(); end;
    procedure GroupName() var O: Record AllObj; b: Boolean; begin
        O.FilterGroup(-1); O.SetRange("Object Name", 'Sym Cu'); b := O.FindFirst(); end;
    procedure GroupField() var F: Record Field; b: Boolean; begin
        F.FilterGroup(-1); F.SetRange(TableNo, 50333); b := F.IsEmpty(); end;
    // The group has a filter on a column the package does not give, so it leaves the group open.
    procedure GroupCaption() var O: Record AllObjWithCaption; b: Boolean; begin
        O.SetRange("Object ID", 50300);
        O.FilterGroup(-1); O.SetRange("Object Caption", 'x'); O.SetRange("Object Name", 'Other'); b := O.IsEmpty(); end;

    // Answered: the group names a loaded object; the type outside the group is another; the group leaves out the object
    // that the filter outside it names.
    procedure GroupKept(): Text
    var
        O: Record AllObj;
        P: Record AllObj;
        Q: Record AllObj;
        R: Text;
    begin
        O.FilterGroup(-1);
        O.SetRange("Object ID", 50101);
        R := Format(O.Count());
        P.SetRange("Object Type", P."Object Type"::Table);
        P.FilterGroup(-1);
        P.SetRange("Object ID", 50300);
        R += Format(P.Count());
        Q.SetRange("Object ID", 50300);
        Q.FilterGroup(-1);
        Q.SetRange("Object Name", 'Other');
        R += Format(Q.Count());
        exit(R);
    end;

    // An id that no package has.
    procedure NoSuchId(): Boolean var O: Record AllObj; begin exit(O.Get(O."Object Type"::Codeunit, 50999)); end;

    // Reads that name no object of the package: an unfiltered one, one by type, one over a range, one of a loaded object,
    // and one of another kind's id.
    procedure Kept(): Text
    var
        O: Record AllObj;
        F: Record Field;
        R: Text;
    begin
        R := Format(O.IsEmpty());
        O.SetRange("Object Type", O."Object Type"::Codeunit);
        R += Format(O.Count() > 0);
        O.SetRange("Object ID", 50000, 59999);
        R += Format(O.Count());
        R += Format(O.Get(O."Object Type"::Codeunit, 50101));
        R += Format(O.Get(O."Object Type"::Table, 50300));
        F.SetRange(TableNo, 50100);
        F.SetRange("No.", 1);
        R += Format(F.Count());
        exit(R);
    end;

    procedure Absent(): Boolean var O: Record AllObj; begin exit(O.Get(O."Object Type"::Codeunit, 50300)); end;
}
"#;

fn package() -> UnsourcedObjects {
    let object = |kind, name: &str, id| UnsourcedObject {
        kind,
        namespace: String::new(),
        name: name.into(),
        id,
    };
    UnsourcedObjects {
        unlisted: Vec::new(),
        packages: vec![UnsourcedPackage {
            app_id: "22222222-0000-0000-0000-000000000031".into(),
            name: "Sym Lib".into(),
            publisher: "Test".into(),
            objects: vec![
                object(ObjKind::Codeunit, "Sym Cu", 50300),
                object(ObjKind::Table, "Sym Table", 50333),
            ],
        }],
    }
}

fn built() -> Built {
    Built::with(al_testkit::compile(SRC), |e| e.unsourced_objects = Arc::new(package()))
}

#[test]
fn a_read_that_names_an_object_of_a_package_without_source_is_refused() {
    let mut b = built();
    let cells = [
        "AllGet",
        "AllEmpty",
        "AllCount",
        "AllName",
        "AllList",
        "AllData",
        "CaptionGet",
        "CaptionEmpty",
        "CaptionCount",
        "FieldGet",
        "FieldEmpty",
        "FieldCount",
        "FieldName",
        "GroupOne",
        "GroupTwo",
        "GroupType",
        "GroupName",
        "GroupField",
        "GroupCaption",
    ];
    for cell in cells {
        let why = refusal(b.run_in("C", cell));
        // The object is the codeunit or the table of the package: the reason names it and its app.
        let object = if ["Caption", "Field", "AllData", "GroupField"]
            .iter()
            .any(|p| cell.starts_with(p))
        {
            "table object 50333 \"Sym Table\""
        } else {
            "codeunit object 50300 \"Sym Cu\""
        };
        assert!(why.contains(object), "{cell}: {why}");
        assert!(
            why.contains("the skipped dependency `Sym Lib` by Test declares it"),
            "{cell}: {why}"
        );
    }
}

#[test]
fn a_read_that_names_no_such_object_is_answered() {
    let mut b = built();
    assert_eq!(text(b.run_in("C", "Kept")), "NoYes1YesNo1");
    assert_eq!(text(b.run_in("C", "GroupKept")), "100");
    assert!(matches!(
        b.run_in("C", "NoSuchId"),
        Ok(al_builtins::value::Value::Boolean(false))
    ));
    let mut without = Built::new(al_testkit::compile(SRC));
    assert!(matches!(
        without.run_in("C", "Absent"),
        Ok(al_builtins::value::Value::Boolean(false))
    ));
}

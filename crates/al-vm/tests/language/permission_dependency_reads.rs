//! al-runner issue 7524: a read of a table of a dependency app (the Base Application) under a permission set that
//! does not grant it. Pinned by corpus:"LT AE Dependency Reads" (PR 1267; BC 27, 28, 29): with rows
//! in the table the read is denied (DB:ClientReadDenied); on an empty table typed reads raise nothing.
//!
//! A table of a dependency app that is empty in the store is known to be empty only when test data (the restored
//! company, ADR-020) is loaded: then the store holds the database's full content. Without test data BC's database may
//! hold demo rows the runtime does not have, so the read refuses.

use al_host::testdata::{Cell, TableError, TableProvider, TableRequest, TableRows, TestData};
use al_sema::workspace::AppKind;
use al_testkit::{AppSource, Built};
use std::sync::Arc;

const BASE: &str = r#"
table 50200 "DR Dep"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}
"#;

const TEST: &str = r#"
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 50201 "DR Own"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 50200 "DR Own Only"
{
    Assignable = true;
    Permissions = tabledata "DR Own" = R;
}

codeunit 50200 "DR Probe"
{
    local procedure Lower()
    var
        H: DotNet PermissionTestHelper;
    begin
        H := H.PermissionTestHelper();
        H.AddEffectivePermissionSet('DR OWN ONLY');
    end;

    procedure Seed()
    var
        Rec: Record "DR Dep";
    begin
        Rec.Code := 'A';
        Rec.Insert();
    end;

    procedure EmptyFindFirst(): Text
    var
        Rec: Record "DR Dep";
    begin
        Lower();
        if Rec.FindFirst() then;
        exit('ok');
    end;

    procedure RowsFindFirst(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        if Rec.FindFirst() then;
        exit('ok');
    end;

    procedure RowsNext(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        if Rec.Next() = 0 then;
        exit('ok');
    end;

    procedure RowsGetBySystemIdExisting(): Text
    var
        Rec: Record "DR Dep";
        Id: Guid;
    begin
        Seed();
        Rec.FindFirst();
        Id := Rec.SystemId;
        Clear(Rec);
        Lower();
        if Rec.GetBySystemId(Id) then;
        exit('ok');
    end;

    procedure RowsGetBySystemIdMissing(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        if Rec.GetBySystemId(CreateGuid()) then;
        exit('ok');
    end;

    procedure RowsFilterNoMatch(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        Rec.SetRange(Code, 'ZZ');
        if Rec.FindFirst() then;
        exit('ok');
    end;

    procedure RowsIsEmptyNoMatch(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        Rec.SetRange(Code, 'ZZ');
        if not Rec.IsEmpty() then
            exit('not empty');
        exit('ok');
    end;

    procedure RowsFindEqualBlankKey(): Text
    var
        Rec: Record "DR Dep";
    begin
        Seed();
        Lower();
        if Rec.Find('=') then;
        exit('ok');
    end;

    procedure RowsRecordRefGetExisting(): Text
    var
        Rec: Record "DR Dep";
        RecRef: RecordRef;
        Id: RecordId;
    begin
        Seed();
        Rec.FindFirst();
        Id := Rec.RecordId();
        Lower();
        RecRef.Open(Database::"DR Dep");
        RecRef.Get(Id);
        exit('ok');
    end;
}
"#;

const DENIED: &str = "Sorry, the current permissions prevented the action. (TableData 50200 DR Dep Read";

fn built(test_data: bool) -> Built {
    let l = lowered();
    if !test_data {
        return Built::new(l);
    }
    with_rows(l, Err(TableError::Absent))
}

fn lowered() -> al_sema::lower::Lowered {
    let apps = vec![
        AppSource {
            id: "base".into(),
            name: "Base Application".into(),
            dependencies: vec![],
            files: vec![("b.al".into(), BASE.into())],
        },
        AppSource {
            id: "test".into(),
            name: "Test".into(),
            dependencies: vec!["base".into()],
            files: vec![("t.al".into(), TEST.into())],
        },
    ];
    let kinds = vec![AppKind::Dependency, AppKind::Workspace];
    let (ws, l) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    l
}

type Read = Result<Arc<TableRows>, TableError>;

/// A run whose restored company, of a whole database, answers `read` for every table.
fn with_rows(l: al_sema::lower::Lowered, read: Read) -> Built {
    with_source(l, read, true)
}

/// As [`with_rows`], from a whole database or, as a configuration package is, from a part of one.
fn with_source(l: al_sema::lower::Lowered, read: Read, whole: bool) -> Built {
    struct Restored(Read, bool);
    impl TableProvider for Restored {
        fn company(&self) -> &str {
            "C"
        }
        fn source(&self) -> String {
            "restored".into()
        }
        fn read(&self, _: &TableRequest) -> Read {
            self.0.clone()
        }
        fn holds_every_row(&self) -> bool {
            self.1
        }
    }
    let mut engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    Arc::get_mut(&mut engine).expect("not shared").test_data = Some(TestData::new(Arc::new(Restored(read, whole))));
    Built {
        session: al_vm::Session::new(engine),
        lowered: l,
    }
}

fn denied(routine: &str, test_data: bool) {
    let r = built(test_data).run_in("DR Probe", routine);
    assert!(
        matches!(r, Err(al_builtins::native::Signal::Error(..))),
        "{routine}: {r:?}"
    );
    let msg = al_testkit::error_message(r);
    assert!(msg.starts_with(DENIED), "{routine}: {msg}");
}

fn ok(routine: &str, test_data: bool) {
    let r = built(test_data).run_in("DR Probe", routine);
    assert_eq!(al_testkit::text(r), "ok", "{routine}");
}

fn refused(routine: &str, test_data: bool) {
    let r = built(test_data).run_in("DR Probe", routine);
    assert!(
        matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
        "{routine}: {r:?}"
    );
}

#[test]
fn empty_dependency_table_with_test_data_is_known_empty() {
    ok("EmptyFindFirst", true);
}

#[test]
fn empty_dependency_table_without_test_data_refuses() {
    refused("EmptyFindFirst", false);
}

#[test]
fn rows_deny_each_pinned_shape() {
    denied("RowsFindFirst", false);
    denied("RowsNext", false);
    denied("RowsGetBySystemIdExisting", false);
    denied("RowsFilterNoMatch", false);
    denied("RowsRecordRefGetExisting", false);
}

/// Without test data BC's database may hold a demo row that matches, and BC then denies.
#[test]
fn is_empty_that_matches_no_row_needs_test_data() {
    ok("RowsIsEmptyNoMatch", true);
    refused("RowsIsEmptyNoMatch", false);
}

/// The backup names the table, but its rows did not load: the store reads as empty, and BC's database may hold a row that
/// matches (al-runner issue 7854, review of PR 10879).
#[test]
fn a_table_whose_rows_did_not_load_is_not_known() {
    let unreadable = || Err(TableError::Reader("page 7 is torn".into()));
    // No column of the rows is a field of the table, so they are not converted.
    let unconverted = || {
        Ok(Arc::new(TableRows {
            columns: vec!["Nothing".into()],
            rows: vec![vec![Cell::Int(1)]],
        }))
    };
    for routine in ["EmptyFindFirst", "RowsIsEmptyNoMatch"] {
        for read in [unreadable(), unconverted()] {
            let r = with_rows(lowered(), read).run_in("DR Probe", routine);
            assert!(
                matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
                "{routine}: {r:?}"
            );
        }
    }
}

/// The same read with the rows loaded: a row of the backup that matches is denied, and one that does not match is known not to.
#[test]
fn a_loaded_table_answers_by_its_rows() {
    let holds = |code: &str| {
        let rows = TableRows {
            columns: vec!["Code".into()],
            rows: vec![vec![Cell::Text(code.into())]],
        };
        with_rows(lowered(), Ok(Arc::new(rows))).run_in("DR Probe", "RowsIsEmptyNoMatch")
    };
    assert_eq!(al_testkit::text(holds("B")), "ok");
    let msg = al_testkit::error_message(holds("ZZ"));
    assert!(msg.starts_with(DENIED), "{msg}");
}

/// A configuration package leaves out tables and rows, so a local row that does not match says nothing about BC's database
/// (al-runner issue 7854, review of PR 10879). The same local rows with a whole database: a table it does not have is empty.
#[test]
fn a_source_that_is_not_a_whole_database_does_not_make_the_rows_known() {
    let row = |code: &str| {
        Ok(Arc::new(TableRows {
            columns: vec!["Code".into()],
            rows: vec![vec![Cell::Text(code.into())]],
        }))
    };
    let read = |rows: Read, whole| with_source(lowered(), rows, whole).run_in("DR Probe", "RowsIsEmptyNoMatch");
    for rows in [Err(TableError::Absent), row("B")] {
        let r = read(rows.clone(), false);
        assert!(matches!(r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
        assert_eq!(al_testkit::text(read(rows, true)), "ok");
    }
    let msg = al_testkit::error_message(read(row("ZZ"), true));
    assert!(msg.starts_with(DENIED), "{msg}");
}

/// A table that a configuration package leaves out reads as empty, but BC's database may hold rows of it: an empty
/// dependency table is known empty only from a whole database. Otherwise it keeps main's answer, empty, under the
/// assumption (al-runner issue 7854, review of PR 10879, round 3).
#[test]
fn an_omitted_package_table_is_not_known_empty() {
    let read = |whole| {
        al_builtins::assumptions::take_hits();
        let r = al_testkit::text(
            with_source(lowered(), Err(TableError::Absent), whole).run_in("DR Probe", "EmptyFindFirst"),
        );
        (r, al_builtins::assumptions::take_hits())
    };
    assert_eq!(
        read(false),
        (
            "ok".to_string(),
            vec![al_builtins::assumptions::Assumption::ReadNoMatchWithoutGrant]
        )
    );
    assert_eq!(read(true), ("ok".to_string(), vec![]));
}

#[test]
fn rows_pinned_ok_shapes() {
    ok("RowsGetBySystemIdMissing", false);
    ok("RowsFindEqualBlankKey", false);
}

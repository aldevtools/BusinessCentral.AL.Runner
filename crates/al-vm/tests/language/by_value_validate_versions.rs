//! The statement path of the by-value Validate hand-on (assumption `by-value-validate-hand-on`) per BC major
//! (`al_version::by_value_validate_statement_served`): measured on BC 29 only (corpus PR 2060, open, the legs of the older majors
//! have not run). BC 27 and 28 take no statement path: the table's local procedure gets its copy under
//! `by-value-record-copy` (this source passes on Business Central of the 27 and 28 series). BC 29 serves the fresh copy and marks the entry, a later major serves the
//! same answer and marks `version-inherits-nearest-measured` on the read of the copy's view as well (ADR-015 3.4).

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_sema::workspace::AppSource;
use al_version::{BcVersion, Target};
use al_vm::{Engine, Session};

const SRC: &str = r#"
table 61000 "BV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Status; Integer) { }
        field(3; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    local procedure Check(Row: Record "BV Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

codeunit 61002 "BV Helper"
{
    procedure Validate()
    var
        R: Record "BV Row";
    begin
        R.Id := 1;
        R.Insert();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
    end;
}

codeunit 61001 "BV Test"
{
    Subtype = Test;

    [Test]
    procedure Filtered()
    var
        Helper: Codeunit "BV Helper";
    begin
        Helper.Validate();
    end;
}
"#;

fn run(bc: &str) -> (Result<(), Signal>, Vec<Assumption>) {
    let target = Target::for_bc(BcVersion::parse(bc).unwrap());
    let apps = vec![AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".into(), SRC.into())],
    }];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "BV Test").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "Filtered")
        .unwrap();
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::with_target(l.program, blocked, Some(target));
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    take_hits();
    let r = s.call(oi, ri, inst, vec![]).map(|_| ());
    (r, take_hits())
}

#[test]
fn bc_27_and_28_serve_the_record_copy_and_not_the_statement_path() {
    for bc in ["27.5", "28.5"] {
        let (r, hits) = run(bc);
        assert!(r.is_ok(), "BC {bc}: {r:?}");
        assert!(hits.contains(&Assumption::ByValueRecordCopy), "BC {bc}: {hits:?}");
        assert!(!hits.contains(&Assumption::ByValueValidateHandOn), "BC {bc}: {hits:?}");
    }
}

#[test]
fn bc_29_serves_the_copy_and_marks_the_entry_only() {
    let (r, hits) = run("29.0");
    assert!(r.is_ok(), "{r:?}");
    assert!(hits.contains(&Assumption::ByValueValidateHandOn), "{hits:?}");
    assert!(!hits.contains(&Assumption::VersionInheritsNearestMeasured), "{hits:?}");
}

#[test]
fn bc_30_serves_the_copy_and_marks_the_entry_and_the_inheritance() {
    let (r, hits) = run("30");
    assert!(r.is_ok(), "{r:?}");
    assert!(hits.contains(&Assumption::ByValueValidateHandOn), "{hits:?}");
    assert!(hits.contains(&Assumption::VersionInheritsNearestMeasured), "{hits:?}");
}

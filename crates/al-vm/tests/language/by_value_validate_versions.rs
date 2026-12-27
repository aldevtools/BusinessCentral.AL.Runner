//! The statement path of the by-value Validate hand-on (assumption `by-value-validate-hand-on`) on every BC major: it has no
//! version gate.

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

report 61003 "BV Where"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "BV Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(> 1));

            trigger OnAfterGetRecord()
            begin
                Item.Validate(Code, 'X');
            end;
        }
    }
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

    [Test]
    procedure DataItemWhere()
    var
        R: Record "BV Row";
    begin
        R.Id := 2;
        R.Insert();
        Report.Run(Report::"BV Where");
    end;
}
"#;

fn run(bc: &str, method: &str) -> (Result<(), Signal>, Vec<Assumption>) {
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
        .position(|r| r.name == method)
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

/// Every major serves the copy: the cells of corpus PRs 2060 and 2268 pass on BC 27.5, 28.5 and 29.0 (corpus CI run
/// 51279066786). A later major serves it too, under the entry.
#[test]
fn every_major_serves_the_copy_under_the_entry() {
    for bc in ["27.5", "28.5", "29.0", "30"] {
        let (r, hits) = run(bc, "Filtered");
        assert!(r.is_ok(), "BC {bc}: {r:?}");
        assert!(hits.contains(&Assumption::ByValueValidateHandOn), "BC {bc}: {hits:?}");
    }
}

/// A data item's own record holds the filters of its `where()`: the copy holds none of them (corpus PR 2962,
/// ByValueValidateReportDataItems.al `BVX_DataItemTableView_Where`).
#[test]
fn a_data_item_with_a_where_hands_on_a_copy_without_it() {
    let (r, hits) = run("29.0", "DataItemWhere");
    assert!(r.is_ok(), "{r:?}");
    assert!(hits.contains(&Assumption::ByValueValidateHandOn), "{hits:?}");
}

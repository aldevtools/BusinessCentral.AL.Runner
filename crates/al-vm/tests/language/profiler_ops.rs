//! The record operations the profiler collects as structured data (al-runner issue 10781): per statement and shape.
//! Tooling output (ADR-009), not BC behavior: there is no corpus pin; these tests read the data the profiler hands back.

use al_testkit::Built;
use al_vm::{OpStat, ProfileMode};

const SRC: &str = r#"
table 50710 "Ops Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Qty; Integer) { }
        field(4; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("Ops Item".Qty); }
    }
    keys { key(PK; "No.") { } key(ByName; Name) { } }
}
codeunit 50711 OpsLib
{
    procedure Work()
    var r: Record "Ops Item"; t: Record "Ops Item" temporary;
    begin
        r."No." := '1';
        r.Insert(true);
        r."No." := '2';
        r.Insert();
        r.Get('1');
        r.Get('2');
        r.SetRange("No.", '1', '2');
        r.SetCurrentKey(Name);
        r.SetAscending(Name, false);
        r.SetLoadFields(Qty);
        r.FindSet(true);
        r.Next();
        r.Reset();
        r.SetFilter(Name, '<>%1', 'x');
        r.ModifyAll(Qty, 5, true);
        r.CalcFields(Total);
        t."No." := '9';
        t.Insert();
        r.LockTable();
    end;
}
"#;

fn ops() -> Vec<OpStat> {
    let mut b = Built::from_source(SRC);
    b.session
        .start_profiler(ProfileMode::Instrumentation { statement_times: true });
    b.run_in("OpsLib", "Work").unwrap();
    b.session.take_profile().expect("a profile").ops
}

fn of<'a>(v: &'a [OpStat], op: &str) -> Vec<&'a OpStat> {
    v.iter().filter(|o| o.op.name() == op).collect()
}

#[test]
fn each_statement_has_its_own_entry() {
    let v = ops();
    let gets = of(&v, "Get");
    assert_eq!(gets.len(), 2, "two Get statements, two entries: {gets:#?}");
    assert_ne!(gets[0].pos, gets[1].pos);
    assert_eq!((gets[0].count, gets[1].count), (1, 1));
    assert_eq!(gets[0].table, "Ops Item");
    assert!(!gets[0].temporary);
    assert_eq!(gets[0].rows, Some(1));
}

#[test]
fn the_same_statement_and_shape_counts_up() {
    let mut b = Built::from_source(
        &SRC.replace("r.Get('1');\n        r.Get('2');", "for i := 1 to 3 do r.Get('1');")
            .replace(
                "var r: Record \"Ops Item\"; t",
                "var i: Integer; r: Record \"Ops Item\"; t",
            ),
    );
    b.session
        .start_profiler(ProfileMode::Instrumentation { statement_times: false });
    b.run_in("OpsLib", "Work").unwrap();
    let v = b.session.take_profile().unwrap().ops;
    let gets = of(&v, "Get");
    assert_eq!(gets.len(), 1);
    assert_eq!(gets[0].count, 3);
    assert_eq!(gets[0].rows, Some(3));
}

#[test]
fn a_filter_key_load_fields_and_lock_are_named() {
    let v = ops();
    let fs = of(&v, "FindSet");
    assert_eq!(fs.len(), 1);
    let f = fs[0];
    assert_eq!(f.filters.len(), 1);
    assert_eq!(f.filters[0].field.name, "No.");
    assert_eq!(f.filters[0].field.id, 1);
    assert_eq!(f.filters[0].group, 0);
    assert_eq!(f.filters[0].text.as_deref(), Some("1..2"));
    assert_eq!(f.key.iter().map(|k| k.name.as_str()).collect::<Vec<_>>(), ["Name"]);
    assert!(!f.ascending);
    assert_eq!(f.load_fields.as_ref().map(|l| l[0].name.as_str()), Some("Qty"));
    assert!(f.for_update);
    assert_eq!(f.read_isolation, "Default");
}

#[test]
fn the_all_fields_marker_and_the_primary_key_are_the_defaults() {
    let v = ops();
    let g = of(&v, "Get")[0];
    assert!(g.load_fields.is_none(), "no SetLoadFields: all fields");
    assert_eq!(g.key.iter().map(|k| k.name.as_str()).collect::<Vec<_>>(), ["No."]);
    assert!(g.ascending);
    assert!(!g.for_update);
    assert!(g.filters.is_empty());
}

#[test]
fn write_arguments_calc_fields_and_temporary_are_named() {
    let v = ops();
    let ins = of(&v, "Insert");
    assert_eq!(ins.len(), 3);
    assert_eq!(ins[0].run_trigger, Some(true));
    assert_eq!(ins[1].run_trigger, Some(false));
    assert!(ins[2].temporary);
    let m = of(&v, "ModifyAll")[0];
    assert_eq!(m.modify_all_field.as_ref().map(|f| f.name.as_str()), Some("Qty"));
    assert_eq!(m.run_trigger, Some(true));
    assert_eq!(m.filters[0].field.name, "Name");
    assert_eq!(m.filters[0].text.as_deref(), Some("<>x"));
    let c = of(&v, "CalcFields")[0];
    assert_eq!(
        c.calc_fields.iter().map(|f| f.name.as_str()).collect::<Vec<_>>(),
        ["Total"]
    );
    assert_eq!(of(&v, "LockTable").len(), 1);
}

#[test]
fn off_collects_nothing() {
    let mut b = Built::from_source(SRC);
    b.run_in("OpsLib", "Work").unwrap();
    assert!(b.session.take_profile().is_none());
}

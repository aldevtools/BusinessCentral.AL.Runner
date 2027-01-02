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
        t.DeleteAll();
        t.DeleteAll(true);
        t.DeleteAll(false);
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
    b.session.profile_filter_values();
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
    assert_eq!(f.filters[0].text, Some(Some("1..2".into())));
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
    let mut all: Vec<_> = of(&v, "DeleteAll").iter().map(|d| d.run_trigger).collect();
    all.sort();
    assert_eq!(all, [Some(false), Some(false), Some(true)]);
    assert_eq!(m.filters[0].field.name, "Name");
    assert_eq!(m.filters[0].text, Some(Some("<>x".into())));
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

const MORE: &str = r#"
enum 50712 "Ops Kind"
{
    value(0; A) { CaptionML = ENU = 'Alpha', DEU = 'Anfang'; }
    value(1; B) { CaptionML = ENU = 'Beta', DEU = 'Ende'; }
}
table 50713 "Ops Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Kind; Enum "Ops Kind") { }
        field(3; State; Option) { OptionMembers = Open,Done; OptionCaption = 'First,Second'; }
    }
    keys { key(PK; "No.") { } }
    trigger OnModify()
    var r: Record "Ops Row";
    begin
        if r.IsEmpty() then;
    end;
}
codeunit 50716 "Ops Runner"
{
    procedure Captions()
    var r: Record "Ops Row";
    begin
        r.SetRange(State, r.State::Done);
        if r.FindFirst() then;
    end;

    procedure Rows()
    var r: Record "Ops Row"; i: Integer;
    begin
        for i := 1 to 5 do begin
            r."No." := Format(i);
            r.Insert();
        end;
        r.FindSet();
        repeat
        until r.Next() = 0;
        r.Next(-1);
        for i := 1 to 1000 do begin
            r.SetRange("No.", Format(i));
            if r.FindFirst() then;
        end;
    end;

    procedure AtSign()
    var r: Record "Ops Row";
    begin
        r.SetFilter("No.", '@');
        r."No." := '9';
        r.Insert();
    end;

    procedure Kinds()
    var r: Record "Ops Row"; i: Integer;
    begin
        for i := 1 to 2 do begin
            if i = 1 then GlobalLanguage(1033) else GlobalLanguage(1031);
            r.SetRange(Kind, r.Kind::A);
            if r.FindFirst() then;
        end;
        GlobalLanguage(1033);
    end;
}
"#;

fn more(procedure: &str, filter_values: bool) -> Vec<OpStat> {
    let mut b = Built::from_source(MORE);
    b.session
        .start_profiler(ProfileMode::Instrumentation { statement_times: false });
    if filter_values {
        b.session.profile_filter_values();
    }
    b.run_in("Ops Runner", procedure).unwrap();
    b.session.take_profile().expect("a profile").ops
}

#[test]
fn the_entries_of_two_tests_are_apart_and_carry_the_name_the_host_gave() {
    let mut b = Built::from_source(MORE);
    b.session
        .start_profiler(ProfileMode::Instrumentation { statement_times: false });
    for test in [Some("Rows[one]"), Some("Rows[two]"), None] {
        b.session.profile_test(test);
        b.run_in("Ops Runner", "Kinds").unwrap();
    }
    let v = b.session.take_profile().expect("a profile").ops;
    let tests: Vec<_> = of(&v, "FindFirst").iter().map(|o| o.test.as_deref()).collect();
    assert_eq!(tests, [Some("Rows[one]"), Some("Rows[two]"), None]);
}

/// The filter text is the one `GetFilter` writes: an option field by its caption.
#[test]
fn a_filter_on_an_option_field_shows_its_caption() {
    let v = more("Captions", true);
    assert_eq!(of(&v, "FindFirst")[0].filters[0].text, Some(Some("Second".into())));
}

#[test]
fn next_counts_a_row_when_it_moved() {
    let v = more("Rows", false);
    let next = of(&v, "Next");
    assert_eq!(next.len(), 2, "{next:#?}");
    assert_eq!((next[0].count, next[0].rows), (5, Some(4)));
    assert_eq!((next[1].count, next[1].rows), (1, Some(1)));
}

#[test]
fn filter_values_do_not_split_the_entries() {
    let v = more("Rows", false);
    let f = of(&v, "FindFirst");
    assert_eq!(f.len(), 1, "one entry for 1000 values: {}", f.len());
    assert_eq!((f[0].count, f[0].rows), (1000, Some(5)));
    assert_eq!(f[0].filters[0].field.name, "No.");
    assert_eq!(f[0].filters[0].text, None);
    assert_eq!(of(&more("Rows", true), "FindFirst").len(), 1000);
}

#[test]
fn a_filter_value_is_written_as_at_the_call() {
    let v = more("Kinds", true);
    let text: Vec<_> = of(&v, "FindFirst")
        .iter()
        .map(|o| o.filters[0].text.clone().flatten().expect("a text"))
        .collect();
    assert_eq!(text, ["Alpha", "Anfang"]);
}

/// Writing a filter's text can mark an assumption (`GetFilter` of `@` on a Code field does); doing it for the profile
/// must not flag the test.
#[test]
fn writing_the_filter_values_marks_no_assumption() {
    let marks = |filter_values| {
        al_builtins::assumptions::clear_hits();
        let ops = more("AtSign", filter_values);
        (ops, al_builtins::assumptions::take_hits())
    };
    let (ops, with) = marks(true);
    assert_eq!(of(&ops, "Insert")[0].filters[0].text, Some(Some("@".into())));
    assert_eq!(with, marks(false).1);
}

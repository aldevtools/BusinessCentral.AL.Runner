//! `FieldNo` reads the table's metadata, no row and no filter, so a table whose filter group 1 (the global group)
//! another record set with Integer-field filters does not change its answer: it is not refused (corpus:
//! FieldNoGlobalFilter.al, PR 1751, and FieldNoGlobalFilterForms.al). The calls that already ran before stay clean
//! passes; only the call that needs the exception carries the assumption mark.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 70970 "FN Row A" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70972 "FN Row B" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70973 "FN Row C" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70974 "FN Row D" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70975 "FN Row E" { fields { field(1; No; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; No) { } } }
codeunit 70971 T
{
    Subtype = Test;

    [Test]
    procedure Fresh_FilterInGroup1ByAnother()
    var R: Record "FN Row A"; Other: Record "FN Row A";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo %1', Other.FieldNo(Qty));
    end;

    [Test]
    procedure Setter_Group0AndGroup1()
    var R: Record "FN Row B";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
        R.FilterGroup(1);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
    end;

    [Test]
    procedure Fresh_AfterFilterTakenBack()
    var R: Record "FN Row C"; Taker: Record "FN Row C"; Fresh: Record "FN Row C";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        Taker.FilterGroup(1);
        Taker.SetRange(Qty);
        Taker.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo %1', Fresh.FieldNo(Qty));
    end;

    [Test]
    procedure Fresh_RangeAndKeyFilterInGroup1()
    var R: Record "FN Row D"; Fresh: Record "FN Row D";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3, 5);
        R.SetFilter(No, '>=3');
        R.FilterGroup(0);
        if Fresh.FieldNo(No) <> 1 then Error('FieldNo %1', Fresh.FieldNo(No));
    end;

    [Test]
    procedure Fresh_TextFilterInGroup1_StaysRefused()
    var R: Record "FN Row E"; Fresh: Record "FN Row E";
    begin
        R.FilterGroup(1);
        R.SetFilter(Name, 'A*');
        R.FilterGroup(0);
        if Fresh.FieldNo(Name) <> 2 then Error('FieldNo %1', Fresh.FieldNo(Name));
    end;
}
"#;

#[test]
fn field_no_on_a_table_with_an_integer_global_filter_runs_and_marks_only_the_exception() {
    let o = al_testkit::outcomes_and_marks_in(SRC, "T");
    assert_eq!(o.len(), 5, "{o:?}");
    let marked = vec![Assumption::FieldNoIgnoresGlobalFilterGroupOne];
    for (name, outcome, marks) in &o {
        let (want_pass, want_marks) = match name.as_str() {
            "Setter_Group0AndGroup1" | "Fresh_AfterFilterTakenBack" => (true, vec![]),
            "Fresh_TextFilterInGroup1_StaysRefused" => (false, vec![]),
            _ => (true, marked.clone()),
        };
        assert_eq!(*outcome == Outcome::Pass, want_pass, "{name}: {o:?}");
        assert_eq!(*marks, want_marks, "{name}: {o:?}");
    }
}

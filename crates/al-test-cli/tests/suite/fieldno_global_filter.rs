//! `FieldNo` reads the table's metadata, no row and no filter, so a table whose filter group 1 (the global group)
//! another record set does not change its answer: it is not refused (corpus: FieldNoGlobalFilter.al, PR 1751).

use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 70970 "FN Row A" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70972 "FN Row B" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
codeunit 70971 T
{
    Subtype = Test;

    [Test]
    procedure FieldNo_FreshVariable_FilterInGroup1ByAnother()
    var R: Record "FN Row A"; Other: Record "FN Row A";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo %1', Other.FieldNo(Qty));
    end;

    [Test]
    procedure FieldNo_Setter_Group0AndGroup1()
    var R: Record "FN Row B";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
        R.FilterGroup(1);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
    end;
}
"#;

#[test]
fn field_no_on_a_table_with_a_global_filter_from_another_record_is_not_refused() {
    let o = al_testkit::outcomes_in(SRC, "T");
    assert_eq!(o.len(), 2, "{o:?}");
    for (name, outcome) in &o {
        assert_eq!(*outcome, Outcome::Pass, "{name}: {o:?}");
    }
}

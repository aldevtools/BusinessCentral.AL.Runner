//! GetFilters of a filter on a FlowField and a filter on a FlowFilter field (al-runner issue 8296). In the one shape the
//! corpus pins (corpus:"BVV By Value View Tests"/ByValue_FlowFieldFilter_Codeunit, corpus:"BVV By Value View Tests"/ByValue_FlowFieldFilter_LocalProcedure: the FlowFilter, field 6, set first, then the
//! FlowField, field 5, both declared by the table in number order) BC lists the FlowFilter first. Every other shape
//! lists by field class too, under assumption `filter-list-class-order` (corpus PR 3085): fields declared out of number
//! order, a FlowFilter of a table extension, MarkedOnly, RecordRef.GetFilters and the filter list of a Find error.

use al_builtins::assumptions;
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50340 Line
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Day; Integer) { }
        field(4; Amt; Decimal) { }
    }
    keys { key(PK; Id) { } }
}

table 50341 Row
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
        field(6; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(7; Later; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id)));
        }
    }
    keys { key(PK; Id) { } }
}

table 50343 Swapped2
{
    fields
    {
        field(1; Id; Integer) { }
        field(6; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
        field(5; "Day Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys { key(PK; Id) { } }
}

table 50344 Swapped
{
    fields
    {
        field(1; Id; Integer) { }
        field(6; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id), Day = field("Day Filter")));
        }
    }
    keys { key(PK; Id) { } }
}

table 50345 Base
{
    fields
    {
        field(1; Id; Integer) { }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum(Line.Amt where(RowId = field(Id)));
        }
    }
    keys { key(PK; Id) { } }
}

tableextension 50346 BaseX extends Base
{
    fields { field(50000; "Day Filter"; Integer) { FieldClass = FlowFilter; } }
}

codeunit 50342 C
{
    procedure Measured(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldSetFirst(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure WithANormalField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Name, 'a');
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure InGroup2(): Text
    var
        Row: Record Row;
    begin
        Row.FilterGroup(2);
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure ThroughRecordRef(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        R.GetTable(Row);
        exit(R.GetFilters());
    end;

    procedure FlowFilterBeforeFlowField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Later, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure OutOfNumberOrderFlowFilterSetFirst(): Text
    var
        Row: Record Swapped2;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterSetFirst(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange("Day Filter", 1);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterFlowFilterSetFirst(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterThroughRecordRef(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        R.GetTable(Row);
        exit(R.GetFilters());
    end;

    procedure FlowFieldDeclaredLaterInAFindError(): Text
    var
        Row: Record Swapped;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.FindFirst();
    end;

    procedure FlowFilterOfATableExtension(): Text
    var
        Row: Record Base;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        exit(Row.GetFilters());
    end;

    procedure MeasuredOnMarkedOnly(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.MarkedOnly(true);
        exit(Row.GetFilters());
    end;

    procedure MeasuredInAFindError(): Text
    var
        Row: Record Row;
        R: RecordRef;
    begin
        Row.SetRange("Day Filter", 1);
        Row.SetRange(Total, 0);
        Row.FindFirst();
    end;

    procedure NormalAndFlowField(): Text
    var
        Row: Record Row;
    begin
        Row.SetRange(Total, 0);
        Row.SetRange(Name, 'a');
        exit(Row.GetFilters());
    end;
}
"#;

fn run(routine: &str) -> (String, bool) {
    assumptions::clear_hits();
    let out = text(run_in(SRC, "C", routine));
    let flagged = !assumptions::take_hits().is_empty();
    (out, flagged)
}

#[test]
fn the_pinned_shape_lists_the_flowfilter_first() {
    assert_eq!(run("Measured"), ("Day Filter: 1, Total: 0".to_string(), false));
}

/// The values are those of corpus PR 3085, "GFO Filter Order Tests" (assumption `filter-list-class-order`).
#[test]
fn other_shapes_with_a_flowfield_filter_and_a_flowfilter_filter_list_by_class() {
    for routine in [
        "FlowFieldSetFirst",
        "InGroup2",
        "ThroughRecordRef",
        "OutOfNumberOrderFlowFilterSetFirst",
        "FlowFieldDeclaredLaterSetFirst",
        "FlowFieldDeclaredLaterFlowFilterSetFirst",
        "FlowFieldDeclaredLaterThroughRecordRef",
        "FlowFilterOfATableExtension",
    ] {
        assert_eq!(run(routine), ("Day Filter: 1, Total: 0".to_string(), true), "{routine}");
    }
    assert_eq!(
        run("WithANormalField"),
        ("Name: a, Day Filter: 1, Total: 0".to_string(), true)
    );
    assert_eq!(
        run("MeasuredOnMarkedOnly"),
        ("Marked: Yes, Day Filter: 1, Total: 0".to_string(), true)
    );
    for routine in ["FlowFieldDeclaredLaterInAFindError", "MeasuredInAFindError"] {
        match run_in(SRC, "C", routine) {
            Err(Signal::Error(e)) => assert!(
                e.message.ends_with("Filters: Day Filter: 1, Total: 0"),
                "{routine}: {}",
                e.message
            ),
            other => panic!("{routine}: {other:?}"),
        }
    }
}

#[test]
fn without_the_pair_getfilters_keeps_field_order() {
    assert_eq!(
        run("FlowFilterBeforeFlowField"),
        ("Day Filter: 1, Later: 0".to_string(), false)
    );
    assert_eq!(run("NormalAndFlowField"), ("Name: a, Total: 0".to_string(), false));
}

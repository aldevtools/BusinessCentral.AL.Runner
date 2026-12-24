//! A static ColumnFilter on a plain (not aggregated) column (al-runner issues 5199, 11363): the shapes that
//! corpus:"LT QCF ColumnFilter GetFilter" and corpus PR 2645 do not measure. There `GetFilter` and `GetFilters` refuse. Runtime filters alone stay pinned
//! (corpus:"Probe Query Contracts"/Query_GetFilters_TextForSingleAndCombinedFilters, corpus:"Probe Query Contracts"/Query_GetFilters_ThreeFilters_OrderIsNotColumnOrder).

use al_builtins::native::Signal;
use al_builtins::value::Value;

fn out(r: Result<Value, Signal>) -> String {
    match r {
        Ok(Value::Text(t)) => format!("[{t}]"),
        Err(Signal::Error(e)) => format!("error:{}|{}", e.message, e.code),
        Err(Signal::Unsupported(why)) => format!("refused:{why}"),
        other => format!("{other:?}"),
    }
}

const SRC: &str = r#"
table 50100 "QF Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Code; Code[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

query 50100 "QF Static"
{
    elements
    {
        dataitem(Row; "QF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { ColumnFilter = Kind = const(2); }
        }
    }
}

query 50102 "QF Element"
{
    elements
    {
        dataitem(Row; "QF Row")
        {
            column(Id; Id) { }
            filter(KindFilter; Kind) { ColumnFilter = KindFilter = const(2); }
        }
    }
}

query 50103 "QF Code"
{
    elements
    {
        dataitem(Row; "QF Row")
        {
            column(Id; Id) { }
            column(Code; Code) { ColumnFilter = Code = const('A'); }
            column(Kind; Kind) { }
        }
    }
}

query 50101 "QF Plain"
{
    elements
    {
        dataitem(Row; "QF Row")
        {
            column(Id; Id) { }
            column(Kind; Kind) { }
        }
    }
}

codeunit 50100 C
{
    procedure StaticOnly(): Text
    var
        Q: Query "QF Static";
    begin
        exit(Q.GetFilters());
    end;

    procedure StaticAndRuntimeOnAnotherColumn(): Text
    var
        Q: Query "QF Static";
    begin
        Q.SetRange(Id, 1, 5);
        exit(Q.GetFilters());
    end;

    procedure GetFilterOfTheColumn(): Text
    var
        Q: Query "QF Static";
    begin
        exit(Q.GetFilter(Kind));
    end;

    procedure RuntimeOnTheSameColumn(): Text
    var
        Q: Query "QF Static";
    begin
        Q.SetRange(Kind, 3);
        exit(Q.GetFilters());
    end;

    procedure GetFilterAfterRuntimeOnTheSameColumn(): Text
    var
        Q: Query "QF Static";
    begin
        Q.SetRange(Kind, 3);
        exit(Q.GetFilter(Kind));
    end;

    procedure GetFilterAfterRemovalOnTheSameColumn(): Text
    var
        Q: Query "QF Static";
    begin
        Q.SetRange(Kind, 3);
        Q.SetRange(Kind);
        exit(Q.GetFilter(Kind));
    end;

    procedure GetFilterOfAnotherColumn(): Text
    var
        Q: Query "QF Static";
    begin
        Q.SetRange(Id, 1, 5);
        exit(Q.GetFilter(Id));
    end;

    procedure FilterElement(): Text
    var
        Q: Query "QF Element";
    begin
        exit(Q.GetFilters());
    end;

    procedure RuntimeOnly(): Text
    var
        Q: Query "QF Plain";
    begin
        Q.SetRange(Id, 1, 5);
        exit(Q.GetFilters());
    end;

    procedure CodeGetter(Steps: Text): Text
    var
        Q: Query "QF Code";
    begin
        Apply(Q, Steps);
        exit(Q.GetFilter(Code));
    end;

    procedure CodeGetters(Steps: Text): Text
    var
        Q: Query "QF Code";
    begin
        Apply(Q, Steps);
        exit(Q.GetFilters());
    end;

    procedure CodeRows(Steps: Text) Result: Text
    var
        Row: Record "QF Row";
        Q: Query "QF Code";
    begin
        Row.Id := 1;
        Row.Code := 'A';
        Row.Insert();
        Row.Id := 2;
        Row.Code := 'B';
        Row.Insert();
        Apply(Q, Steps);
        Q.Open();
        while Q.Read() do
            Result += Q.Code;
    end;

    // S: a runtime filter, R: SetRange(Code), B: a blank SetFilter, K: a runtime filter on the column after it.
    local procedure Apply(var Q: Query "QF Code"; Steps: Text)
    var
        I: Integer;
    begin
        for I := 1 to StrLen(Steps) do
            case CopyStr(Steps, I, 1) of
                'S':
                    Q.SetFilter(Code, 'A|B');
                'R':
                    Q.SetRange(Code);
                'B':
                    Q.SetFilter(Code, '');
                'K':
                    Q.SetRange(Kind, 0);
            end;
    end;

    procedure NoFilter(): Text
    var
        Q: Query "QF Plain";
    begin
        exit(Q.GetFilters());
    end;
}
"#;

fn run(routine: &str) -> String {
    out(al_testkit::run_in(SRC, "C", routine))
}

const GET_FILTERS: &str = "refused:GetFilters on a query column or filter element that is not aggregated and has a static ColumnFilter (not pinned)";
const GET_FILTER: &str = "refused:GetFilter on a query column or filter element that is not aggregated and has a static ColumnFilter (not pinned)";

#[test]
fn both_getters_refuse_a_static_filter_that_is_not_aggregated() {
    assert_eq!(run("GetFilterOfTheColumn"), GET_FILTER);
    assert_eq!(run("StaticOnly"), GET_FILTERS);
    assert_eq!(run("StaticAndRuntimeOnAnotherColumn"), GET_FILTERS);
    assert_eq!(run("FilterElement"), GET_FILTERS);
}

#[test]
fn a_runtime_filter_on_that_column_does_not_lift_the_refusal() {
    assert_eq!(run("RuntimeOnTheSameColumn"), GET_FILTERS);
    assert_eq!(run("GetFilterAfterRuntimeOnTheSameColumn"), GET_FILTER);
}

#[test]
fn getfilters_without_a_static_filter_answers_as_before() {
    assert_eq!(run("RuntimeOnly"), "[Id: 1..5]");
    assert_eq!(run("NoFilter"), "[]");
    // GetFilter of another column of the query with the static filter: a runtime filter reads back as on any query.
    assert_eq!(run("GetFilterOfAnotherColumn"), "[1..5]");
}

fn code(routine: &str, steps: &str) -> String {
    out(al_testkit::run_with(SRC, "C", routine, vec![Value::Text(steps.into())]).map(|r| r.0))
}

// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_SetRangeOrBlankSetFilter_CodeColumn_RemovesColumnFilter and
// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_RepeatedSetRangeOrBlankSetFilter_CodeColumn_KeepsColumnFilterRemoved.
#[test]
fn every_call_without_a_filter_removes_the_static_filter() {
    for steps in ["R", "B", "SR", "SB", "RR", "BB", "RB", "BR", "SRR", "SBR"] {
        assert_eq!(code("CodeRows", steps), "[AB]", "{steps}");
        assert_eq!(code("CodeGetter", steps), "[]", "{steps}");
        assert_eq!(code("CodeGetters", steps), "[]", "{steps}");
    }
}

#[test]
fn the_static_filter_of_a_query_no_corpus_test_measures_stays() {
    assert_eq!(run("GetFilterAfterRemovalOnTheSameColumn"), GET_FILTER);
}

// corpus-pr2645:"LT QCF ColumnFilter GetFilter"/Query_GetFilters_InnerJoin_ListsParentColumnsThenChildColumns prints declaration order.
#[test]
fn the_filters_print_in_declaration_order() {
    assert_eq!(code("CodeGetters", "K"), "[Code: A, Kind: 0]");
    assert_eq!(code("CodeGetters", "SRK"), "[Kind: 0]");
    assert_eq!(code("CodeGetters", "KS"), "[Code: A|B, Kind: 0]");
}

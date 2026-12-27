//! A `DataItemTableView` filter in filter group 2 on a field on which a SetTableView filters in group 2 too (al-runner issue
//! 9960): the item starts with the view's filter alone (corpus PR 2708,
//! Report_ItemView_SetTableViewGroup2SameField_ViewReplacesFilter, assumption `report-item-view-filters`). A Rust test until
//! that corpus test is pinned.

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::text;

const SRC: &str = r#"
table 69980 "RIG Row" { fields { field(1; Id; Integer) { } field(2; G; Integer) { } } keys { key(PK; Id) { } } }
codeunit 69981 "RIG Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take(): Text var R: Text; begin R := T; T := ''; exit(R); end;
}
report 69982 "RIG Rpt"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset
    {
        dataitem(Row; "RIG Row")
        {
            DataItemTableView = sorting(Id) where(G = filter(1 | 2));
            trigger OnPreDataItem() begin Row.FilterGroup(2); L.Add(Row.GetFilters()); Row.FilterGroup(0); end;
            trigger OnAfterGetRecord() begin L.Add(Format(Id)); end;
        }
    }
    var L: Codeunit "RIG Log";
}
report 69984 "RIG Temporary"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset
    {
        dataitem(Row; "RIG Row")
        {
            DataItemTableView = sorting(Id) where(G = filter(1 | 2));
            UseTemporary = true;
            trigger OnPreDataItem()
            var I: Integer; Copied: Record "RIG Row" temporary;
            begin
                for I := 1 to 3 do begin Row.Id := I; Row.G := I; Row.Insert(); end;
                L.Add(Row.GetFilters());
                if Reads = 0 then exit;
                Copied.Copy(Row);
                Copied.FilterGroup(Reads); L.Add(Copied.GetFilters());
            end;
            trigger OnAfterGetRecord() begin L.Add(Format(Id)); end;
        }
    }
    procedure ReadGroup(G: Integer) begin Reads := G; end;
    var L: Codeunit "RIG Log"; Reads: Integer;
}
codeunit 69985 T
{
    procedure F(G: Integer): Text
    var L: Codeunit "RIG Log"; Rep: Report "RIG Temporary";
    begin
        Rep.ReadGroup(G);
        Rep.Run();
        exit(L.Take());
    end;
    procedure NoRead(): Text begin exit(F(0)); end;
    procedure Read3(): Text begin exit(F(3)); end;
    procedure Read2(): Text begin exit(F(2)); end;
}
codeunit 69983 C
{
    procedure F(Filter: Text): Text
    var R: Record "RIG Row"; L: Codeunit "RIG Log"; Rep: Report "RIG Rpt"; I: Integer;
    begin
        for I := 1 to 3 do begin R.Id := I; R.G := I; R.Insert(); end;
        R.Reset();
        R.FilterGroup(2); R.SetFilter(G, Filter); R.FilterGroup(0);
        Rep.SetTableView(R);
        Rep.Run();
        exit(L.Take());
    end;
    procedure Same(): Text begin exit(F('2|3')); end;
    procedure None(): Text begin exit(F('')); end;
}
"#;

#[test]
fn a_view_on_a_field_the_item_filters_in_group_2_replaces_that_filter() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Same")), "G: 1|2;1;2;");
}

/// The rows of a temporary item do not depend on the filter group of its view, so only a method that works in that group marks the
/// assumption, on a copy of the item's record too.
#[test]
fn a_temporary_item_marks_the_assumption_where_its_group_is_read() {
    let marks = |procedure: &str, want: &str| {
        take_hits();
        assert_eq!(text(al_testkit::run_in(SRC, "T", procedure)), want);
        take_hits().contains(&Assumption::ReportItemViewFilters)
    };
    assert!(!marks("NoRead", ";1;2;"));
    assert!(!marks("Read3", ";;1;2;"));
    assert!(marks("Read2", ";G: 1|2;1;2;"));
}

#[test]
fn a_view_alone_is_in_group_2() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "None")), "G: 1|2;1;2;");
}

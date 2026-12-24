//! What no corpus test measures of a `DataItemTableView` filter in filter group 2 (al-runner issue 9960) and keeps its earlier
//! result: the view filters a field on which the item already holds a filter in group 2. Both filters count, and group 2 shows
//! the item's own. The measured facts are corpus
//! cells: corpus:"BTS Scope Page Tests"/Report_Run_Plain, corpus:"BVH Hand On Tests"/B_ReportSender_HandOn_Group2AndKey.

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
fn a_view_on_a_field_the_item_filters_in_group_2_applies_beside_that_filter() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "Same")), "G: 2|3;2;");
}

#[test]
fn a_view_alone_is_in_group_2() {
    assert_eq!(text(al_testkit::run_in(SRC, "C", "None")), "G: 1|2;1;2;");
}

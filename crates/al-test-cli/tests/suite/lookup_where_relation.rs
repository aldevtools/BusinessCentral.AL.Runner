//! TestField.Lookup over a TableRelation with a where() clause: the refusals next to the served shapes
//! (pages/lookups/LookupRelationWhere.al is the pin; assumption `lookup-list-where-relation`).

use al_testkit::outcomes_in;

const SRC: &str = r#"
table 50100 "LW Child"
{
    LookupPageId = "LW Child List";
    fields { field(1; "Parent Code"; Code[10]) { } field(2; "Code"; Code[10]) { } }
    keys { key(PK; "Parent Code", "Code") { Clustered = true; } }
}
table 50101 "LW Own Filter Child"
{
    LookupPageId = "LW Own Filter List";
    fields { field(1; "Parent Code"; Code[10]) { } field(2; "Code"; Code[10]) { } }
    keys { key(PK; "Parent Code", "Code") { Clustered = true; } }
}
page 50102 "LW Child List"
{
    PageType = List; SourceTable = "LW Child"; Editable = false;
    layout { area(Content) { repeater(Rows) { field(CodeCtl; Rec."Code") { } } } }
}
page 50103 "LW Own Filter List"
{
    PageType = List; SourceTable = "LW Own Filter Child"; Editable = false;
    layout { area(Content) { repeater(Rows) { field(CodeCtl; Rec."Code") { } } } }
    trigger OnOpenPage() begin Rec.SetRange("Code", 'B'); end;
}
table 50104 "LW Host"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Served; Code[10]) { TableRelation = "LW Child".Code where("Parent Code" = const('P')); }
        field(3; OwnFilter; Code[10]) { TableRelation = "LW Own Filter Child".Code where("Parent Code" = const('P')); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 50105 "LW Card"
{
    PageType = Card; SourceTable = "LW Host";
    layout { area(Content) { field(NoCtl; Rec."No.") { } field(ServedCtl; Rec.Served) { } field(OwnCtl; Rec.OwnFilter) { } } }
}
codeunit 50106 T
{
    Subtype = Test;

    [ModalPageHandler]
    procedure Pick(var P: TestPage "LW Child List") begin P.First(); P.OK().Invoke(); end;

    [Test] [HandlerFunctions('Pick')] procedure PicksTheFilteredRow()
    var C: Record "LW Child"; P: TestPage "LW Card";
    begin
        C."Parent Code" := 'O'; C."Code" := 'A'; C.Insert();
        C."Parent Code" := 'P'; C."Code" := 'B'; C.Insert();
        P.OpenNew();
        P.ServedCtl.Lookup();
        if P.ServedCtl.Value() <> 'B' then Error('picked %1', P.ServedCtl.Value());
    end;

    [Test] procedure OnOpenPageSetsAFilter()
    var P: TestPage "LW Card";
    begin
        P.OpenNew();
        P.OwnCtl.Lookup();
    end;
}
"#;

#[test]
fn a_where_relation_lookup_is_filtered_and_refuses_a_page_that_filters_itself() {
    let o = outcomes_in(SRC, "T");
    let get = |n: &str| format!("{:?}", o.iter().find(|(name, _)| name == n).map(|(_, x)| x));
    assert_eq!(get("PicksTheFilteredRow"), "Some(Pass)");
    let refused = get("OnOpenPageSetsAFilter");
    assert!(
        refused.contains("NotRun") && refused.contains("OnOpenPage changes the filters"),
        "{refused}"
    );
}

/// A lookup list with `ShowCaption = false` on its repeater and `Image` on its action group and action is served; a
/// `ShowCaption` anywhere else is not (assumption `lookup-list-where-relation`, corpus PR 2760).
#[test]
fn a_where_relation_lookup_list_may_hide_the_repeater_caption_and_give_actions_images() {
    let list = |repeater: &str, field: &str| {
        SRC.replace(
            "layout { area(Content) { repeater(Rows) { field(CodeCtl; Rec.\"Code\") { } } } }\n}\npage 50103",
            &format!(
                "layout {{ area(Content) {{ repeater(Rows) {{ {repeater} field(CodeCtl; Rec.\"Code\") {{ {field} }} }} }} }}
    actions {{ area(navigation) {{ group(G) {{ Image = Bins; action(A) {{ Image = BinContent; }} }} }} }}
}}
page 50103"
            ),
        )
    };
    let pick = |src: &str| {
        let o = outcomes_in(src, "T");
        format!(
            "{:?}",
            o.iter().find(|(n, _)| n == "PicksTheFilteredRow").map(|(_, x)| x)
        )
    };
    assert_eq!(pick(&list("ShowCaption = false;", "")), "Some(Pass)");
    for (repeater, field) in [("ShowCaption = true;", ""), ("", "ShowCaption = false;")] {
        let refused = pick(&list(repeater, field));
        assert!(refused.contains("NotRun"), "{repeater}{field}: {refused}");
    }
}

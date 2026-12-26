//! The view each pass of a linked nested table element of an export starts from, and where a pass counts as assumed
//! (`xmlport-linked-pass-view`; values: the BC 28.5 cells of corpus-pr2678:"LT XTN View Tests").

use al_builtins::assumptions::Assumption;

/// The outcome of one export (or two of one instance) whose code does `at` in the line element's OnPreXmlItem, `given` to the
/// record SetTableView takes, and the assumptions the test passed.
fn export(at: &str, given: &str, twice: bool, expected: &str) -> (String, Vec<Assumption>) {
    export_viewed("", at, given, twice, expected)
}

/// [`export`] with `view` among the properties of the line element.
fn export_viewed(view: &str, at: &str, given: &str, twice: bool, expected: &str) -> (String, Vec<Assumption>) {
    let again = if twice {
        "Port.SetDestination(OutS); Port.Export();"
    } else {
        ""
    };
    let src = format!(
        r#"
table 69980 "LPV Head" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
table 69981 "LPV Line" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Parent; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
xmlport 69982 "LPV Port"
{{
    Direction = Export; Format = Xml; Encoding = UTF8; UseRequestPage = false;
    schema
    {{
        textelement(Root)
        {{
            tableelement(H; "LPV Head")
            {{
                fieldattribute(H0; H.Id) {{ }}
                tableelement(L; "LPV Line")
                {{
                    LinkTable = H; LinkFields = Parent = field(Id); MinOccurs = Zero;
                    {view}
                    fieldattribute(L0; L.Id) {{ }}
                    trigger OnPreXmlItem()
                    begin
                        Pass += 1;
                        {at}
                    end;
                    trigger OnAfterGetRecord()
                    begin
                        Log += Format(L.Id) + ' ';
                    end;
                }}
            }}
        }}
    }}
    trigger OnPreXmlPort()
    begin
        Log += '| ';
    end;
    var
        Pass: Integer; Log: Text; Callee: Codeunit "LPV Out";
    procedure Got(): Text
    begin
        exit(Log);
    end;
}}
codeunit 69983 "LPV Tests"
{{
    Subtype = Test;
    [Test]
    procedure Cell()
    var H: Record "LPV Head"; L: Record "LPV Line"; B: Codeunit "LPV Out"; Port: XmlPort "LPV Port"; OutS: OutStream;
    begin
        H.Id := 10; H.Insert(); H.Id := 20; H.Insert();
        Add(110, 10); Add(120, 10); Add(210, 20); Add(220, 20);
        L.Reset();
        {given}
        Port.SetTableView(L);
        B.Out(OutS);
        Port.SetDestination(OutS); Port.Export(); {again}
        if Port.Got() <> '{expected}' then
            Error(Port.Got());
    end;
    local procedure Add(Id: Integer; Parent: Integer)
    var L: Record "LPV Line";
    begin
        L.Id := Id; L.Parent := Parent; L.Insert();
    end;
}}
table 69985 "LPV Blob" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 69984 "LPV Out"
{{
    var B: Record "LPV Blob" temporary;
    procedure ByValue(L: Record "LPV Line"): Text
    begin
        exit(L.GetFilters());
    end;
    procedure Out(var OutS: OutStream)
    begin
        B.Data.CreateOutStream(OutS);
    end;
}}
"#
    );
    let mut r = al_testkit::outcomes_and_marks_in(&src, "LPV Tests");
    let (_, outcome, marks) = r.remove(0);
    (format!("{outcome:?}"), marks)
}

const SET_ID: &str = "L.SetFilter(Id, '<>220');";

#[track_caller]
fn check(at: &str, given: &str, twice: bool, expected: &str, marked: bool) {
    let (outcome, marks) = export(at, given, twice, expected);
    assert_eq!(outcome, "Pass", "{at} {given}");
    let expected_marks: &[Assumption] = if marked {
        &[Assumption::XmlportLinkedPassView]
    } else {
        &[]
    };
    assert_eq!(marks, expected_marks, "{at} {given}");
}

#[test]
fn a_pass_starts_without_the_filter_an_earlier_pass_set() {
    check(
        &format!("if Pass = 1 then {SET_ID}"),
        "",
        false,
        "| 110 120 210 220 ",
        true,
    );
}

#[test]
fn a_filter_set_at_every_pass_is_no_assumption() {
    check(SET_ID, "", false, "| 110 120 210 ", false);
}

#[test]
fn a_pass_whose_code_does_not_touch_the_view_is_no_assumption() {
    check("", "", false, "| 110 120 210 220 ", false);
    check("", SET_ID, false, "| 110 120 210 ", false);
}

#[test]
fn the_link_is_not_among_the_filters_a_trigger_reads() {
    check("Log += L.GetFilters();", "", false, "| 110 120 210 220 ", true);
}

/// A second export keeps what the first left when GetFilters lists other filters than at its start; else only the key and the
/// direction, and a filter in another group is gone.
#[test]
fn a_second_export_starts_from_what_the_first_left_or_goes_back() {
    let last = |code: &str| format!("if Pass = 2 then begin {code} end;");
    let group_2 = format!("L.FilterGroup(2); {SET_ID} L.FilterGroup(0);");
    check(&last(SET_ID), "", true, "| 110 120 210 | 110 120 210 ", false);
    check(&last(&group_2), "", true, "| 110 120 210 | 110 120 210 220 ", true);
    check("", &group_2, true, "| 110 120 210 | 110 120 210 ", false);
    // A filter on the link field of the code's own stands beside the link: no assumption while it lets the same rows through.
    let and_parent = |id: i32| format!("{group_2} L.SetFilter(Parent, '<>{id}');");
    check(&last(&and_parent(30)), "", true, "| 110 120 210 | 110 120 210 ", false);
    check(&last(&and_parent(20)), "", true, "| 110 120 | 110 120 ", true);
}

/// The group a trigger left current stays when it has other filters than GetFilters listed before.
#[test]
fn a_second_export_keeps_the_group_left_current_with_filters() {
    let left = format!("if Pass = 2 then begin L.FilterGroup(2); {SET_ID} end;");
    check(&left, "", true, "| 110 120 210 | 110 120 210 ", true);
}

/// A SetTableView between two exports gives a new view.
#[test]
fn a_view_given_between_two_exports_replaces_the_first() {
    let (at, given) = (
        "",
        "L.FilterGroup(2); L.SetFilter(Id, '<>220'); L.FilterGroup(0); Port.SetTableView(L); B.Out(OutS); Port.SetDestination(OutS); Port.Export(); L.Reset();",
    );
    check(at, given, false, "| 110 120 210 | 110 120 210 220 ", false);
}

/// The link is the filter on the link field in group 4, set before OnPreXmlItem: another filter there replaces it, and one there
/// before is replaced.
#[test]
fn a_filter_in_the_group_of_the_link_replaces_it() {
    let group_4 = "L.FilterGroup(4); L.SetRange(Parent, 10); L.FilterGroup(0);";
    let second = format!("if Pass = 2 then begin {group_4} end;");
    check(&second, "", false, "| 110 120 110 120 ", true);
    check("", group_4, false, "| 110 120 210 220 ", true);
}

/// The first pass has the link of row 10, so the filter of the code's own changes nothing there. It does not reach the second pass.
#[test]
fn a_filter_equal_to_the_link_does_not_reach_the_next_pass() {
    let group_4 = "if Pass = 1 then begin L.FilterGroup(4); L.SetRange(Parent, 10); L.FilterGroup(0); end;";
    check(group_4, "", false, "| 110 120 210 220 ", true);
}

#[test]
fn rows_that_the_link_counts_alone_are_no_assumption() {
    check(
        "Log += Format(L.Count()) + ':';",
        "",
        false,
        "| 2:110 120 2:210 220 ",
        false,
    );
}

/// Main answers a by-value read of the pass after a Reset; the SourceTableView the pass gets back does not turn it into a
/// refusal (the copy is of the record as the Reset left it).
#[test]
fn a_by_value_read_after_the_view_came_back_still_answers() {
    let (outcome, marks) = export_viewed(
        "SourceTableView = where(Id = filter(<> 220));",
        "if Pass = 1 then L.Reset() else Log += 'v=' + Callee.ByValue(L) + ' ';",
        "",
        false,
        "| 110 120 210 220 v= 210 ",
    );
    assert_eq!(outcome, "Pass");
    assert_eq!(marks, &[Assumption::XmlportLinkedPassView]);
}

//! The blank record a FactBox of a temporary Worksheet reads where it has no row (`pages/temp_sheet_parts.rs`, assumption
//! `filter-stay-parts`). Each expected text is a cell measured on a BC of the 28 series, minor 5; the name in each row is the cell.

const SRC: &str = r#"
table 51530 "BS Host" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 51531 "BS Line"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Grp; Integer) { } field(3; V; Integer) { } field(4; Other; Text[10]) { InitValue = 'init'; } }
    keys { key(PK; "Entry No.", V) { } }
}
codeunit 51532 "BS Log"
{
    SingleInstance = true;
    var Buf: Text;
    procedure Add(T: Text) begin Buf += T; end;
    procedure Take(): Text var R: Text; begin R := Buf; Buf := ''; exit(R); end;
}
page 51533 "BS Info"
{
    PageType = CardPart;
    SourceTable = "BS Line";
    // VIEW
    layout { area(Content) { field(VF; Rec.V) { } } }
    var L: Codeunit "BS Log";
    trigger OnOpenPage() begin /* CODE */ end;
    trigger OnAfterGetCurrRecord() begin L.Add(StrSubstNo('%1,%2,%3;', Rec."Entry No.", Rec.V, CopyStr(Rec.Other, 1, 1))); end;
}
page 51534 "BS Prov" { PageType = CardPart; SourceTable = "BS Host"; layout { area(Content) { field(IdF; Rec.Id) { } } } }
page 51535 "BS Sheet"
{
    PageType = Worksheet;
    SourceTable = "BS Host";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout
    {
        area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }
        area(FactBoxes) { /* PROV */ part(Info; "BS Info") { SubPageLink = Grp = field(Id)/* LINK */; } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                var I: Integer;
                begin
                    for I := 1 to 3 do begin Rec.Id := I; Rec.Insert(); end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
codeunit 51536 "BS Test"
{
    procedure Steps(): Text
    var
        H: Record "BS Host";
        Line: Record "BS Line";
        P: TestPage "BS Sheet";
        L: Codeunit "BS Log";
        I: Integer;
        T: Text;
    begin
        for I := 1 to 3 do begin H.Id := I; H.Insert(); end;
        for I := 1 to 3 do
            if I <> 2 then begin Line."Entry No." := I; Line.Grp := I; Line.V := 7; Line.Other := 'row'; Line.Insert(); end;
        L.Take();
        P.OpenEdit();
        T := L.Take();
        P.Fill.Invoke();
        L.Take();
        P.GoToKey(2);
        T += '/' + L.Take();
        P.First();
        T += '/' + L.Take();
        P.Next();
        T += '/' + L.Take();
        Line.DeleteAll();
        P.GoToKey(3);
        T += '/' + L.Take();
        P.First();
        exit(T + '/' + L.Take());
    end;
}
"#;

/// `Steps` with each `(marker, text)` put into the source: what the part ran at the open, GoToKey(2), First and Next, and after
/// its rows were deleted at GoToKey(3) and First.
fn steps(changes: &[(&str, &str)]) -> String {
    let source = changes.iter().fold(SRC.to_string(), |s, (from, to)| {
        assert!(s.contains(from), "{from}");
        s.replace(from, to)
    });
    al_testkit::text(al_testkit::run_in(&source, "BS Test", "Steps"))
}

/// The text of `steps` for a blank record with `open` in V at the open and `later` in V after the page has a row.
fn blank(open: i32, later: i32) -> String {
    let b = format!("0,{later},i;");
    format!("0,{open},i;/{b}/1,7,r;/{b}/{b}{b}{b}/{b}")
}

const COMPANY: &str = "table 2000000006 Company { DataPerCompany = false; fields { field(1; Name; Text[30]) { } } keys { key(PK; Name) { } } }
codeunit 51532";

const VIEW: &str = "// VIEW";
const LINK: &str = "/* LINK */";
const CODE: &str = "/* CODE */";
const VIEW_7: &str = "SourceTableView = where(V = const(7));";

fn code(group: i32, value: i32) -> String {
    format!("Rec.FilterGroup({group}); Rec.SetRange(V, {value}); Rec.FilterGroup(0);")
}

#[test]
fn a_factbox_without_a_row_reads_a_blank_record_at_the_open_a_gotokey_first_and_next() {
    assert_eq!(steps(&[]), blank(0, 0), "FB_K_S00");
}

#[test]
fn the_blank_record_takes_the_one_value_of_the_view_and_the_link() {
    assert_eq!(steps(&[(VIEW, VIEW_7)]), blank(7, 7), "FB_K_VC");
    assert_eq!(steps(&[(LINK, ", V = const(7)")]), blank(0, 7), "FB_K_LC");
    assert_eq!(steps(&[(LINK, ", V = filter(1 .. 9)")]), blank(0, 0), "FB_K_LR");
    let view = "; SubPageView = where(V = const(7))";
    assert_eq!(steps(&[(LINK, view)]), blank(7, 7), "FB_K_PC");
    let both = ", V = const(7); SubPageView = where(V = const(5))";
    assert_eq!(steps(&[(LINK, both)]), blank(0, 7), "FB_K_CPO");
}

#[test]
fn the_blank_record_takes_the_one_value_of_a_filter_the_code_set_in_any_group_but_0() {
    for group in [2, 3, 4, 10] {
        assert_eq!(steps(&[(CODE, &code(group, 7))]), blank(7, 7), "FB_K_S00_SR_{group}");
    }
    // The cell of group 1 deletes nothing: another record may not write through a filter of the global group.
    let global = [(CODE, code(1, 7)), ("Line.DeleteAll();", String::new())];
    assert_eq!(
        steps(&global.each_ref().map(|(from, to)| (*from, to.as_str()))),
        "0,7,i;/0,7,i;/1,7,r;/0,7,i;/1,7,r;0,7,i;3,7,r;/1,7,r;",
        "FB_K_S00_SR_1"
    );
    assert_eq!(steps(&[(CODE, &code(0, 7))]), blank(0, 0), "FB_K_S00_SR_0");
    let same_field = [(LINK, ", V = const(7)"), (CODE, &code(4, 5))];
    assert_eq!(steps(&same_field), blank(0, 7), "FB_K_LC_OTHER_4");
}

/// The filters of two groups name two values: the part has no row, and the blank record takes neither.
#[test]
fn two_values_in_two_groups_leave_the_field_blank() {
    let ran = steps(&[(VIEW, VIEW_7), (CODE, &code(4, 5))]);
    assert_eq!(
        ran, "0,0,i;/0,0,i;/0,0,i;/0,0,i;/0,0,i;0,0,i;0,0,i;/0,0,i;",
        "FB_K_VC_OTHER_4"
    );
}

#[test]
fn a_factbox_with_a_provider_reads_the_same_blank_record() {
    let part = "part(Prov; \"BS Prov\") { SubPageLink = Id = field(Id); }";
    let own = "part(Info; \"BS Info\") {";
    let changes = [
        ("/* PROV */", part),
        (own, "part(Info; \"BS Info\") { Provider = Prov;"),
        (VIEW, VIEW_7),
    ];
    assert_eq!(steps(&changes), blank(7, 7), "PROV_K_VC");
}

/// BC runs a part of the content area twice there (`CONT_K_S00`): not served, it runs nothing, as on every page.
#[test]
fn a_part_of_the_content_area_without_a_row_runs_nothing() {
    let content = [
        ("area(FactBoxes)", "area(Content)"),
        ("area(Content) { repeater(R) { field(IdF; Rec.Id) { } } }", ""),
    ];
    let ran = steps(&content);
    assert!(!ran.contains(",i;"), "{ran}");
}

/// A filter of the part's OnOpenPage in group 0 that no row of its table matches is gone when the page shows a row.
#[test]
fn a_group_0_filter_of_onopenpage_that_no_row_matches_is_dropped() {
    let none = (CODE, code(0, 5));
    assert_eq!(
        steps(&[(VIEW, VIEW_7), (none.0, &none.1)]),
        blank(7, 7),
        "FB_K_VC_OTHER_0"
    );
    assert_eq!(
        steps(&[(LINK, ", V = const(7)"), (none.0, &none.1)]),
        blank(0, 7),
        "FB_K_LC_OTHER_0"
    );
    let other_row = "Rec.SetRange(Grp, 2);";
    assert_eq!(steps(&[(CODE, other_row)]), blank(0, 0), "FB_K_LF_SAMEF_0");
}

/// Which row the filter matches makes no difference: no row, another row or the row under the link, the part runs as without
/// a filter ("XA HXO Tests" `F_NOKEY`, `F_OTHKEY` and `F_MATKEY` beside `F_NONE`).
#[test]
fn a_group_0_filter_of_onopenpage_is_dropped_whatever_row_it_matches() {
    let unfiltered = steps(&[]);
    for entry in [99, 3, 1] {
        let filter = format!("Rec.SetRange(\"Entry No.\", {entry});");
        assert_eq!(steps(&[(CODE, &filter)]), unfiltered, "Entry No. {entry}");
    }
}

/// A host that stored its rows in its own OnOpenPage shows a row as it opens: there the part keeps the filter of its OnOpenPage
/// ("XA HXO Tests" `H_NOKEY`, `H_OTHKEY`).
#[test]
fn a_group_0_filter_of_onopenpage_stays_on_a_host_that_opens_with_rows() {
    let fill = "for I := 1 to 3 do begin Rec.Id := I; Rec.Insert(); end;\n                    Rec.FindFirst();\n                    CurrPage.Update(false);";
    let stored = "    trigger OnOpenPage() var I: Integer; begin for I := 1 to 3 do begin Rec.Id := I; Rec.Insert(); end; Rec.FindFirst(); end;\n}\ncodeunit 51536";
    for entry in [99, 3] {
        let filter = format!("Rec.SetRange(\"Entry No.\", {entry});");
        let changes = [(CODE, filter.as_str()), (fill, ""), ("}\ncodeunit 51536", stored)];
        let b = format!("{entry},0,i;");
        // The open itself is left out: BC runs OnAfterGetCurrRecord on a blank record there, the runner nothing (al-runner issue 12261).
        let ran = steps(&changes);
        let after_open = ran.split_once('/').map(|(_, rest)| rest);
        assert_eq!(
            after_open,
            Some(format!("{b}/{b}/{b}/{b}{b}{b}/{b}").as_str()),
            "Entry No. {entry}"
        );
    }
}

/// A filter that an action of the part sets in group 0 after the fill: one that no row matches is in the blank record
/// (`X_NONE_A_AFTER`). One on the primary key that another row matches is gone on BC (`X_NONE_B_AFTER`), which is not built: the
/// part reads no blank record with its value.
#[test]
fn a_group_0_filter_set_after_the_open_reads_a_blank_record_only_when_no_row_has_its_key() {
    let ran = |entry: i32| {
        let part = "    var L: Codeunit \"BS Log\";\n    trigger OnOpenPage()";
        let action = format!(
            "    actions {{ area(Processing) {{ action(ToKey) {{ trigger OnAction() begin Rec.SetRange(\"Entry No.\", {entry}); CurrPage.Update(false); end; }} }} }}\n{part}"
        );
        steps(&[
            (part, &action),
            ("P.Fill.Invoke();", "P.Fill.Invoke(); P.Info.ToKey.Invoke();"),
            ("Line.DeleteAll();", ""),
        ])
    };
    let b = "99,0,i;";
    assert_eq!(ran(99), format!("0,0,i;/{b}/{b}/{b}/{b}{b}{b}/{b}"));
    assert_eq!(ran(3), "0,0,i;////3,7,r;/");
}

const TAKE_FILL: (&str, &str) = (
    "P.Fill.Invoke();\n        L.Take();",
    "P.Fill.Invoke();\n        T += '/fill=' + L.Take();",
);

/// The part's rows were there before the action: BC reads the part once at the fill (`F_NONE_ALL`), as main did.
#[test]
fn an_action_that_stores_no_part_row_keeps_its_one_read() {
    let ran = steps(&[("if I <> 2 then", "if true then"), TAKE_FILL]);
    assert_eq!(ran.split('/').nth(1), Some("fill=1,7,r;"), "{ran}");
}

/// Shapes no cell has keep the answer of every other page (al-runner issue 12275; BC's answer is not measured): the part keeps
/// its group 0 filter and reads no blank record where the host was opened with OpenView, or where an OnInit, an extension of
/// the part or an event subscriber could have set the filter.
#[test]
fn a_group_0_filter_of_an_unmeasured_source_keeps_the_answer_of_every_other_page() {
    let filter = "Rec.SetRange(\"Entry No.\", 99);";
    let part = "    var L: Codeunit \"BS Log\";\n    trigger OnOpenPage()";
    let on_init = format!("    trigger OnInit() begin end;\n{part}");
    let after = "}\ncodeunit 51536";
    let extension = format!(
        "}}\npageextension 51537 \"BS Info Ext\" extends \"BS Info\" {{ trigger OnOpenPage() begin {filter} end; }}\ncodeunit 51536"
    );
    let subscriber = format!(
        "}}\ncodeunit 51538 \"BS Sub\" {{ [EventSubscriber(ObjectType::Page, Page::\"BS Info\", OnOpenPageEvent, '', false, false)] local procedure Opened(var Rec: Record \"BS Line\") begin {filter} end; }}\ncodeunit 51536"
    );
    for (name, changes) in [
        ("OpenView", vec![(CODE, filter), ("P.OpenEdit();", "P.OpenView();")]),
        ("OnInit", vec![(CODE, filter), (part, on_init.as_str())]),
        ("extension", vec![(after, extension.as_str())]),
        ("subscriber", vec![(after, subscriber.as_str())]),
    ] {
        assert_eq!(steps(&changes), "/////", "{name}");
    }
}

/// The rows the part shows were there before the action, and the action inserted as many rows elsewhere into the same table,
/// or only a part of the shown rows: one read at the fill, the answer of every other page (not measured, al-runner issue
/// 12275).
#[test]
fn an_action_that_inserts_not_all_the_rows_the_part_shows_keeps_its_one_read() {
    let declare = (
        "var I: Integer;\n                begin",
        "var I: Integer; Line: Record \"BS Line\"; C: Record Company;\n                begin",
    );
    for (name, before, insert) in [
        (
            "unrelated inserts",
            "if true then",
            "Line.\"Entry No.\" := 10 + I; Line.Grp := 100; Line.Insert();",
        ),
        (
            "mixed rows",
            "if I = 1 then",
            "if I > 1 then begin Line.\"Entry No.\" := I; Line.Grp := I; Line.V := 7; Line.Other := 'row'; Line.Insert(); end;",
        ),
        (
            "same keys in another company",
            "if true then",
            "C.Name := 'Other'; if C.Insert() then; Line.ChangeCompany('Other'); Line.\"Entry No.\" := I; Line.Grp := I; Line.V := 7; Line.Insert();",
        ),
    ] {
        let stores = format!("begin Rec.Id := I; Rec.Insert(); {insert} end;");
        let ran = steps(&[
            ("codeunit 51532", COMPANY),
            ("if I <> 2 then", before),
            declare,
            ("begin Rec.Id := I; Rec.Insert(); end;", &stores),
            TAKE_FILL,
        ]);
        assert_eq!(ran.split('/').nth(1), Some("fill=1,7,r;"), "{name}: {ran}");
    }
}

/// The part's rows were there before the action, which deletes and inserts them again: one read, as main (no cell). A
/// DeleteAll that removes nothing before the inserts is measured: two reads (corpus PR 2669, `SixRows` of "WGP Tests").
#[test]
fn an_action_that_deletes_and_inserts_a_shown_row_again_keeps_its_one_read() {
    let again = "Line.\"Entry No.\" := I; Line.Grp := I; Line.V := 7; Line.Other := 'row'; Line.Insert();";
    for (name, before, delete, reads) in [
        (
            "Delete",
            "if true then",
            "if Line.Get(I, 7) then Line.Delete();",
            "fill=1,7,r;",
        ),
        (
            "DeleteAll",
            "if true then",
            "Line.SetRange(Grp, I); Line.DeleteAll(); Line.Reset();",
            "fill=1,7,r;",
        ),
        (
            "DeleteAll of nothing",
            "if false then",
            "Line.SetRange(Grp, I); Line.DeleteAll(); Line.Reset();",
            "fill=1,7,r;1,7,r;",
        ),
    ] {
        let stores = format!("begin Rec.Id := I; Rec.Insert(); {delete} {again} end;");
        let ran = steps(&[
            ("if I <> 2 then", before),
            (
                "var I: Integer;\n                begin",
                "var I: Integer; Line: Record \"BS Line\";\n                begin",
            ),
            ("begin Rec.Id := I; Rec.Insert(); end;", &stores),
            TAKE_FILL,
        ]);
        assert_eq!(ran.split('/').nth(1), Some(reads), "{name}: {ran}");
    }
}

/// A part over a temporary table shows its own rows: database rows the action inserts with the same keys are not those rows.
#[test]
fn an_action_that_inserts_database_rows_under_the_keys_of_a_temporary_part_keeps_its_one_read() {
    let row =
        |n: i32| format!("Rec.\"Entry No.\" := {n}; Rec.Grp := {n}; Rec.V := 7; Rec.Other := 'row'; Rec.Insert();");
    let own_rows = format!("{} {} {} Rec.FindFirst();", row(1), row(2), row(3));
    let stores =
        "begin Rec.Id := I; Rec.Insert(); Line.\"Entry No.\" := I; Line.Grp := I; Line.V := 7; Line.Insert(); end;";
    let ran = steps(&[
        (VIEW, "SourceTableTemporary = true;"),
        (CODE, &own_rows),
        ("if I <> 2 then", "if false then"),
        (
            "var I: Integer;\n                begin",
            "var I: Integer; Line: Record \"BS Line\";\n                begin",
        ),
        ("begin Rec.Id := I; Rec.Insert(); end;", stores),
        TAKE_FILL,
    ]);
    assert_eq!(ran.split('/').nth(1), Some("fill=1,7,r;"), "{ran}");
}

/// A SubPageView on a field the link does not name hides the part's row of the second row the action stores: that row has no
/// part row, so the action keeps the one read it had. Without the SubPageView it reads twice.
#[test]
fn a_subpageview_that_hides_the_part_row_of_a_stored_row_keeps_the_reads_of_the_action() {
    let line = "Line.\"Entry No.\" := I; Line.Grp := I; Line.V := 7; Line.Other := 'row'; if I = 2 then Line.Other := 'x'; Line.Insert();";
    let stores = format!("begin Rec.Id := I; Rec.Insert(); {line} end;");
    for (view, reads) in [
        ("; SubPageView = where(Other = const('row'))", "fill=1,7,r;"),
        ("", "fill=1,7,r;1,7,r;"),
    ] {
        let ran = steps(&[
            ("if I <> 2 then", "if false then"),
            (
                "var I: Integer;\n                begin",
                "var I: Integer; Line: Record \"BS Line\";\n                begin",
            ),
            ("begin Rec.Id := I; Rec.Insert(); end;", &stores),
            (LINK, view),
            TAKE_FILL,
        ]);
        assert_eq!(ran.split('/').nth(1), Some(reads), "{ran}");
    }
}

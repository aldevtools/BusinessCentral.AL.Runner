//! The transitions of the state of a linked part of a lookup that need more than one call on one part: two parts, a save, a call
//! outside the matrix, and what clears the client's selection. The sources are those of `selection_filter_linked_part_no_row`.

use super::selection_filter_linked_part_no_row::{AGAIN, LINES_IN_PRIMARY_KEY, TWO_ROWS, calls_on_lookup};

const EDITABLE: (&str, &str) = ("\"SP Line\"; Editable = false;", "\"SP Line\";");

/// A second linked part, filtered to the row S2 1.
const SECOND_PART: (&str, &str) = (
    "SubPageLink = Cust = field(Id); }",
    "SubPageLink = Cust = field(Id); } part(Lines2; \"SP Lines\") { SubPageLink = Cust = field(Id); }",
);

fn on_two_parts(step: &str) -> String {
    let filtered = format!("Lookup.Lines2.Filter.SetFilter(Doc, 'S2'); Log.Take(); {step}");
    let second_row = ("AddLine('S2', 1, 1);", "AddLine('S2', 1, 1); AddLine('S2', 2, 1);");
    calls_on_lookup(&filtered, "OK", &[LINES_IN_PRIMARY_KEY, SECOND_PART, second_row])
}

/// OK runs the pending reads, the last part first; an action of a part runs its own alone. BC 28.5, the matrix of runner PR 12109:
/// TP3R/F_G_OK_3 `OK[2R1 R1]`, TP3R/F_G_PACT_OK_3 `PACT[R1 R1 pAct R1 ...] OK[2R1]`.
#[test]
fn each_of_two_parts_keeps_its_own_pending_read() {
    let got = on_two_parts("");
    assert!(got.ends_with("close [PR S2/1 | PR S1/1]"), "{got}");
    let got = on_two_parts("Lookup.Lines.PartAct.Invoke()");
    assert!(got.ends_with("close [PR S2/1]"), "{got}");
    assert!(got.contains("step [PR S1/1 | PR S1/1 | pAct |"), "{got}");
}

/// The value the test typed is saved before the Cancel reads its row. BC 28.5, the matrix of runner PR 12109: P3E/F_PSET_CA_1.
#[test]
fn the_cancel_saves_the_typed_row_before_it_reads_it() {
    let table_trigger = (
        "keys { key(PK; Doc, \"Line No.\")",
        "trigger OnModify() var Log: Codeunit \"SP Log\"; begin Log.Add('TMod'); end; keys { key(PK; Doc, \"Line No.\")",
    );
    let got = calls_on_lookup(
        "Lookup.Lines.QtyCtl.SetValue(5)",
        "Cancel",
        &[LINES_IN_PRIMARY_KEY, EDITABLE, table_trigger],
    );
    assert_eq!(
        got,
        format!("{TWO_ROWS} step [] close [TMod | PR S1/1 | PF= | PR S1/1]")
    );
}

/// A call the matrix does not hold runs the pending read of a part landed from the start of its view and ends the rule: the Cancel
/// after it reads nothing of the rule, as on main.
#[test]
fn a_call_outside_the_matrix_ends_the_rule() {
    let got = calls_on_lookup(
        "Lookup.Lines.FindFirstField(DocCtl, 'S1')",
        "Cancel",
        &[LINES_IN_PRIMARY_KEY],
    );
    assert_eq!(got, format!("{TWO_ROWS} step [PR S1/1] close [HR]"));
}

/// An Update a part asks for in the host's OnValidate reads that part again. BC 28.5, the matrix of runner PR 12109:
/// ULP3R/F_M2_OK_3 `M2[hVal R1 F=>:11 R1 ...] OK[]`.
#[test]
fn an_update_a_part_asks_for_in_a_host_validate_reads_it_again() {
    let changes = &[
        LINES_IN_PRIMARY_KEY,
        (
            "procedure Selected(): Text\n    var Sel:",
            "procedure Upd() begin CurrPage.Update(false); end;\n    procedure Selected(): Text\n    var Sel:",
        ),
        (
            "Log.Add('hVal'); CurrPage.Update(false);",
            "Log.Add('hVal'); CurrPage.Lines.Page.Upd();",
        ),
    ];
    let got = calls_on_lookup("Lookup.HostCtl.SetValue(1)", "OK", changes);
    assert_eq!(got, format!("{TWO_ROWS} step [hVal | PR S1/1 | {AGAIN}] close []"));
}

/// An Update a host action asks a part for reads that part's row once more before any part reads again. BC 28.5, the matrix of
/// runner PR 12109: UOP3R/F_HUPD_OK_3 `hUpd 2F=:11 2R1 F=>:11`.
#[test]
fn an_update_a_part_asks_for_in_a_host_action_reads_its_row_first() {
    let changes = &[
        LINES_IN_PRIMARY_KEY,
        SECOND_PART,
        (
            "procedure Selected(): Text\n    var Sel:",
            "procedure Upd() begin CurrPage.Update(false); end;\n    procedure Selected(): Text\n    var Sel:",
        ),
        ("Log.Add('hAct');", "Log.Add('hAct'); CurrPage.Lines2.Page.Upd();"),
    ];
    let got = calls_on_lookup("Lookup.HostAct.Invoke()", "OK", changes);
    assert!(got.contains("step [PR S1/1 | hAct | PF= | PR S1/1 | PF=>"), "{got}");
}

/// The own action of a part reads it again once, with an Update in the action as without one. BC 28.5, the matrix of runner PR
/// 12109: P3R/F_PACT_OK_3, UHP3R/F_PUPD_OK_3.
#[test]
fn an_update_in_the_own_action_reads_no_more_than_the_action() {
    let step = "Lookup.Lines.PartAct.Invoke()";
    let update = ("Log.Add('pAct');", "Log.Add('pAct'); CurrPage.Update(false);");
    assert_eq!(
        calls_on_lookup(step, "OK", &[LINES_IN_PRIMARY_KEY, update]),
        calls_on_lookup(step, "OK", &[LINES_IN_PRIMARY_KEY])
    );
}

/// A part of a lookup that opens again follows the rule from that open on.
#[test]
fn a_second_open_of_the_lookup_starts_the_rule_again() {
    let twice = (
        "Result := Lookup.RunModal();",
        "Result := Lookup.RunModal(); Result := Lookup.RunModal();",
    );
    assert_eq!(
        calls_on_lookup("", "OK", &[LINES_IN_PRIMARY_KEY, twice]),
        calls_on_lookup("", "OK", &[LINES_IN_PRIMARY_KEY])
    );
}

/// After the close the server holds the row the part stands on, also when the close read nothing. BC 28.5, the matrix of runner
/// PR 12109: P1R/F_NEXT_OK_2 `sel{Line No.: 2}`.
#[test]
fn the_selection_after_next_names_the_row_the_part_stands_on() {
    let got = selection_on("Lookup.Lines.Next()", &[AGR_ONLY.0, AGR_ONLY.1]);
    assert_eq!(got, "1~Doc: S1, Line No.: 2 got 1/S1/2");
}

/// The part without its find triggers.
const AGR_ONLY: ((&str, &str), (&str, &str)) = (
    (
        "trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('PF' + Which); exit(Found); end;",
        "",
    ),
    (
        "trigger OnNextRecord(Steps: Integer): Integer var Moved: Integer; begin Moved := Rec.Next(Steps); Log.Add('PN' + Format(Steps) + '=' + Format(Moved)); exit(Moved); end;",
        "",
    ),
);

/// What the closed lookup answers for SetSelectionFilter into a fresh record after `step`.
fn selection_on(step: &str, more: &[(&str, &str)]) -> String {
    let mut changes = vec![
        LINES_IN_PRIMARY_KEY,
        (
            "Error('%1 close [%2]', Steps, Log.Take());",
            "Error(Lookup.Selected());",
        ),
        (
            "exit('copy ' + Describe(Sel) + ' fresh ' + Describe(Fresh));",
            "exit(Format(Fresh.Count()) + '~' + Fresh.GetFilters());",
        ),
    ];
    changes.extend_from_slice(more);
    calls_on_lookup(step, "OK", &changes)
}

/// `GoToKey` off a typed row: the rows S1 1 and S1 2 are selected, and the part stands on S1 1.
const TWO_SELECTED: &str =
    "Lookup.Lines.GoToKey('S1', 2); Lookup.Lines.QtyCtl.SetValue(5); Lookup.Lines.GoToKey('S1', 1)";
const BOTH: &str = "2~Marked: Yes, Doc: S1 got 1/S1/1";

/// Which rows are selected is measured after a filter, `Next()`, `Last()`, a SetValue on the part and `GoToKey` while one row is
/// selected. Every other call, and each of those while two rows are selected, forgets it: the selection is the row the part stands on,
/// as on main.
#[test]
fn a_call_without_a_cell_forgets_the_selected_rows() {
    let editable = &[EDITABLE];
    assert_eq!(selection_on(TWO_SELECTED, editable), BOTH);
    let one = |line: i32| format!("1~Doc: S1, Line No.: {line} got 1/S1/{line}");
    for (call, line) in [
        ("Lookup.Lines.Next()", 2),
        ("Lookup.Lines.Last()", 2),
        ("Lookup.HostAct.Invoke()", 1),
    ] {
        let got = selection_on(&format!("{TWO_SELECTED}; {call}"), editable);
        assert_eq!(got, one(line), "{call}");
    }
    let after_host_write = "Lookup.Lines.Next(); Lookup.NameCtl.SetValue('x'); Lookup.Lines.QtyCtl.SetValue(5); Lookup.Lines.GoToKey('S1', 2)";
    assert_eq!(selection_on(after_host_write, editable), one(2));
}

/// A page that is still open answers as main does: the Cancel reads the part while two rows are selected, and SetSelectionFilter in
/// OnAfterGetRecord gives one.
#[test]
fn an_open_page_gives_the_row_it_stands_on() {
    let in_trigger = (
        "begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec.\"Line No.\")); end;",
        "var One: Record \"SP Line\"; begin CurrPage.SetSelectionFilter(One); Log.Add('PR' + Format(One.Count())); end;",
    );
    let got = calls_on_lookup(TWO_SELECTED, "Cancel", &[LINES_IN_PRIMARY_KEY, EDITABLE, in_trigger]);
    assert!(got.contains("close [") && !got.contains("PR2"), "{got}");
}

/// A record with filters keeps main's answer: one row.
#[test]
fn a_record_with_filters_gets_the_row_the_part_stands_on() {
    let copy = (
        "exit(Format(Fresh.Count()) + '~' + Fresh.GetFilters());",
        "exit(Format(Sel.Count()) + '~' + Sel.GetFilters());",
    );
    let got = selection_on(TWO_SELECTED, &[EDITABLE, copy]);
    assert!(got.starts_with("1~"), "{got}");
}

/// A view of one row in a descending order asks `=<` when it reads again. BC 28.5, the matrix of runner PR 12109:
/// DDP3R/M2_OK_1 `M2[hVal F=>:11 R1 ... 2F=<:11 2R1 ...]`.
#[test]
fn a_descending_view_reads_again_from_its_row_down() {
    let changes = &[
        (
            " SubPageView = sorting(Cust);",
            " SubPageView = sorting(Doc, \"Line No.\") order(descending);",
        ),
        ("AddLine('S1', 2, 1); AddLine('S2', 1, 1); ", ""),
    ];
    let got = calls_on_lookup("Lookup.HostCtl.SetValue(1)", "OK", changes);
    assert!(got.contains("PF=< |"), "{got}");
}

const UNFILTERED: (&str, &str) = ("Lookup.Lines.Filter.SetFilter(Doc, DocFilter);", "");

/// `GoToKey` straight after the open leaves no read of its own next to the pending one: none on the row read last, one on another.
/// BC 28.5, the matrix of runner PR 12109: NAPP3E/GTKF_SEL2_OK_3 `GTKF=1[] SEL2[2R1 2sel ...`, NAPP3E/GTKL_SEL2_OK_3
/// `GTKL=1[] SEL2[2R3 2R3 2sel ...`.
#[test]
fn a_go_to_key_after_the_open_leaves_one_pending_read() {
    let act_after = |line: &str| {
        let step = format!("Lookup.Lines.GoToKey('S1', {line}); Lookup.Lines.PartAct.Invoke()");
        calls_on_lookup(&step, "OK", &[LINES_IN_PRIMARY_KEY, UNFILTERED])
    };
    let first = act_after("1");
    assert!(first.starts_with("filter [] step [PR S1/1 | pAct |"), "{first}");
    let second = act_after("2");
    assert!(
        second.starts_with("filter [] step [PR S1/2 | PR S1/2 | pAct |"),
        "{second}"
    );
}

/// The open of a descending part with OnFindRecord and without row triggers steps back over the rows above the one it lands on,
/// and its moves ask the page nothing. BC 28.5, the matrix of runner PR 12109: NDPP2E/GTKL_SEL2_OK_3
/// `open[... 2F=><:11 2N1=0:1 2N-1=-1:2 2N-1=-1:3 2N-1=0:3] GTKL=1[]`, NDPP2E/V2_OK_1 `2N1=0:1 2N-1=0:1`.
#[test]
fn a_descending_part_without_row_triggers_steps_back_at_the_open() {
    let descending = [
        (
            " SubPageView = sorting(Cust);",
            " SubPageView = sorting(Doc, \"Line No.\") order(descending);",
        ),
        (
            "trigger OnAfterGetRecord() begin Log.Add('PR ' + Rec.Doc + '/' + Format(Rec.\"Line No.\")); end;",
            "",
        ),
        (
            "\"SP Line\"; Editable = false;",
            "\"SP Line\"; SourceTableView = where(Cust = filter(< 99)); Editable = false;",
        ),
    ];
    let opened = |more: &[(&str, &str)]| {
        let mut changes = descending.to_vec();
        changes.extend_from_slice(&[UNFILTERED, ("begin\n        Log.Take();", "begin")]);
        changes.extend_from_slice(more);
        calls_on_lookup("", "OK", &changes)
    };
    let three = opened(&[]);
    assert!(three.contains("PF=>< | PN1=0 | PN-1=-1 | PN-1=-1 | PN-1=0]"), "{three}");
    let one = opened(&[("AddLine('S1', 2, 1); AddLine('S2', 1, 1); ", "")]);
    assert!(one.contains("PF=>< | PN1=0 | PN-1=0]"), "{one}");
    // A filter lands from the first row of the view: no step back (KDPP2E/G_SEL2_OK_1 `G[2F-:11 2N1=0:1]`).
    let one_row = ("AddLine('S1', 2, 1); AddLine('S2', 1, 1); ", "");
    // `Next()` there asks the page nothing (KDPP2R/G_NEXT2_SEL2_OK_1 `NEXT2=0[]`).
    let filtered = calls_on_lookup("Lookup.Lines.Next()", "OK", &[&descending[..], &[one_row]].concat());
    assert!(filtered.contains("filter [PF- | PN1=0] step []"), "{filtered}");
    let moves = "Lookup.Lines.GoToKey('S2', 1); Lookup.Lines.Last(); Lookup.Lines.First()";
    let moved = calls_on_lookup(moves, "OK", &[&descending[..], &[UNFILTERED]].concat());
    assert!(moved.contains("step [] "), "{moved}");
}

/// OK saves the row typed in the second part, then the part before it over the same table reads it: its own row once, asked for with
/// `=`, another row twice and then its own. BC 28.5, the matrix of runner PR 12109: NAPP3E/PSET2_OK_3 `OK[F=:11 R1]`,
/// NDPP1E/PSET2_OK_3 `OK[R3 R3 R1]`, NDPP1E/PSET2_CA_3 `CA[R3 R3 R1 R1 2R3]`.
#[test]
fn a_part_reads_the_row_the_close_saved_in_the_part_after_it() {
    let typed = "Lookup.Lines2.QtyCtl.SetValue(5)";
    let same_row = [LINES_IN_PRIMARY_KEY, UNFILTERED, EDITABLE, SECOND_PART];
    let got = calls_on_lookup(typed, "OK", &same_row);
    assert!(got.ends_with("step [] close [PF= | PR S1/1]"), "{got}");
    let descending = (
        "part(Lines2; \"SP Lines\") { SubPageLink = Cust = field(Id); }",
        "part(Lines2; \"SP Lines\") { SubPageLink = Cust = field(Id); SubPageView = sorting(Doc, \"Line No.\") order(descending); }",
    );
    let other_row = [&same_row[..], &[descending, AGR_ONLY.0, AGR_ONLY.1]].concat();
    let got = calls_on_lookup(typed, "OK", &other_row);
    assert!(got.ends_with("step [] close [PR S2/1 | PR S2/1 | PR S1/1]"), "{got}");
    let got = calls_on_lookup(typed, "Cancel", &other_row);
    assert!(
        got.ends_with("close [PR S2/1 | PR S2/1 | PR S1/1 | PR S1/1 | PR S2/1]"),
        "{got}"
    );
}

/// The part that the test filtered and typed in runs its own pending read first, and a part with OnFindRecord asks for the other row
/// between its two reads. BC 28.5, the matrix of runner PR 12109: KDPP1E/G_PSET2_CA_3 `CA[2R3 R3 R3 R1 R1 2R3 2R3]`,
/// KDPP3E/G_PSET2_OK_3 `OK[2R3 R3 F=:13 R3 R1]`.
#[test]
fn the_typed_part_reads_its_pending_row_before_the_part_before_it() {
    let typed = "Lookup.Lines2.Filter.SetFilter(Doc, 'S2'); Log.Take(); Lookup.Lines2.QtyCtl.SetValue(5)";
    let second_row = ("AddLine('S2', 1, 1);", "AddLine('S2', 1, 1); AddLine('S2', 2, 1);");
    let parts = [LINES_IN_PRIMARY_KEY, UNFILTERED, EDITABLE, SECOND_PART, second_row];
    let got = calls_on_lookup(typed, "OK", &parts);
    let other = "PR S2/1 | PR S2/1 | PF= | PR S2/1 | PR S1/1";
    assert!(got.ends_with(&format!("step [] close [{other}]")), "{got}");
    let got = calls_on_lookup(typed, "Cancel", &[&parts[..], &[AGR_ONLY.0, AGR_ONLY.1]].concat());
    let reads = "PR S2/1 | PR S2/1 | PR S2/1 | PR S1/1 | PR S1/1 | PR S2/1";
    assert!(got.ends_with(&format!("close [{reads}]")), "{got}");
}

/// `Last()` on 20 rows straight after the open: no read is pending, so only the last row and the end are read. BC 28.5, the matrix
/// of runner PR 12109: KAPP3E/LAST2_SEL2_OK_20 `LAST2=1[2R20 2N1=0:20]`, next to P3R/F_LAST_OK_20 `LAST=1[R1 R20 N1=0:20]`.
#[test]
fn last_after_the_open_reads_the_end_of_a_full_load_only() {
    let rows = (
        "AddLine('S1', 2, 1); AddLine('S2', 1, 1); ",
        "for LineNo := 2 to 20 do AddLine('S1', LineNo, 1); ",
    );
    let counter = ("Head: Record", "LineNo: Integer; Head: Record");
    let got = calls_on_lookup("Lookup.Lines.Last()", "OK", &[UNFILTERED, rows, counter]);
    assert!(got.contains("step [PR S1/20 | PN1=0]"), "{got}");
}

/// The action of a part on its new line has no rule: the Cancel after it reads nothing, as on main. BC 28.5, the matrix of runner
/// PR 12109, not followed: NAPP1E/NEXT2_SEL2_CA_1.
#[test]
fn an_action_on_the_new_line_ends_the_rule() {
    let one_row = ("AddLine('S1', 2, 1); AddLine('S2', 1, 1); ", "");
    let changes = [
        LINES_IN_PRIMARY_KEY,
        UNFILTERED,
        EDITABLE,
        SECOND_PART,
        one_row,
        AGR_ONLY.0,
        AGR_ONLY.1,
    ];
    let step = "Lookup.Lines2.Next(); Lookup.Lines2.PartAct.Invoke()";
    let got = calls_on_lookup(step, "Cancel", &changes);
    assert!(got.contains("pAct") && got.ends_with("close [HR]"), "{got}");
}

/// A SetValue of the linking field lands a descending part without OnFindRecord on the last row of its view, and it reads up from
/// there, in the primary key and in a key that starts with the link field, there also with a filter of the test. BC 28.5, the matrix
/// of runner PR 12109: NDPP1E/SLNK_OK_3 and KDPP1E/SLNK_OK_3 `SLNK[... 2R51 2R52 2R100] OK[2R51]`, KDPP1E/G_SLNK_OK_3
/// `SLNK[... 2R51 2R52] OK[2R51]`.
#[test]
fn a_new_link_value_lands_a_descending_part_on_its_last_row() {
    let view =
        |key: &str| format!("SubPageLink = Cust = field(LinkNo); SubPageView = sorting({key}) order(descending);");
    let after = |key: &str, step: &str| {
        let changes = [
            (
                "field(2; Name; Text[20]) { }",
                "field(2; Name; Text[20]) { } field(3; LinkNo; Integer) { }",
            ),
            (
                "field(NameCtl; Rec.Name) { }",
                "field(NameCtl; Rec.Name) { } field(LinkCtl; Rec.LinkNo) { }",
            ),
            ("Head.Id := 1;", "Head.Id := 1; Head.LinkNo := 1;"),
            (
                "SubPageLink = Cust = field(Id); SubPageView = sorting(Cust);",
                &view(key),
            ),
            (
                "AddLine('S9', 1, 2);",
                "AddLine('S9', 1, 2); AddLine('S9', 2, 2); AddLine('S9', 3, 2);",
            ),
            UNFILTERED,
            AGR_ONLY.0,
            AGR_ONLY.1,
        ];
        calls_on_lookup(&format!("{step}Lookup.LinkCtl.SetValue(2)"), "OK", &changes)
    };
    let filter = "Lookup.Lines.Filter.SetFilter(Doc, 'S*'); Log.Take(); ";
    for (key, step) in [("Doc, \"Line No.\"", ""), ("Cust", ""), ("Cust", filter)] {
        let got = after(key, step);
        assert!(
            got.contains("PR S9/1 | PR S9/2 | PR S9/3] close [PR S9/1]"),
            "{key} {step}: {got}"
        );
    }
}

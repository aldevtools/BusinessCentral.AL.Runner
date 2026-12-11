//! A part without OnFindRecord whose OnOpenPage leaves Rec on a row other than the first of its view (al-runner issue 10534):
//! it opens on that row in the states corpus probe PRs 2071 and 2119 measured (the corpus cases test those); in any other
//! state it is refused at its open read instead of reading from its first row (`pages::open::part_rec_row`). A part whose
//! OnOpenPage leaves Rec on its first row keeps its first-row read. So do a part whose OnOpenPage left alone the row its host's
//! code chose, a part of a host that shows no row, and a Rec on the blank key no trigger read (review of runner PR 10543, H2
//! to H4).

use al_builtins::native::Signal;
use al_testkit::{Built, text};

fn src(open_page_end: &str) -> String {
    src_with(&format!("Fill(1, 3); {open_page_end}"), "ListPlus", "")
}

/// The part's OnOpenPage body `part_open`, the host's page type and the host's OnOpenPage body `host_open`.
fn src_with(part_open: &str, host_type: &str, host_open: &str) -> String {
    format!(
        r#"
table 70510 "PG POR Row"
{{
    TableType = Temporary;
    fields {{ field(1; "No."; Integer) {{ }} }}
    keys {{ key(PK; "No.") {{ Clustered = true; }} }}
}}
table 70511 "PG POR Host"
{{
    fields {{ field(1; Code; Code[10]) {{ }} }}
    keys {{ key(PK; Code) {{ Clustered = true; }} }}
}}
page 70512 "PG POR Part"
{{
    PageType = ListPart;
    SourceTable = "PG POR Row";
    SourceTableTemporary = true;
    Editable = false;
    layout {{ area(Content) {{ repeater(Rows) {{ field("No."; Rec."No.") {{ }} }} }} }}
    trigger OnOpenPage()
    begin
        {part_open}
    end;

    procedure Fill(First: Integer; Last: Integer)
    var
        No: Integer;
    begin
        for No := First to Last do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
    end;

    procedure FillAndGet()
    begin
        Fill(1, 3);
        Rec.Get(2);
    end;
}}
page 70513 "PG POR Host"
{{
    PageType = {host_type};
    SourceTable = "PG POR Host";
    layout {{ area(Content) {{ field(Code; Rec.Code) {{ }} part(Lines; "PG POR Part") {{ }} }} }}
    trigger OnOpenPage()
    begin
        {host_open}
    end;
}}
codeunit 70514 T
{{
    procedure OpenAndRead(): Text
    var
        HostRow: Record "PG POR Host";
        Host: TestPage "PG POR Host";
        Shown: Text;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
        exit(Shown);
    end;

    procedure OpenViewWithoutHostRow(): Text
    var
        HostRow: Record "PG POR Host";
        Host: TestPage "PG POR Host";
        Shown: Text;
    begin
        HostRow.DeleteAll();
        Host.OpenView();
        Shown := Host.Lines."No.".Value();
        Host.Close();
        exit(Shown);
    end;
}}
"#
    )
}

#[test]
fn a_part_whose_on_open_page_leaves_rec_on_a_later_row_of_a_host_no_probe_measured_is_refused_at_its_open_read() {
    // A Worksheet host: the probes measured ListPlus and Card hosts.
    let mut b = Built::from_source(&src_with("Fill(1, 3); Rec.Get(2);", "Worksheet", ""));
    assert_refused(b.run_in("T", "OpenAndRead"));
}

#[test]
fn a_part_whose_on_open_page_leaves_rec_on_its_first_row_reads_from_it() {
    let mut b = Built::from_source(&src("Rec.FindFirst();"));
    assert_eq!(text(b.run_in("T", "OpenAndRead")), "1");
}

fn assert_refused(r: Result<al_builtins::value::Value, Signal>) {
    match r {
        Err(Signal::Unsupported(why)) => assert!(
            why.to_string()
                .contains("whose OnOpenPage left Rec on a row other than the first of its view"),
            "{why}"
        ),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn the_part_of_a_card_host_that_shows_no_row_shows_none_whatever_row_its_on_open_page_got() {
    // Review of runner PR 10543, H2: the host's blank landing decides before any row lookup of the part.
    let mut b = Built::from_source(&src_with("Fill(1, 2); Rec.Get(2);", "Card", ""));
    assert_eq!(text(b.run_in("T", "OpenViewWithoutHostRow")), "");
}

#[test]
fn a_row_the_hosts_code_chose_before_a_part_on_open_page_that_moves_nothing_keeps_main_s_read() {
    // Review of runner PR 10543, H3: the host's OnOpenPage fills the part and gets row 2; the part's own OnOpenPage reads
    // nothing and moves nothing.
    let mut b = Built::from_source(&src_with(
        "Rec.Count();",
        "ListPlus",
        "CurrPage.Lines.Page.FillAndGet();",
    ));
    assert_eq!(text(b.run_in("T", "OpenAndRead")), "1");
}

#[test]
fn a_get_of_a_later_row_on_the_blank_key_is_refused() {
    // Review of runner PR 10543, H4: rows -1 and 0; Get(0) leaves Rec on a real row with the blank key, after row -1.
    let mut b = Built::from_source(&src_with("Fill(-1, 0); Rec.Get(0);", "ListPlus", ""));
    assert_refused(b.run_in("T", "OpenAndRead"));
}

#[test]
fn rows_inserted_back_to_the_blank_key_without_a_read_keep_main_s_read() {
    // Review of runner PR 10543, H4: the last insert leaves Rec on the blank key it had before; no trigger read a row.
    let mut b = Built::from_source(&src_with("Fill(-1, 0);", "ListPlus", ""));
    assert_eq!(text(b.run_in("T", "OpenAndRead")), "-1");
}

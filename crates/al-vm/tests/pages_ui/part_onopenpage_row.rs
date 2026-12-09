//! A part without OnFindRecord whose OnOpenPage leaves Rec on a row other than the first of its view (al-runner issue 10534):
//! which row it opens on is measured for one shape only (corpus probe PR 2071, `OpenEdit_ListPlus_PlainPartGetDay2`, the
//! host's OnAfterGetRecord asking the part's `CurrPage.Update(false)`), so every other shape is refused at the part's open
//! read instead of reading it from its first row (`pages::open::part_rec_row`). A part whose OnOpenPage leaves Rec on its
//! first row keeps its first-row read.

use al_builtins::native::Signal;
use al_testkit::{Built, text};

fn src(open_page_end: &str) -> String {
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
    var
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Insert();
        end;
        {open_page_end}
    end;
}}
page 70513 "PG POR Host"
{{
    PageType = ListPlus;
    SourceTable = "PG POR Host";
    layout {{ area(Content) {{ field(Code; Rec.Code) {{ }} part(Lines; "PG POR Part") {{ }} }} }}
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
}}
"#
    )
}

#[test]
fn a_part_whose_on_open_page_leaves_rec_on_a_later_row_is_refused_at_its_open_read() {
    let mut b = Built::from_source(&src("Rec.Get(2);"));
    match b.run_in("T", "OpenAndRead") {
        Err(Signal::Unsupported(why)) => {
            assert!(
                why.to_string()
                    .contains("whose OnOpenPage left Rec on a row other than the first of its view"),
                "{why}"
            )
        }
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn a_part_whose_on_open_page_leaves_rec_on_its_first_row_reads_from_it() {
    let mut b = Built::from_source(&src("Rec.FindFirst();"));
    assert_eq!(text(b.run_in("T", "OpenAndRead")), "1");
}

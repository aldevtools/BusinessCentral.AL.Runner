//! Editable() of a control bound to an element of a page array refuses in a state probe corpus PR 2144 did not measure
//! (al-vm pages/array_element_editable.rs, al-runner issue 10710): a Worksheet, an element of a Time array, and a part of a
//! Card that says `Editable = false` (measured there, but the plain-variable path answers otherwise). The measured Card
//! answers Yes, as its plain twin does (PR 2144 `OpenEdit_CardOwnCells`).

use al_builtins::native::Signal;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69960 "AE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
page 69961 "AE Card"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) {
        field(Plain; PlainCell) { }
        field(Cell; CellData[1]) { }
        field(TimeCell; TimeData[1]) { }
    } } }
    var CellData: array[3] of Decimal; TimeData: array[3] of Time; PlainCell: Decimal;
}
page 69962 "AE Sheet"
{
    PageType = Worksheet; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
page 69963 "AE Cells"
{
    PageType = ListPart; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
page 69964 "AE RO Host"
{
    PageType = Card; Editable = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Cells") { } } }
}
codeunit 69965 C
{
    procedure CardCells(): Text
    var P: TestPage "AE Card";
    begin
        P.OpenEdit();
        exit(Format(P.Plain.Editable()) + Format(P.Cell.Editable()));
    end;
    procedure CardTime(): Text
    var P: TestPage "AE Card";
    begin
        P.OpenEdit();
        exit(Format(P.TimeCell.Editable()));
    end;
    procedure Sheet(): Text
    var R: Record "AE Row"; P: TestPage "AE Sheet";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cell.Editable()));
    end;
    procedure ReadOnlyHost(): Text
    var R: Record "AE Row"; P: TestPage "AE RO Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
}
"#;

fn refusal(routine: &str) -> String {
    match run_in(SRC, "C", routine) {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

#[test]
fn an_element_on_a_measured_card_reads_as_its_plain_twin() {
    assert_eq!(text(run_in(SRC, "C", "CardCells")), "YesYes");
}

#[test]
fn an_element_of_an_unmeasured_type_is_refused() {
    assert!(refusal("CardTime").contains("element of a page array"));
}

#[test]
fn an_element_on_a_worksheet_is_refused() {
    assert!(refusal("Sheet").contains("element of a page array"));
}

#[test]
fn an_element_in_a_part_of_a_read_only_card_is_refused() {
    assert!(refusal("ReadOnlyHost").contains("element of a page array"));
}

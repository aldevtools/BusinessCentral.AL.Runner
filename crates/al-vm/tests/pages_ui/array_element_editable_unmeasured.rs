//! Editable() of a control bound to an element of a page array refuses in a state probe corpus PR 2144 did not measure
//! (al-vm pages/array_element_editable.rs, al-runner issue 10710): a Worksheet, an element of a Time array, a part of a
//! Card that says `Editable = false` (measured there, but the plain-variable path answers otherwise), a page whose code set
//! `CurrPage.Editable` other than in OnOpenPage (OnInit, a part's OnInit, OnAfterGetCurrRecord, an action), a page or a
//! part's host that a page extension extends, a part whose part control says `Visible = true` (only a Visible expression
//! is measured), a new line reached by `Next()` or left by a filter rather than started by `New()`, a part on a host with a
//! SourceTable, with a SubPageLink, inside a group or in `area(FactBoxes)`, and a new line reached by a move or a filter
//! after an earlier `New()` or over an empty table. The measured Card answers Yes, as its plain twin does (PR 2144
//! `OpenEdit_CardOwnCells`), and so do the new line of an empty table at the open and the line `New()` started
//! (`OpenEdit_InsertListEmpty`, `OpenEdit_CardHost_InsertListPartEmpty`, `OpenEdit_InsertList_NewLine`). OpenNew of a Card
//! that says `Editable = false` opens as OpenView (al-vm pages/open_new_props.rs), so its element reads as under OpenView.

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
page 69966 "AE Init Card"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { field(Cell; CellData[1]) { } } } }
    trigger OnInit() begin CurrPage.Editable(false); end;
    var CellData: array[3] of Decimal;
}
page 69967 "AE Current Card"
{
    PageType = Card; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { field(Cell; CellData[1]) { } } } }
    trigger OnAfterGetCurrRecord() begin CurrPage.Editable(false); end;
    var CellData: array[3] of Decimal;
}
page 69968 "AE Action Card"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { field(Cell; CellData[1]) { } } } }
    actions { area(Processing) { action(Lock) { trigger OnAction() begin CurrPage.Editable(false); end; } } }
    var CellData: array[3] of Decimal;
}
page 69969 "AE Ext Cells"
{
    PageType = ListPart; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
pageextension 69970 "AE Ext Cells Ext" extends "AE Ext Cells"
{
    layout { modify(Cell) { Editable = false; } }
}
page 69971 "AE Ext Cells Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Ext Cells") { } } }
}
page 69972 "AE Ext Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Cells") { } } }
}
pageextension 69973 "AE Ext Host Ext" extends "AE Ext Host"
{
    trigger OnOpenPage() begin end;
}
page 69974 "AE Shown Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Cells") { Visible = true; } } }
}
page 69975 "AE Init Cells"
{
    PageType = ListPart; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Cell; CellData[1]) { } } } }
    trigger OnInit() begin CurrPage.Editable(false); end;
    var CellData: array[3] of Decimal;
}
page 69976 "AE Init Cells Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Init Cells") { } } }
}
page 69977 "AE Insert List"
{
    PageType = List; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
page 69978 "AE RO Insert Card"
{
    PageType = Card; SourceTable = "AE Row"; Editable = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { field(Code; Rec.Code) { } field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
page 69979 "AE Source Host"
{
    PageType = Card; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Cells; "AE Cells") { } } }
}
page 69980 "AE Linked Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Cells") { SubPageLink = Code = const('A'); } } }
}
page 69981 "AE Grouped Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { group(G) { part(Cells; "AE Cells") { } } } }
}
page 69982 "AE Insert Cells"
{
    PageType = ListPart; SourceTable = "AE Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } field(Cell; CellData[1]) { } } } }
    var CellData: array[3] of Decimal;
}
page 69983 "AE Insert Cells Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { part(Cells; "AE Insert Cells") { } } }
}
page 69984 "AE FactBox Host"
{
    PageType = Card; ApplicationArea = All; UsageCategory = None;
    layout { area(FactBoxes) { part(Cells; "AE Cells") { } } }
}
codeunit 69965 C
{
    procedure EmptyList(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.DeleteAll();
        P.OpenEdit();
        exit(Format(P.Cell.Editable()));
    end;
    procedure EmptyPart(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert Cells Host";
    begin
        R.DeleteAll();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure NewLine(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.New();
        exit(Format(P.Cell.Editable()));
    end;
    procedure NewThenNextOntoNewLine(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.New();
        P.First();
        P.Last();
        P.Next();
        exit(Format(P.Cell.Editable()));
    end;
    procedure NewThenFilterLeavesNoRow(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.New();
        P.Filter.SetFilter(Code, 'Z');
        exit(Format(P.Cell.Editable()));
    end;
    procedure PartNewThenNextOntoNewLine(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert Cells Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.Cells.New();
        P.Cells.First();
        P.Cells.Last();
        P.Cells.Next();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure EmptyFilterLanding(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.DeleteAll();
        P.OpenEdit();
        P.Filter.SetFilter(Code, 'Z');
        exit(Format(P.Cell.Editable()));
    end;
    procedure EmptiedAfterNextLanding(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.Last();
        P.Next();
        R.DeleteAll();
        exit(Format(P.Cell.Editable()));
    end;
    procedure FactBoxHost(): Text
    var R: Record "AE Row"; P: TestPage "AE FactBox Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure InitPart(): Text
    var R: Record "AE Row"; P: TestPage "AE Init Cells Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure FilterLeavesNoRow(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.Filter.SetFilter(Code, 'Z');
        exit(Format(P.Cell.Editable()));
    end;
    procedure NextOntoNewLine(): Text
    var R: Record "AE Row"; P: TestPage "AE Insert List";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        P.Last();
        P.Next();
        exit(Format(P.Cell.Editable()));
    end;
    procedure ReadOnlyOpenNew(): Text
    var P: TestPage "AE RO Insert Card";
    begin
        P.OpenNew();
        exit(Format(P.Cell.Editable()));
    end;
    procedure SourceHost(): Text
    var R: Record "AE Row"; P: TestPage "AE Source Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure LinkedHost(): Text
    var R: Record "AE Row"; P: TestPage "AE Linked Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure GroupedHost(): Text
    var R: Record "AE Row"; P: TestPage "AE Grouped Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure ShownHost(): Text
    var R: Record "AE Row"; P: TestPage "AE Shown Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure InitCard(): Text
    var P: TestPage "AE Init Card";
    begin
        P.OpenEdit();
        exit(Format(P.Cell.Editable()));
    end;
    procedure CurrentCard(): Text
    var R: Record "AE Row"; P: TestPage "AE Current Card";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cell.Editable()));
    end;
    procedure ActionCard(): Text
    var P: TestPage "AE Action Card";
    begin
        P.OpenEdit();
        P.Lock.Invoke();
        exit(Format(P.Cell.Editable()));
    end;
    procedure ExtendedPart(): Text
    var R: Record "AE Row"; P: TestPage "AE Ext Cells Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenEdit();
        exit(Format(P.Cells.Cell.Editable()));
    end;
    procedure ExtendedHost(): Text
    var R: Record "AE Row"; P: TestPage "AE Ext Host";
    begin
        R.Code := 'A'; R.Insert();
        P.OpenView();
        exit(Format(P.Cells.Cell.Editable()));
    end;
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

#[test]
fn an_element_on_a_page_whose_on_init_set_editable_is_refused() {
    assert!(refusal("InitCard").contains("element of a page array"));
}

#[test]
fn an_element_on_a_page_whose_on_after_get_curr_record_set_editable_is_refused() {
    assert!(refusal("CurrentCard").contains("element of a page array"));
}

#[test]
fn an_element_on_a_page_whose_action_set_editable_is_refused() {
    assert!(refusal("ActionCard").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_a_page_extension_extends_is_refused() {
    assert!(refusal("ExtendedPart").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_whose_host_a_page_extension_extends_is_refused() {
    assert!(refusal("ExtendedHost").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_whose_control_says_visible_true_is_refused() {
    assert!(refusal("ShownHost").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_whose_on_init_set_editable_is_refused() {
    assert!(refusal("InitPart").contains("element of a page array"));
}

#[test]
fn an_element_on_a_new_line_reached_by_next_is_refused() {
    assert!(refusal("NextOntoNewLine").contains("element of a page array"));
}

/// OpenNew of a Card that says `Editable = false` opens as OpenView does (corpus PR 2208 `OpenNew_RoCard_Empty`, PR 2212
/// `OpenNew_RoTrigCard_TwoRows` next to `OpenView_RoTrigCard_TwoRows`), so the element reads No as under OpenView of a
/// read-only Card (PR 2144 `OpenView_ReadOnlyCardHost_OwnCells`).
#[test]
fn an_element_on_open_new_of_a_read_only_card_reads_as_open_view() {
    assert_eq!(text(run_in(SRC, "C", "ReadOnlyOpenNew")), "No");
}

#[test]
fn an_element_on_a_part_of_a_host_with_a_source_table_is_refused() {
    assert!(refusal("SourceHost").contains("element of a page array"));
}

#[test]
fn an_element_on_a_linked_part_is_refused() {
    assert!(refusal("LinkedHost").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_inside_a_group_is_refused() {
    assert!(refusal("GroupedHost").contains("element of a page array"));
}

#[test]
fn an_element_on_a_new_line_a_filter_left_is_refused() {
    assert!(refusal("FilterLeavesNoRow").contains("element of a page array"));
}

#[test]
fn an_element_on_the_new_line_an_empty_list_opens_on_reads_as_its_plain_twin() {
    assert_eq!(text(run_in(SRC, "C", "EmptyList")), "Yes");
}

#[test]
fn an_element_on_the_new_line_an_empty_part_opens_on_reads_as_its_plain_twin() {
    assert_eq!(text(run_in(SRC, "C", "EmptyPart")), "Yes");
}

#[test]
fn an_element_on_the_line_new_started_reads_as_its_plain_twin() {
    assert_eq!(text(run_in(SRC, "C", "NewLine")), "Yes");
}

#[test]
fn an_element_on_a_new_line_reached_by_next_after_new_is_refused() {
    assert!(refusal("NewThenNextOntoNewLine").contains("element of a page array"));
}

#[test]
fn an_element_on_a_new_line_a_filter_left_after_new_is_refused() {
    assert!(refusal("NewThenFilterLeavesNoRow").contains("element of a page array"));
}

#[test]
fn an_element_on_a_part_new_line_reached_by_next_after_new_is_refused() {
    assert!(refusal("PartNewThenNextOntoNewLine").contains("element of a page array"));
}

#[test]
fn an_element_on_the_new_line_a_filter_left_over_an_empty_table_is_refused() {
    assert!(refusal("EmptyFilterLanding").contains("element of a page array"));
}

#[test]
fn an_element_on_a_new_line_reached_by_next_then_emptied_is_refused() {
    assert!(refusal("EmptiedAfterNextLanding").contains("element of a page array"));
}

#[test]
fn an_element_on_a_factbox_part_is_refused() {
    assert!(refusal("FactBoxHost").contains("element of a page array"));
}

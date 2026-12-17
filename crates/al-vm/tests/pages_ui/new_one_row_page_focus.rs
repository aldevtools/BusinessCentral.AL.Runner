//! A TestPage New() on a page that shows one row (pages/new_row_focus.rs): the focused control stands in the new row, so a
//! SetValue on another control outside the key inserts the row with that field still blank, and Close saves the value. A List
//! keeps the focus on the old row and inserts only at Close. Corpus PR 2241 (testpage/new-setvalue-insert, codeunit
//! "NSI Tests", not pinned yet; assumption new-row-focus-stays-in-row) measures both on BC 27.5, 28.5 and 29.0.

const SRC: &str = r#"
table 52822 "NRF Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Code2; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 52823 "NRF Card" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
page 52826 "NRF Card Name First" { PageType = Card; SourceTable = "NRF Host";
    layout { area(Content) { group(G) { field(Name; Rec.Name) { } field("No."; Rec."No.") { } field(Code2; Rec.Code2) { } } } } }
page 52824 "NRF List" { PageType = List; SourceTable = "NRF Host";
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { } field(Name; Rec.Name) { } field(Code2; Rec.Code2) { } } } } }
codeunit 52825 C
{
    procedure Rows(): Text
    var H: Record "NRF Host"; R: Text;
    begin
        if H.FindSet() then repeat R += '[' + H."No." + '|' + H.Name + '|' + H.Code2 + ']'; until H.Next() = 0;
        exit(Format(H.Count()) + R);
    end;
    procedure CardNew(): Text
    var P: TestPage "NRF Card"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure CardSameControlBeforeNew(): Text
    var P: TestPage "NRF Card"; H: Record "NRF Host"; s: Text;
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenEdit();
        P.Name.SetValue('E');
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure CardNameFirst(): Text
    var P: TestPage "NRF Card Name First"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Code2.SetValue('C1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
    procedure ListNew(): Text
    var P: TestPage "NRF List"; s: Text;
    begin
        P.OpenNew();
        P.New();
        P.Name.SetValue('N1');
        s := Rows();
        P.Close();
        exit(s + ' ' + Rows());
    end;
}
"#;

/// Corpus PR 2241, "NSI Tests"/Card_NoPart_OpenNew_New: inserted at the SetValue with the name blank, saved at Close.
#[test]
fn a_set_value_after_new_on_a_card_inserts_the_row_with_the_field_blank() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardNew")),
        "1[||] 1[|N1|]"
    );
}

/// Corpus PR 2241, "NSI Tests"/Card_NoPart_OpenEdit_HostRow_NameThenNew: the control focused before New() is the one typed into, so no
/// focus change inserts the row; Close does.
#[test]
fn a_set_value_on_the_control_focused_before_new_inserts_at_close() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardSameControlBeforeNew")),
        "1[H1|E|] 2[|N1|][H1|E|]"
    );
}

/// Corpus PR 2241, "NSI Tests"/List_OpenNew_New, and corpus:"TPBK Tests"
/// List_NewRow_FocusStaysOnTheOldRowUntilTwoControlsOfTheNewRowTakeIt: a List keeps the focus on the old row.
#[test]
fn a_set_value_after_new_on_a_list_inserts_at_close() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "ListNew")), "0 1[|N1|]");
}

/// Every cell of corpus PR 2241 has the key's control first; on a page whose first field control is another one, where the
/// focus stands after New() is not measured, so main's rule holds (the focus stays on the old row; Close inserts).
#[test]
fn a_page_whose_first_field_is_not_the_key_keeps_the_focus_on_the_old_row() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "CardNameFirst")),
        "0 1[||C1]"
    );
}

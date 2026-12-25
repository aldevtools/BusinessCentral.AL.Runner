//! al-runner pull request 11445: a List host without the line for a new row, whose part holds an entry longer than its field.
//! `Next()` on the last row answers No and leaves the entry, which `Close()` raises. The corpus probe (corpus pull request
//! 2633, "LT OVN Last Row Tests") holds these cells; delete this file when it is pinned.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50200 "H" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50201 "L"
{
    fields { field(1; Doc; Code[10]) { } field(2; LineNo; Integer) { } field(3; T; Text[2]) { } }
    keys { key(PK; Doc, LineNo) { Clustered = true; } }
}
page 50200 "Lines"
{
    PageType = ListPart; SourceTable = "L"; ApplicationArea = All;
    layout { area(Content) { repeater(G) { field(LineNo; Rec.LineNo) { } field(T; Rec.T) { } } } }
}
page 50201 "No Insert"
{
    PageType = List; SourceTable = "H"; ApplicationArea = All; InsertAllowed = false;
    layout { area(Content) {
        repeater(G) { field("No."; Rec."No.") { } }
        part(Lines; "Lines") { SubPageLink = Doc = field("No."); }
    } }
}
page 50202 "Read Only Rows"
{
    PageType = List; SourceTable = "H"; ApplicationArea = All;
    layout { area(Content) {
        repeater(G) { Editable = false; field("No."; Rec."No.") { } }
        part(Lines; "Lines") { SubPageLink = Doc = field("No."); }
    } }
}
codeunit 50300 "T"
{
    Subtype = Test;

    local procedure Rows()
    var
        H: Record "H";
    begin
        H."No." := 'H1';
        H.Insert();
        H."No." := 'H2';
        H.Insert();
    end;

    [Test]
    procedure NoInsert()
    var
        P: TestPage "No Insert";
    begin
        Rows();
        P.OpenEdit();
        P.GoToKey('H2');
        P.Lines.T.SetValue('abcd');
        if P.Next() then
            Error('Next answered Yes');
        asserterror P.Close();
        if GetLastErrorCode() <> 'TestWrapped' then
            Error('Close raised %1', GetLastErrorText());
    end;

    [Test]
    procedure ReadOnlyRows()
    var
        P: TestPage "Read Only Rows";
    begin
        Rows();
        P.OpenEdit();
        P.GoToKey('H2');
        P.Lines.T.SetValue('abcd');
        if P.Next() then
            Error('Next answered Yes');
        asserterror P.Close();
        if GetLastErrorCode() <> 'TestWrapped' then
            Error('Close raised %1', GetLastErrorText());
    end;
}
"#;

#[test]
fn next_on_the_last_row_without_a_new_line_keeps_the_part_entry() {
    let l = al_testkit::compile_apps(vec![al_testkit::app(SRC)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("the codeunit");
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        None,
        al_testrun::host::RunClock::begin(),
    );
    assert_eq!(outcomes.len(), 2);
    let bad: Vec<_> = outcomes.into_iter().filter(|(_, o)| *o != Outcome::Pass).collect();
    assert!(bad.is_empty(), "{bad:#?}");
}

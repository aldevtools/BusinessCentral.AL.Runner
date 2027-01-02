//! A lookup page over an empty view of a table with a key filter in filter group 1, in a session where an earlier call on
//! another table ran only through the assumption `group-one-filter-forms-other-variable` (a login subscriber of the corpus
//! makes such a call before every test). The open answers as in any other session
//! (corpus:"ELK Empty Lookup Tests"/RunModal0_Empty_PkFg1, corpus:"GRL Global Filter Tests"/PageVar_Hidden_KeyFg1_Plain_TpCancel).

use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 50100 "FGL Key"
{
    LookupPageId = "FGL Keys";
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50101 "FGL Other"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50100 "FGL Keys"
{
    PageType = List;
    SourceTable = "FGL Key";
    Editable = false;
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } } } }
}

codeunit 50100 T
{
    Subtype = Test;

    trigger OnRun()
    var
        Setter: Record "FGL Other";
        Reader: Record "FGL Other";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange(Kind, 1);
        if Reader.FindFirst() then;
        Setter.SetRange(Kind);
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure EmptyTable()
    begin
        Lookup(false);
    end;

    [Test]
    [HandlerFunctions('Cancel')]
    procedure HiddenRow()
    begin
        Lookup(true);
    end;

    local procedure Lookup(WithRow: Boolean)
    var
        R: Record "FGL Key";
        Shown: Record "FGL Key";
        Keys: Page "FGL Keys";
    begin
        if WithRow then begin
            R."No." := 'ORD-A';
            R.Insert();
            R.Init();
            R."No." := '';
        end;
        R.FilterGroup(1);
        R.SetRange("No.", 'ORD-X');
        R.FilterGroup(0);
        Keys.SetTableView(R);
        Keys.LookupMode(true);
        Keys.RunModal();
        Keys.GetRecord(Shown);
        R.FilterGroup(1);
        R.SetRange("No.");
        if Shown."No." <> 'ORD-X' then
            Error('GetRecord gave [%1]', Shown."No.");
    end;

    [ModalPageHandler]
    procedure Cancel(var P: TestPage "FGL Keys")
    begin
        P.Cancel().Invoke();
    end;
}
"#;

#[test]
fn a_lookup_over_an_empty_view_takes_its_key_from_group_1_after_an_assumption_call() {
    let o = al_testkit::outcomes_and_marks_in(SRC, "T");
    assert_eq!(o.len(), 2, "{o:?}");
    for (name, outcome, _) in &o {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
    }
}

//! What al-vm pages/part_call_stores_pending.rs refuses, because no cell of corpus PR 2805 has it: a Close where the held
//! host edit and the row of a part both raise, and a save at a part call whose trigger inserts a value the SQL column cannot
//! hold. The corpus has no case for a refusal.

use al_builtins::native::Signal;

const SRC: &str = r#"
table 50870 "PSR Host"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnModify()
    var Dated: Record "PSR Dated";
    begin
        if Name = 'FAIL' then
            Error('host failed');
        if Name = 'DATE' then begin
            Dated.Day := DMY2Date(1, 1, 1700);
            Dated.Insert();
        end;
    end;
}

table 50871 "PSR Line"
{
    fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Amount; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
    trigger OnModify() begin if Amount < 0 then Error('line failed'); end;
}

table 50872 "PSR Dated"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Day; Date) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

page 50870 "PSR Lines"
{
    PageType = ListPart; SourceTable = "PSR Line";
    layout { area(Content) { repeater(R) { field(Amount; Rec.Amount) { ApplicationArea = All; } } } }
}

page 50871 "PSR Card"
{
    PageType = Card; SourceTable = "PSR Host";
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "PSR Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 50871 C
{
    local procedure OpenAndStore(var P: TestPage "PSR Card"; Name: Text)
    var Host: Record "PSR Host"; Line: Record "PSR Line";
    begin
        Host."No." := 'H1'; Host.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 10; Line.Insert();
        P.OpenEdit();
        P.Name.SetValue(Name);
        if P.Lines.First() then;
    end;

    procedure HeldHostAndPartRowRaise(LineAmount: Integer)
    var P: TestPage "PSR Card";
    begin
        OpenAndStore(P, 'N1');
        P.Name.SetValue('FAIL');
        P.Lines.Amount.SetValue(LineAmount);
        P.Close();
    end;

    procedure OnlyTheHeldHostRaises() begin HeldHostAndPartRowRaise(1); end;

    procedure BothRaise() begin HeldHostAndPartRowRaise(-1); end;

    procedure SaveInsertsAnEarlyDate()
    var P: TestPage "PSR Card";
    begin
        OpenAndStore(P, 'DATE');
    end;
}
"#;

fn refused(routine: &str) -> String {
    match al_testkit::run_in(SRC, "C", routine) {
        Err(Signal::Unsupported(u)) => format!("{u:?}"),
        other => panic!("{routine}: {other:?}"),
    }
}

/// E_Card_HeldSibling_NameFAIL has the host alone raising: Close raises its error.
#[test]
fn a_close_whose_held_host_edit_and_part_row_both_raise_is_refused() {
    let out = al_testkit::run_in(SRC, "C", "OnlyTheHeldHostRaises");
    assert!(
        matches!(&out, Err(Signal::Error(e)) if e.message.contains("host failed")),
        "{out:?}"
    );
    let reason = refused("BothRaise");
    assert!(
        reason.contains("a Close that stores a host edit and then a row of a part"),
        "{reason}"
    );
}

#[test]
fn a_save_at_a_part_call_that_inserts_a_value_its_sql_column_cannot_hold_is_refused() {
    let reason = refused("SaveInsertsAnEarlyDate");
    assert!(
        reason.contains("an Insert whose value its SQL column cannot hold"),
        "{reason}"
    );
}

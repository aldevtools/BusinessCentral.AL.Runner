//! A new host row that the first call on a part stores (al-vm pages/part_call_stores_pending.rs): the key typed again after it,
//! and a duplicate Insert of the host's OnInsert. The values are BC's, series 28, minor 5, for the cells of corpus PR 2805 that
//! each test names.

use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50870 "PNH Host"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Extra: Record "PNH Extra"; begin if "No." = 'DUP' then begin Extra.Code := 'E1'; Extra.Insert(); end; end;
}

table 50871 "PNH Line"
{
    fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Note; Text[30]) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

table 50872 "PNH Extra"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

page 50870 "PNH Lines"
{
    PageType = ListPart; SourceTable = "PNH Line"; ApplicationArea = All;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Note; Rec.Note) { } } } }
}

page 50871 "PNH Card"
{
    PageType = Card; SourceTable = "PNH Host"; ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "PNH Lines") { SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 50871 C
{
    local procedure AddLine(DocNo: Code[10]; LineNo: Integer; Note: Text)
    var Line: Record "PNH Line";
    begin
        Line."Doc No." := DocNo; Line."Line No." := LineNo; Line.Note := CopyStr(Note, 1, 30); Line.Insert();
    end;

    procedure KeyTypedAgain(): Text
    var P: TestPage "PNH Card"; Host: Record "PNH Host"; Line: Record "PNH Line"; Out: Text;
    begin
        AddLine('H8', 5, 'y'); AddLine('H9', 6, 'z');
        P.OpenNew(); P."No.".SetValue('H9');
        Out := P.Lines.Note.Value();
        P."No.".SetValue('H8');
        P.Lines.Note.SetValue('x');
        P.Close();
        Host.FindSet(); repeat Out += ' ' + Host."No."; until Host.Next() = 0;
        Line.FindSet(); repeat Out += ' ' + Line."Doc No." + '/' + Line.Note; until Line.Next() = 0;
        exit(Out);
    end;

    procedure InsertTriggerDuplicate()
    var P: TestPage "PNH Card"; Extra: Record "PNH Extra"; Line: Text;
    begin
        Extra.Code := 'E1'; Extra.Insert();
        AddLine('H1', 10, 'a');
        P.OpenNew(); P."No.".SetValue('DUP');
        Line := P.Lines.Note.Value();
        P.Close();
    end;
}
"#;

/// HeldKey_LinesSetValue: the parts stay on the key the part call stored, and the key typed again is not stored.
#[test]
fn a_key_typed_again_after_a_part_call_stored_the_new_host_is_not_stored() {
    let out = al_testkit::run_in(SRC, "C", "KeyTypedAgain").map(|v| text(Ok(v)));
    assert_eq!(out.expect("runs"), "z H9 H8/y H9/x");
}

/// D_Card_NewDup_LinesValue: the part call answers, and Close raises the error of the trigger's Insert.
#[test]
fn close_raises_the_duplicate_insert_of_a_new_host_stored_by_a_part_call() {
    let out = al_testkit::run_in(SRC, "C", "InsertTriggerDuplicate");
    let Err(Signal::Error(e)) = &out else {
        panic!("{out:?}");
    };
    assert!(
        e.message
            .starts_with("One or more errors occurred while closing the page.")
            && e.message.contains("The record in table PNH Extra already exists."),
        "{}",
        e.message
    );
}

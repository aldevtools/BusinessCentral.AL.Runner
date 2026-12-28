//! A header field's OnValidate fills a temporary Worksheet that was empty at the open and runs no `CurrPage.Update` (al-runner
//! issue 12355): the client reads the rows as with `CurrPage.Update(false)` and shows the first
//! (corpus-pr2947:"PGWR Empty AGR Tests" E_Fld_Edit_AGR_N2_First_NoUpd). More rows than a load, and a page that allows
//! inserts, keep the empty page.

const PAGE: &str = r#"
page 51505 "NU Ws"
{
    PageType = Worksheet; SourceTable = "NU Row"; SourceTableTemporary = true;
    INSERTS ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone) { trigger OnValidate() begin Fill(); end; }
            repeater(Rows) { Editable = false; field(Name; Rec.Name) { } }
        }
    }
    trigger OnAfterGetRecord() begin L.Add('R:' + Rec.Name); end;
    var L: Codeunit "NU Log"; Zone: Code[10];
    local procedure Fill() var I: Integer;
    begin
        for I := 1 to L.Rows() do begin Rec."Entry No." := I; Rec.Name := StrSubstNo('R%1', I); Rec.Insert(); end;
        if Rec.FindFirst() then;
        MARK
    end;
}
table 51504 "NU Row" { fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[50]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 51506 "NU Log"
{
    SingleInstance = true;
    var E: Text; N: Integer;
    procedure SetRows(Value: Integer) begin N := Value; end;
    procedure Rows(): Integer begin exit(N); end;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take() R: Text begin R := E; E := ''; end;
}
codeunit 51507 C
{
    local procedure Run(N: Integer): Text
    var Ws: TestPage "NU Ws"; L: Codeunit "NU Log"; s: Text;
    begin
        L.SetRows(N);
        L.Take();
        Ws.OpenEdit();
        Ws.Zone.SetValue('X');
        s := L.Take() + '|' + Ws.Name.Value();
        Ws.Close();
        exit(s);
    end;
    procedure Two(): Text begin exit(Run(2)); end;
    procedure Many(): Text begin exit(Run(21)); end;
}
"#;

fn run(inserts: bool, routine: &str) -> String {
    page(inserts, "", routine)
}

fn page(inserts: bool, mark: &str, routine: &str) -> String {
    let inserts = if inserts { "" } else { "InsertAllowed = false;" };
    al_testkit::text(al_testkit::run_in(
        &PAGE.replace("INSERTS", inserts).replace("MARK", mark),
        "C",
        routine,
    ))
}

#[test]
fn the_filled_rows_are_read_and_the_first_is_shown() {
    assert_eq!(run(false, "Two"), "R:R1;R:R2;R:R1;|R1");
}

#[test]
fn more_rows_than_a_load_or_a_page_with_inserts_keep_the_empty_page() {
    assert_eq!(run(false, "Many"), "|");
    assert_eq!(run(true, "Two"), "|");
}

#[test]
fn rows_left_under_marked_only_keep_the_empty_page() {
    assert_eq!(page(false, "Rec.Mark(true); Rec.MarkedOnly(true);", "Two"), "|");
}

#[test]
fn a_trigger_that_saves_the_record_keeps_the_empty_page() {
    assert_eq!(page(false, "CurrPage.SaveRecord();", "Two"), "|");
}

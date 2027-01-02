//! A dialog's landing that ends in an error without a cell is undone (pages/dialog_open.rs `land_blank_dialog_record`):
//! main runs no landing there.

const SRC: &str = r#"
table 69981 "DU Row" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 69982 "DU Aux" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
page 69983 "DU Dlg"
{
    PageType = StandardDialog; SourceTable = "DU Row"; ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(VarCtl; V) { }
            field(NameCtl; Rec.Name) { }
            field(OtherCtl; Other.Name) { }
        }
    }
    trigger OnOpenPage() begin V := 'open'; Other.Name := 'open'; end;
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Aux: Record "DU Aux";
        D: Text;
    begin
        V := 'new';
        Rec.Name := 'new';
        Other.Name := 'new';
        Aux."No." := 'W';
        Aux.Insert();
        D := SelectStr(9, 'a,b');
    end;
    var
        V: Text;
        Other: Record "DU Row";
}
codeunit 69984 C
{
    procedure Open(): Text
    var
        P: TestPage "DU Dlg";
        Aux: Record "DU Aux";
        R: Text;
    begin
        P.OpenEdit();
        R := P.VarCtl.Value() + '|' + P.NameCtl.Value() + '|' + P.OtherCtl.Value();
        P.Close();
        exit(R + '|' + Format(Aux.Count()));
    end;
}
"#;

#[test]
fn an_error_without_a_cell_takes_the_landing_back_and_keeps_the_row_it_wrote() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "Open")), "open||open|1");
}

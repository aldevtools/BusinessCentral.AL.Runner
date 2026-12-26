//! A page with ModifyAllowed = false over a row with a Blob no stream wrote: a SetValue of a page variable or of the value the
//! field holds is no change at a Close, a SetValue of another value and back is one (measured on BC 28.5, assumption
//! page-unwritten-blob-no-change-other-page; the cells are named at each test).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69995 "UB Row"
{
    fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } field(3; Data; Blob) { } }
    keys { key(PK; Code) { } }
}
page 69996 "UB Card"
{
    PageType = Card; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } } }
    var V: Text[30];
}
page 69997 "UB Part"
{
    PageType = ListPart; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Name; Rec.Name) { } field(V; V) { } } } }
    var V: Text[30];
}
page 69998 "UB Doc"
{
    PageType = Document; SourceTable = "UB Row"; ModifyAllowed = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Name; Rec.Name) { } field(V; V) { } part(P; "UB Part") { SubPageLink = Code = field(Code); } } }
    var V: Text[30];
}
codeunit 69999 C
{
    local procedure Seed()
    var R: Record "UB Row";
    begin
        R.Code := 'A'; R.Name := 'one'; R.Insert();
        R.Code := 'B'; R.Name := 'two'; R.Insert();
    end;

    procedure CardV(): Text begin exit(CardClose('V')); end;
    procedure CardF(): Text begin exit(CardClose('F')); end;
    procedure CardR(): Text begin exit(CardClose('R')); end;
    procedure PartV(): Text begin exit(PartClose('V')); end;
    procedure PartF(): Text begin exit(PartClose('F')); end;
    procedure PartR(): Text begin exit(PartClose('R')); end;

    local procedure CardClose(C: Text): Text
    var P: TestPage "UB Card";
    begin
        Seed();
        P.OpenEdit();
        case C of
            'V': P.V.SetValue('x');
            'F': P.Name.SetValue('one');
            'R': begin P.Name.SetValue('new'); P.Name.SetValue('one'); end;
        end;
        asserterror begin P.Close(); Error('closed'); end;
        exit(GetLastErrorText());
    end;

    local procedure PartClose(C: Text): Text
    var P: TestPage "UB Doc";
    begin
        Seed();
        P.OpenEdit();
        case C of
            'V': P.P.V.SetValue('x');
            'F': P.P.Name.SetValue('one');
            'R': begin P.P.Name.SetValue('new'); P.P.Name.SetValue('one'); end;
        end;
        asserterror begin P.Close(); Error('closed'); end;
        exit(GetLastErrorText());
    end;
}
"#;

fn close(routine: &str) -> String {
    text(run_in(SRC, "C", routine))
}

#[test]
fn a_page_variable_or_the_value_held_is_no_change_at_a_close() {
    // BC 28.5: Card_E_Close_V_E, Card_E_Close_F_E, PartDocument_E_Close_V_E, PartDocument_E_Close_F_E.
    for routine in ["CardV", "CardF", "PartV", "PartF"] {
        assert_eq!(close(routine), "closed", "{routine}");
    }
}

#[test]
fn a_value_set_back_to_the_stored_one_is_a_change_at_a_close() {
    // BC 28.5: Card_E_Close_R_E, PartDocument_E_Close_R_E.
    for routine in ["CardR", "PartR"] {
        assert_eq!(close(routine), "Page cannot be saved.", "{routine}");
    }
}

//! A Worksheet with InsertAllowed = false, opened for edit over an empty view, shows its blank record. The OnValidate of a page
//! variable field then gives the view one to four rows and leaves Rec on the first: First finds them (runner issue 11168, assumption
//! `blank-record-left-after-page-code`). Rows the test inserts itself are not found; a view the code leaves empty and five rows (not measured) keep
//! the blank record. Not in the pinned corpus yet: the probe is the open pull request the assumption entry cites.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};

const SRC: &str = r#"
table 51530 "BL Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 51531 "BL Log"
{
    SingleInstance = true;
    var E: Text; Rows: Integer;
    procedure Start(N: Integer) begin E := ''; Rows := N; end;
    procedure Add(T: Text) begin E += T + ' '; end;
    procedure Take() R: Text begin R := E; E := ''; end;
    procedure Fill(var R: Record "BL Row") var I: Integer; begin for I := 1 to Rows do begin R.Init(); R.Id := I; R.Insert(); end; end;
}
page 51532 "BL Ws"
{
    PageType = Worksheet; SourceTable = "BL Row"; InsertAllowed = false;
    layout
    {
        area(Content)
        {
            field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
            repeater(Lines) { field(Id; Rec.Id) { } }
        }
    }
    trigger OnAfterGetRecord() begin L.Add('G' + Format(Rec.Id)); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C' + Format(Rec.Id)); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N' + Format(Rec.Id)); end;
    var L: Codeunit "BL Log"; Hdr: Text[10];
}
codeunit 51533 C
{
    local procedure Run(Rows: Integer; ByTest: Boolean): Text
    var R: Record "BL Row"; L: Codeunit "BL Log"; Ws: TestPage "BL Ws"; s: Text;
    begin
        L.Start(Rows);
        Ws.OpenEdit();
        s := L.Take() + '|';
        if ByTest then L.Fill(R) else Ws.Hdr.SetValue('x');
        s += L.Take() + '|' + Format(Ws.First()) + '|' + Ws.Id.Value() + '|';
        exit(s + L.Take());
    end;
    procedure Validate3(): Text begin exit(Run(3, false)); end;
    procedure Validate5(): Text begin exit(Run(5, false)); end;
    procedure Validate0(): Text begin exit(Run(0, false)); end;
    procedure Test3(): Text begin exit(Run(3, true)); end;
}
"#;

fn run(routine: &str) -> (String, bool) {
    clear_hits();
    let s = al_testkit::text(al_testkit::run_in(SRC, "C", routine));
    (s, take_hits().contains(&Assumption::BlankRecordLeftAfterPageCode))
}

#[test]
fn a_validated_field_that_gave_three_rows_walks_them_and_first_finds_row_one() {
    let (s, assumed) = run("Validate3");
    assert_eq!(s, "N0 C0 |G1 C1 G1 C1 G2 G2 C2 G3 G3 C3 |Yes|1|");
    assert!(assumed);
}

#[test]
fn five_rows_are_not_measured_and_keep_the_blank_record() {
    assert_eq!(run("Validate5"), ("N0 C0 ||No||".to_string(), false));
}

#[test]
fn a_validated_field_that_left_the_view_empty_keeps_the_blank_record() {
    assert_eq!(run("Validate0"), ("N0 C0 ||No||".to_string(), false));
}

#[test]
fn rows_the_test_inserted_are_not_found() {
    assert_eq!(run("Test3"), ("N0 C0 ||No||".to_string(), false));
}

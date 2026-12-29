//! A header field's OnValidate fills the stored table of a Worksheet that was empty at the open and runs
//! `CurrPage.Update(false)` (al-runner issue 12411), on a page with OnAfterGetRecord only. The expected reads are those of
//! BC 28.5 in the cells each test names.

const PAGE: &str = r#"
page 51605 "SW Ws"
{
    PageType = Worksheet; SourceTable = "SW Row"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone) { trigger OnValidate() begin Fill(); end; }
            field(Other; Other) { trigger OnValidate() begin end; }
            repeater(Rows) { Editable = false; TREE field(LineNo; Rec."Line No.") { } field(Shown; Shown) { } }
        }
    }
    actions { area(Processing) { action(Nop) { trigger OnAction() begin end; } } }
    trigger OnAfterGetRecord() begin Shown := Rec."Line No." * 10; L.Add('R' + Format(Rec."Line No.")); end;
    var L: Codeunit "SW Log"; Zone: Code[10]; Other: Code[10]; Shown: Integer;
    local procedure Fill() var I: Integer;
    begin
        Rec.DeleteAll();
        for I := 101 to 105 do if I <= L.Last() then begin Rec."Line No." := I; Rec.Indent := (I - 101) mod 3; Rec.Insert(); end;
        Rec.Get(L.Stand());
        CurrPage.Update(false);
    end;
}
table 51604 "SW Row" { fields { field(1; "Line No."; Integer) { } field(2; Indent; Integer) { } } keys { key(PK; "Line No.") { } } }
codeunit 51606 "SW Log"
{
    SingleInstance = true;
    var E: Text; LastNo: Integer; StandNo: Integer;
    procedure Set(NewLast: Integer; NewStand: Integer) begin LastNo := NewLast; StandNo := NewStand; E := ''; end;
    procedure Last(): Integer begin exit(LastNo); end;
    procedure Stand(): Integer begin exit(StandNo); end;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take() R: Text begin R := E; E := ''; end;
}
codeunit 51607 C
{
    var Ws: TestPage "SW Ws"; L: Codeunit "SW Log"; Row: Record "SW Row"; Out: Text;
    local procedure Open(NewLast: Integer; NewStand: Integer)
    begin Row.DeleteAll(); L.Set(NewLast, NewStand); Ws.OpenEdit(); Ws.Zone.SetValue('X'); Note(); end;
    local procedure Note() begin Out += Ws.LineNo.Value() + '/' + Ws.Shown.Value() + '{' + L.Take() + '} '; end;
    local procedure Done(): Text begin Ws.Close(); exit(Out + 'close{' + L.Take() + '}'); end;
    procedure CloseOnLater(): Text begin Open(103, 102); exit(Done()); end;
    procedure OtherField(): Text begin Open(103, 102); Ws.Other.SetValue('X'); Note(); exit(Done()); end;
    procedure Twice(): Text begin Open(103, 101); Ws.First(); Ws.Next(); Ws.Zone.SetValue('X'); Note(); exit(Done()); end;
    procedure Tree(): Text begin Open(105, 102); Ws.Next(); Note(); exit(Done()); end;
    procedure TreeTwice(): Text begin Open(105, 101); Ws.Next(); Ws.Zone.SetValue('X'); Note(); exit(Done()); end;
    procedure Action(): Text begin Open(103, 101); Ws.Nop.Invoke(); exit(Done()); end;
    procedure Filter(): Text begin Open(103, 101); Ws.Filter.SetFilter("Line No.", '102..'); exit(Done()); end;
}
"#;

fn page(tree: bool) -> String {
    let tree = if tree {
        "ShowAsTree = true; IndentationColumn = Rec.Indent; IndentationControls = LineNo;"
    } else {
        ""
    };
    PAGE.replace("TREE", tree)
}

fn run(tree: bool, routine: &str) -> String {
    al_testkit::text(al_testkit::run_in(&page(tree), "C", routine))
}

/// Cells `Close_Get` and `Other_Get`: the client reads its row again when the server read another row last.
#[test]
fn close_and_another_header_field_read_the_row_of_the_client() {
    assert_eq!(
        run(false, "CloseOnLater"),
        "102/1020{R102;R103;R102;R101;} close{R102;}"
    );
    assert_eq!(
        run(false, "OtherField"),
        "102/1020{R102;R103;R102;R101;} 102/1020{R102;} close{}"
    );
}

/// Cell `Twice_AfterNext`: the second fill keeps the client on its row though Rec is on the first.
#[test]
fn a_second_fill_keeps_the_row_of_the_client() {
    assert_eq!(
        run(false, "Twice"),
        "101/1010{R101;R102;R103;R101;} 102/1020{R102;R102;R102;R103;R102;R101;} close{R102;}"
    );
}

/// Cells `N5_A_Get` and `Twice_N5_A` of the tree: nothing is expanded and the client stands on the first row, also with Rec on
/// a hidden row; a second fill keeps its row.
#[test]
fn a_tree_shows_its_first_row_and_keeps_the_row_at_a_second_fill() {
    assert_eq!(
        run(true, "Tree"),
        "101/1010{R102;R103;R104;R105;R102;R101;} 104/1040{} close{R104;}"
    );
    assert_eq!(
        run(true, "TreeTwice"),
        "101/1010{R101;R102;R103;R104;R105;R101;} 104/1040{R104;R104;R104;R105;R104;R103;R102;R101;} close{R104;}"
    );
}

/// The reads of an action and of a test filter after the fill are not built.
#[test]
fn an_action_or_a_filter_after_the_fill_is_refused() {
    for routine in ["Action", "Filter"] {
        let why = al_testkit::refusal(al_testkit::run_in(&page(false), "C", routine));
        assert!(
            why.contains("CurrPage.Update on a page that shows no row"),
            "{routine}: {why}"
        );
    }
}

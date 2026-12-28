//! `First()` on a part with OnFindRecord after its Provider showed no row (al-runner issue 12333): the runner would call
//! OnFindRecord and the row triggers again, BC calls nothing, so it is refused.

use super::reporter_repros_7820_7821::outcome_and_marks;

const SRC: &str = r#"
table 69831 "PF Header"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 69832 "PF Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { Clustered = true; } }
}
page 69831 "PF Card"
{
    PageType = Card;
    SourceTable = "PF Header";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "PF Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Details; "PF Details")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No.");
            }
        }
    }
}
page 69832 "PF Lines"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    ApplicationArea = All;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }
}
page 69833 "PF Details"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    ApplicationArea = All;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Wanted: Integer;
    begin
        Wanted := Rec.GetRangeMax("Line No.");
        exit(Rec.Find(Which));
    end;
}
codeunit 69834 "PF Tests"
{
    Subtype = Test;

    [Test]
    procedure FirstAfterEmpty()
    var
        Header: Record "PF Header";
        Line: Record "PF Line";
        Card: TestPage "PF Card";
    begin
        Header."No." := 'H1';
        Header.Insert();
        Header."No." := 'H2';
        Header.Insert();
        Line."Header No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Card.Details.First();
    end;
}
"#;

#[test]
fn first_after_no_provider_row_is_refused() {
    let (outcome, _) = outcome_and_marks(SRC, "PF Tests", "FirstAfterEmpty");
    let said = format!("{outcome:?}");
    assert!(
        said.contains("First() on a part with OnFindRecord after its Provider showed no row"),
        "{said}"
    );
}

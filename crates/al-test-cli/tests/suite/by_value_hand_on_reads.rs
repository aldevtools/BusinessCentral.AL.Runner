//! The row and the page route a record held when its field's OnValidate hands Rec on by value (al-runner issue 10500),
//! assumption `by-value-validate-hand-on` (corpus PR 2060 at c8127ce14, record/filters/ByValueHandOnView.al, open:
//! `A_Validate_HopRead_*` :4394-5168 and `A_Validate_HopPage_*` :3897-4374). A read or a page route no cell of that probe measures
//! runs through `by-value-record-copy`, with the result Business Central of the 27 and 28 series showed.
//!
//! A test name that ends in `_Refused` or `_KeepsMain` is older than the measurement. The expected value is what counts.

use crate::record_copy_reports::{PASS, check, run};

const SRC: &str = r##"
table 50310 "HR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Status; Integer) { }
        field(3; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    local procedure Check(Row: Record "HR Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

page 50311 "HR List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HR Row";
    SourceTableView = where(Status = const(0));
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 50313 "HR Card View"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HR Row";
    SourceTableView = where(Status = const(0));
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } } } }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

codeunit 50312 "HR Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HR Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
    end;

    local procedure Filtered(var R: Record "HR Row")
    begin
        Seed();
        R.SetRange(Status, 0);
    end;

    [Test]
    procedure FindLast_Runs()
    var
        R: Record "HR Row";
    begin
        Filtered(R);
        R.FindLast();
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure FindGreater_Runs()
    var
        R: Record "HR Row";
    begin
        Filtered(R);
        R.Id := 1;
        R.Find('>');
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure FindEqual_Refused()
    var
        R: Record "HR Row";
    begin
        Filtered(R);
        R.Id := 1;
        R.Find('=');
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure NextByTwo_Refused()
    var
        R: Record "HR Row";
    begin
        Filtered(R);
        R.FindFirst();
        R.Next(2);
        R.Validate(Code, 'X');
    end;

    [Test]
    procedure TransferFields_Refused()
    var
        R: Record "HR Row";
        O: Record "HR Row";
    begin
        Filtered(R);
        O.Id := 2;
        R.TransferFields(O);
        R.Validate(Code, 'X');
    end;

    // A_Validate_HopPage_CardSourceTableView_OpenNewIdTyped :3963: BC counts the typed row, the runtime does not yet (the page's
    // Rec n=3 against 2, the copy n=5 against 4). This test asserts no count, so it passes, flagged by
    // `by-value-record-copy`.
    [Test]
    procedure PageOpenNew_KeyTyped_WithSourceTableView_Refused()
    var
        P: TestPage "HR Card View";
    begin
        Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageOpenEdit_ViewNotTheCells_Refused()
    var
        P: TestPage "HR List";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageOpenEdit_FilterOnThePage_Refused()
    var
        P: TestPage "HR List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter(Id, '2');
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure PageOpenEdit_Previous_Refused()
    var
        P: TestPage "HR List";
    begin
        Seed();
        P.OpenEdit();
        P.Last();
        P.Previous();
        P.ValidateCode.Invoke();
    end;
}
"##;

#[test]
fn by_value_validate_serves_only_the_measured_reads_and_page_routes() {
    let o = run(SRC, "HR Test");
    let want = [
        ("FindLast_Runs", PASS, true),
        ("FindGreater_Runs", PASS, true),
        ("FindEqual_Refused", PASS, true),
        ("NextByTwo_Refused", PASS, true),
        ("TransferFields_Refused", PASS, true),
        ("PageOpenNew_KeyTyped_WithSourceTableView_Refused", PASS, true),
        ("PageOpenEdit_ViewNotTheCells_Refused", PASS, true),
        ("PageOpenEdit_FilterOnThePage_Refused", PASS, true),
        ("PageOpenEdit_Previous_Refused", PASS, true),
    ];
    check(&o, &want);
}

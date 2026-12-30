//! A header control's filter with `CurrPage.Update` while a List stands on the row it opened on (al-runner issue 6924,
//! assumption `list-filter-refresh-opened-row`): the shapes without a cell keep the answer the page gave before the rule.

use crate::record_copy_reports::{PASS, check, run};

const SOURCE: &str = r#"
table 50120 "OF Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50121 "OF Rows"
{
    PageType = List;
    SourceTable = "OF Row";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    case Sel of
                        1:
                            Rec.SetRange(Batch, 1);
                        3:
                            Rec.SetRange(Batch, 3);
                        4:
                            Rec.SetRange(Batch, 3, 4);
                        5:
                            Rec.SetRange(Batch, 0, 1);
                    end;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, 1);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Sel: Integer;
}

codeunit 50122 "OF Tests"
{
    Subtype = Test;

    local procedure Open(var P: TestPage "OF Rows")
    var
        Row: Record "OF Row";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            Row."No." := I;
            Row.Batch := 1;
            if I > 2 then
                Row.Batch := 3;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        if P.NoCtl.Value() <> '1' then
            Error('opened on %1', P.NoCtl.Value());
    end;

    local procedure Stands(var P: TestPage "OF Rows"; No: Text)
    begin
        if P.NoCtl.Value() <> No then
            Error('row %1', P.NoCtl.Value());
    end;

    [Test]
    procedure RowDropped()
    var
        P: TestPage "OF Rows";
    begin
        Open(P);
        P.SelCtl.SetValue(3);
        Stands(P, '3');
    end;

    [Test]
    procedure SameViewThenDropped()
    var
        P: TestPage "OF Rows";
    begin
        Open(P);
        P.SelCtl.SetValue(1);
        P.SelCtl.SetValue(3);
        Stands(P, '3');
    end;

    [Test]
    procedure TwoEndsDropped()
    var
        P: TestPage "OF Rows";
    begin
        Open(P);
        P.SelCtl.SetValue(4);
    end;

    [Test]
    procedure TwoEndsKept()
    var
        P: TestPage "OF Rows";
    begin
        Open(P);
        P.SelCtl.SetValue(5);
        Stands(P, '1');
    end;

    [Test]
    procedure SecondFilterAfterAMove()
    var
        P: TestPage "OF Rows";
    begin
        Open(P);
        P.SelCtl.SetValue(3);
        P.SelCtl.SetValue(1);
    end;
}
"#;

const REFUSED: &str = "CurrPage.Update on a";

#[test]
fn the_measured_filters_move_the_opened_row() {
    check(
        &run(SOURCE, "OF Tests"),
        &[("RowDropped", PASS, true), ("SameViewThenDropped", PASS, true)],
    );
}

/// A range with two ends and a second filter after a move have no cell. A dropped row is refused and a kept row answers
/// unflagged, as without the rule.
#[test]
fn unmeasured_filters_keep_the_answer_without_the_rule() {
    check(
        &run(SOURCE, "OF Tests"),
        &[
            ("TwoEndsDropped", REFUSED, false),
            ("TwoEndsKept", PASS, false),
            ("SecondFilterAfterAMove", REFUSED, true),
        ],
    );
}

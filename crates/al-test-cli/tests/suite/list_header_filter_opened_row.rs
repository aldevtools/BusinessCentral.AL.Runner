//! A header control's filter with `CurrPage.Update` while a List stands on the row it opened on (al-runner issue 6924,
//! assumption `list-filter-refresh-opened-row`): the measured filters follow the row rule, and a shape without a cell keeps
//! the answer the page gave before it.

use crate::record_copy_reports::{PASS, check, run};

const SOURCE: &str = r#"
table 50120 "OF Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
        field(3; Note; Integer) { }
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
                        2:
                            Rec.SetFilter(Batch, '1|3');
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

    actions
    {
        area(Processing)
        {
            action(ModRow)
            {
                trigger OnAction()
                begin
                    Rec.Note := 1;
                    Rec.Modify();
                end;
            }
            action(Refilter)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Batch, 1);
                    CurrPage.Update(false);
                end;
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
    begin
        OpenWith(P, 4);
    end;

    local procedure OpenWith(var P: TestPage "OF Rows"; Count: Integer)
    var
        Row: Record "OF Row";
        I: Integer;
    begin
        for I := 1 to Count do begin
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

    local procedure KeptThenAction(Count: Integer; Modify: Boolean)
    var
        P: TestPage "OF Rows";
    begin
        OpenWith(P, Count);
        P.SelCtl.SetValue(2);
        Stands(P, '1');
        if Modify then
            P.ModRow.Invoke()
        else
            P.Refilter.Invoke();
        Stands(P, '1');
    end;

    [Test]
    procedure ModifyAfterKept3()
    begin
        KeptThenAction(3, true);
    end;

    [Test]
    procedure ModifyAfterKept41()
    begin
        KeptThenAction(41, true);
    end;

    [Test]
    procedure RefilterAfterKept3()
    begin
        KeptThenAction(3, false);
    end;

    [Test]
    procedure RefilterAfterKept41()
    begin
        KeptThenAction(41, false);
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
        Stands(P, '3');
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
        Stands(P, '3');
        P.SelCtl.SetValue(1);
        Stands(P, '2');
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

/// A range with two ends, dropped or kept, and a second filter after a move follow the row rule, as measured with this
/// source (corpus PR 3115, `LTORSTests.Codeunit.al`): corpus-pr3115:"LT ORS Tests". The second filter has no next row, so
/// it takes the one before the row the page stands on. A kept row is marked too: BC loads the rows again at the Update.
#[test]
fn two_ended_ranges_and_a_second_filter_after_a_move_follow_the_row_rule() {
    check(
        &run(SOURCE, "OF Tests"),
        &[
            ("TwoEndsDropped", PASS, true),
            ("TwoEndsKept", PASS, true),
            ("SecondFilterAfterAMove", PASS, true),
        ],
    );
}

/// An action on the row the filter kept answers (corpus-pr3099:"LT ORP Tests"): an earlier head of the rule refused it.
#[test]
fn an_action_on_the_kept_row_answers() {
    check(
        &run(SOURCE, "OF Tests"),
        &[
            ("ModifyAfterKept3", PASS, true),
            ("ModifyAfterKept41", PASS, true),
            ("RefilterAfterKept3", PASS, true),
            ("RefilterAfterKept41", PASS, true),
        ],
    );
}

/// `CurrPage.Editable(false)` in OnOpenPage: the dropped row follows the row rule, to the next row (BC 28 series, the
/// cell `E3.2.N` of corpus PR 3115; the corpus pins the same call on a view without rows).
#[test]
fn a_page_made_read_only_on_open_follows_the_row_rule() {
    let changed = SOURCE.replace(
        "        Rec.SetRange(Batch, 1);\n    end;\n\n    trigger OnNewRecord",
        "        Rec.SetRange(Batch, 1);\n        CurrPage.Editable(false);\n    end;\n\n    trigger OnNewRecord",
    );
    assert_ne!(SOURCE, changed);
    check(&run(&changed, "OF Tests"), &[("RowDropped", PASS, true)]);
}

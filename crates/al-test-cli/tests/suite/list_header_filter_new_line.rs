//! The steps after a header control's filter on the new-row line of a List that opened on an empty view (al-runner
//! issue 11888, assumption `list-header-filter-new-line`): which of them carry the id, and what a step without a rule reads.

use crate::record_copy_reports::{PASS, check, run};

const SRC: &str = r#"
table 50100 "HF Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50100 "HF Rows"
{
    PageType = List;
    SourceTable = "HF Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    FilterRows();
                    CurrPage.Update(false);
                end;
            }
            field(PlainCtl; Plain) { }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        FilterRows();
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        BatchFilter: Integer;
        Plain: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

codeunit 50100 "HF Tests"
{
    Subtype = Test;

    local procedure Rows()
    var
        Row: Record "HF Row";
    begin
        Row."No." := 'B1';
        Row.Batch := 3;
        Row.Insert();
        Row."No." := 'B2';
        Row.Insert();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure FilterAlone()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Same('', P.NoCtl.Value());
    end;

    [Test]
    procedure PlainSetValueBelowRows()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.PlainCtl.SetValue(7);
        Same('', P.NoCtl.Value());
    end;

    [Test]
    procedure PlainSetValueOnAViewWithoutRows()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(9);
        P.PlainCtl.SetValue(7);
        Same('', P.NoCtl.Value());
    end;

    // The typed key and the same filter again: the refresh from the typed line has no rule, so the page answers as
    // without the assumption, on the row B1, which took no key.
    [Test]
    procedure TypedKeyThenTheSameFilter()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoCtl.SetValue('Y1');
        P.BatchCtl.SetValue(3);
        Same('B1', P.NoCtl.Value());
    end;

    // The same with a field outside the key: the row B1 shows what was typed, and nothing is stored.
    [Test]
    procedure TypedFieldThenTheSameFilter()
    var
        P: TestPage "HF Rows";
        Row: Record "HF Row";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.BatchCtl.SetValue(3);
        Same('B1', P.NoCtl.Value());
        Same('zz', P.NoteCtl.Value());
        P.Close();
        Row.Get('B1');
        Same('', Row.Note);
        Same('2', Format(Row.Count()));
    end;
}
"#;

#[test]
fn a_set_value_without_a_refresh_below_rows_carries_the_id() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("FilterAlone", PASS, false),
            ("PlainSetValueBelowRows", PASS, true),
            ("PlainSetValueOnAViewWithoutRows", PASS, false),
        ],
    );
}

#[test]
fn a_typed_line_and_a_filter_again_answer_as_on_the_row() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("TypedKeyThenTheSameFilter", PASS, true),
            ("TypedFieldThenTheSameFilter", PASS, true),
        ],
    );
}

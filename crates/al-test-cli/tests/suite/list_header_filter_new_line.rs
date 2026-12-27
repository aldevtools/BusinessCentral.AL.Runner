//! The steps after a header control's filter on the new-row line of a List that opened on an empty view (al-runner
//! issue 11888, assumption `list-header-filter-new-line`): which of them carry the id, and what a step without a rule reads.

use crate::record_copy_reports::{PASS, check, run};

const SRC: &str = r#"
table 50101 "HF Key Row"
{
    fields
    {
        field(1; "No."; Code[20]) { NotBlank = true; }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50101 "HF Key Rows"
{
    PageType = List;
    SourceTable = "HF Key Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
            action(AddTwo)
            {
                trigger OnAction()
                var
                    Row: Record "HF Key Row";
                begin
                    Row.Batch := 9;
                    Row."No." := 'K1';
                    Row.Insert();
                    Row."No." := 'K2';
                    Row.Insert();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

table 50100 "HF Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Extra; Text[30]) { }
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
                    if Plain = 3 then
                        Rec.Note := 'code';
                    if Plain in [1, 3] then
                        CurrPage.SaveRecord();
                    CurrPage.Update(Plain = 2);
                end;
            }
            field(PlainCtl; Plain) { }
            field(ReadCtl; Plain)
            {
                trigger OnValidate()
                begin
                    SeeRow();
                end;
            }
            field(SeenCtl; Seen) { }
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
        Seen: Text;

    local procedure SeeRow()
    begin
        Seen := 'saw ' + Rec."No.";
    end;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 50120 "HF Assign Rows"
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
                    Rec.FilterGroup(2);
                    Rec.SetRange(Batch, BatchFilter);
                    Rec.FilterGroup(0);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetNote)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                end;
            }
            action(IntoView)
            {
                trigger OnAction()
                begin
                    Rec.Batch := 3;
                end;
            }
            action(SaveThenUpdate)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                end;
            }
            action(SaveThenSet)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

page 50121 "HF Assign New Rows"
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
                    Rec.FilterGroup(2);
                    Rec.SetRange(Batch, BatchFilter);
                    Rec.FilterGroup(0);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetNote)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                end;
            }
            action(IntoView)
            {
                trigger OnAction()
                begin
                    Rec.Batch := 3;
                end;
            }
            action(SaveThenUpdate)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                end;
            }
            action(SaveThenSet)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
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
}

page 50122 "HF Assign Insert Rows"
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
                    Rec.FilterGroup(2);
                    Rec.SetRange(Batch, BatchFilter);
                    Rec.FilterGroup(0);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetNote)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                end;
            }
            action(IntoView)
            {
                trigger OnAction()
                begin
                    Rec.Batch := 3;
                end;
            }
            action(SaveThenUpdate)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                end;
            }
            action(SaveThenSet)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'x';
                    CurrPage.SaveRecord();
                    Rec.Note := 'y';
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(true);
    end;

    var
        BatchFilter: Integer;
}

page 50102 "HF Desc Rows"
{
    PageType = List;
    SourceTable = "HF Row";
    SourceTableView = sorting("No.") order(descending);
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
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
}

page 50109 "HF Quiet Rows"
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
                    Rec.SetRange(Batch, BatchFilter);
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
        Rec.SetRange(Batch, BatchFilter);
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
}

page 50103 "HF Seen Rows"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            field(MoveCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Rec.FindLast();
                end;
            }
            field(MoveUpdCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Rec.FindLast();
                    CurrPage.Update(false);
                end;
            }
            field(LoadCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Answer := Format(Rec.LoadFields(Note));
                end;
            }
            field(NoteFilterCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Rec.SetFilter(Note, '<>x');
                end;
            }
            field(DirtyCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Answer := Format(Rec.IsDirty());
                end;
            }
            field(AnswerCtl; Answer) { }
            field(SeenCtl; Seen) { }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Seen := Rec."No." + '/' + xRec."No.";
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
        Seen: Text;
        Answer: Text;
}

page 50104 "HF Trigger Rows"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            field(ExtraCtl; Plain)
            {
                trigger OnValidate()
                begin
                    Answer := Rec.Extra;
                end;
            }
            field(AnswerCtl; Answer) { }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."No." <> '' then
            Rec.Extra := 'agcr ' + Rec."No.";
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
        Answer: Text;
}

codeunit 50101 "HF Trace"
{
    SingleInstance = true;

    var
        Log: Text;
        NewKey: Code[20];

    procedure SetKeyOfNewRow(KeyValue: Code[20])
    begin
        NewKey := KeyValue;
    end;

    procedure KeyOfNewRow(): Code[20]
    begin
        exit(NewKey);
    end;

    procedure Add(Step: Text)
    begin
        Log += Step;
    end;

    procedure Take() Taken: Text
    begin
        Taken := Log;
        Log := '';
    end;
}

page 50105 "HF Own Triggers"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines) { field(NoCtl; Rec."No.") { } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Add('W');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
}

page 50106 "HF Subscribed"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines) { field(NoCtl; Rec."No.") { } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Add('W');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
}

page 50107 "HF Extended"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines) { field(NoCtl; Rec."No.") { } }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Add('W');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
}

pageextension 50107 "HF Extended Ext" extends "HF Extended"
{
    trigger OnAfterGetRecord()
    begin
        MoreTrace.Add('x');
    end;

    var
        MoreTrace: Codeunit "HF Trace";
}

codeunit 50102 "HF Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"HF Subscribed", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnCurr(var Rec: Record "HF Row")
    var
        Trace: Codeunit "HF Trace";
    begin
        Trace.Add('s');
    end;
}

page 50110 "HF Shown Rows"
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
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
                field(NoteCtl; Rec.Note) { }
                field(ShownCtl; Shown) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."No." := Trace.KeyOfNewRow();
        Shown := '';
        Trace.Add('N;');
    end;

    trigger OnAfterGetRecord()
    begin
        Shown := 'S' + Rec."No.";
        Trace.Add('G' + Rec."No." + ';');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
        Shown: Text;
}

page 50123 "HF XRec Rows"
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
                    Rec.SetRange(Batch, BatchFilter);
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
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnAfterGetRecord()
    begin
        Trace.Add('R' + Rec."No." + '/' + xRec."No." + ';');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C' + Rec."No." + '/' + xRec."No." + ';');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Trace.Add('N/' + xRec."No." + ';');
    end;

    var
        Trace: Codeunit "HF Trace";
        BatchFilter: Integer;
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

    // A value typed on the line: from there on the page answers as without the assumption, on the row B1. A key typed into
    // that row is not taken.
    local procedure Typed(TypedKey: Text; Note: Text; Plain: Integer; Again: Integer; ExpectedNote: Text)
    var
        P: TestPage "HF Rows";
        Row: Record "HF Row";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        if Plain <> 0 then
            P.PlainCtl.SetValue(Plain);
        if TypedKey <> '' then
            P.NoCtl.SetValue(TypedKey);
        if Note <> '' then
            P.NoteCtl.SetValue(Note);
        if Again <> 0 then
            P.BatchCtl.SetValue(Again);
        Same('B1', P.NoCtl.Value());
        P.Close();
        Row.Get('B1');
        Same(ExpectedNote, Row.Note);
        Same('2', Format(Row.Count()));
    end;

    [Test]
    procedure TypedKeyThenTheSameFilter()
    begin
        Typed('Y1', '', 0, 3, '');
    end;

    [Test]
    procedure TypedFieldThenTheSameFilter()
    begin
        Typed('', 'zz', 0, 3, '');
    end;

    [Test]
    procedure TypedFieldThenClose()
    begin
        Typed('', 'zz', 0, 0, 'zz');
    end;

    [Test]
    procedure TypedFieldThenSaveRecord()
    begin
        Typed('', 'zz', 1, 3, 'zz');
    end;

    [Test]
    procedure TypedFieldThenUpdateTrue()
    begin
        Typed('', 'zz', 2, 3, 'zz');
    end;

    [Test]
    procedure TypedKeyThenSaveRecord()
    begin
        Typed('Y1', '', 1, 3, '');
    end;

    [Test]
    procedure TypedKeyThenUpdateTrue()
    begin
        Typed('Y1', '', 2, 3, '');
    end;

    [Test]
    procedure FieldSetByCodeThenSaveRecord()
    begin
        Typed('', '', 3, 3, 'code');
    end;

    [Test]
    procedure TypedLineOfAViewWithoutRows()
    var
        P: TestPage "HF Rows";
        Row: Record "HF Row";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(9);
        P.NoCtl.SetValue('Y1');
        P.NoteCtl.SetValue('zz');
        P.Close();
        Row.Get('Y1');
        Same('zz', Row.Note);
        Same('0', Format(Row.Batch));
    end;

    // The OnValidate sees the blank Rec of the line, not the row B1.
    [Test]
    procedure CodeReadsTheLineThenTypedField()
    var
        P: TestPage "HF Rows";
        Row: Record "HF Row";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.ReadCtl.SetValue(7);
        P.NoteCtl.SetValue('zz');
        Same('saw', P.SeenCtl.Value().Trim());
        P.Close();
        Row.Get('B1');
        Same('zz', Row.Note);
    end;

    [Test]
    procedure NextFromTheLineBelowRows()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        if P.Next() then
            Error('moved');
    end;

    [Test]
    procedure PlainSetValueThenClose()
    var
        P: TestPage "HF Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.PlainCtl.SetValue(7);
        P.Close();
    end;

    // In a descending view the page stood on B1, the row nearest the blank Rec, not on the first row B2.
    [Test]
    procedure TypedFieldOfADescendingViewThenClose()
    var
        P: TestPage "HF Desc Rows";
        Row: Record "HF Row";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.Close();
        Row.Get('B1');
        Same('zz', Row.Note);
        Row.Get('B2');
        Same('', Row.Note);
    end;

    // An action that adds rows to a view without rows left the page on its new-row line, and a typed line is a new row there.
    [Test]
    procedure TypedLineAfterAnActionThatAddsRows()
    var
        P: TestPage "HF Key Rows";
        Row: Record "HF Key Row";
    begin
        P.OpenEdit();
        P.BatchCtl.SetValue(9);
        P.AddTwo.Invoke();
        P.NoCtl.SetValue('Y1');
        P.NoteCtl.SetValue('zz');
        P.Close();
        Row.Get('Y1');
        Same('zz', Row.Note);
        Same('3', Format(Row.Count()));
    end;

    local procedure KeyRows(var P: TestPage "HF Key Rows")
    var
        Row: Record "HF Key Row";
    begin
        Row."No." := 'B1';
        Row.Batch := 3;
        Row.Insert();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
    end;

    local procedure KeyRowStored()
    var
        Row: Record "HF Key Row";
    begin
        Row.Get('B1');
        Same('zz', Row.Note);
        Same('1', Format(Row.Count()));
    end;

    [Test]
    procedure NotBlankKeyTypedFieldThenClose()
    var
        P: TestPage "HF Key Rows";
    begin
        KeyRows(P);
        P.Close();
        KeyRowStored();
    end;

    [Test]
    procedure NotBlankKeyTypedFieldThenFirst()
    var
        P: TestPage "HF Key Rows";
    begin
        KeyRows(P);
        P.First();
        KeyRowStored();
    end;

    [Test]
    procedure NotBlankKeyTypedFieldThenAction()
    var
        P: TestPage "HF Key Rows";
    begin
        KeyRows(P);
        P.Nothing.Invoke();
        Same('B1', P.NoCtl.Value());
        P.Close();
        KeyRowStored();
    end;

    // OnAfterGetCurrRecord takes the xRec of the row the page stood on, also after page code moved Rec off it.
    [Test]
    procedure TypedFieldThenCodeMovesRecAndUpdates()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.MoveUpdCtl.SetValue(7);
        Same('B2/B1', P.SeenCtl.Value());
    end;

    [Test]
    procedure TypedFieldThenCodeMovesRecThenFirst()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.MoveCtl.SetValue(7);
        P.First();
        Same('B1/B1', P.SeenCtl.Value());
    end;

    // Rec keeps what OnAfterGetCurrRecord did to the row the page stands on.
    [Test]
    procedure TypedFieldThenCodeReadsTheTriggersValue()
    var
        P: TestPage "HF Trigger Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.ExtraCtl.SetValue(7);
        Same('agcr B1', P.AnswerCtl.Value());
    end;

    // Rec is the row it read: LoadFields finds it, and nothing changed a field of it.
    [Test]
    procedure TypedFieldThenCodeLoadsFields()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteCtl.SetValue('zz');
        P.LoadCtl.SetValue(7);
        Same('Yes', P.AnswerCtl.Value());
    end;

    // A filter set after the read makes Rec forget the row, as on the row itself.
    [Test]
    procedure FilterWithoutUpdateThenCodeLoadsFields()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteFilterCtl.SetValue(7);
        P.LoadCtl.SetValue(7);
        Same('No', P.AnswerCtl.Value());
    end;

    // On the line Rec answers as after New() off a row.
    [Test]
    procedure CodeOnTheLineAsksIsDirty()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.DirtyCtl.SetValue(7);
        Same('No', P.AnswerCtl.Value());
    end;

    [Test]
    procedure FilterWithoutUpdateThenCodeAsksIsDirty()
    var
        P: TestPage "HF Seen Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.NoteFilterCtl.SetValue(7);
        P.DirtyCtl.SetValue(7);
        Same('No', P.AnswerCtl.Value());
    end;

    local procedure Filtered(var P: TestPage "HF Seen Rows")
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
    end;

    [Test]
    procedure PreviousFromTheLine()
    var
        P: TestPage "HF Seen Rows";
    begin
        Filtered(P);
        P.Previous();
        Same('B2', P.NoCtl.Value());
    end;

    [Test]
    procedure LastFromTheLineThenPrevious()
    var
        P: TestPage "HF Seen Rows";
    begin
        Filtered(P);
        P.Last();
        Same('B2', P.NoCtl.Value());
        P.Previous();
        Same('B1', P.NoCtl.Value());
    end;

    [Test]
    procedure NewThenAction()
    var
        P: TestPage "HF Seen Rows";
    begin
        Filtered(P);
        P.New();
        P.Nothing.Invoke();
        Same('', P.NoCtl.Value());
        P.First();
        Same('B1', P.NoCtl.Value());
    end;

    [Test]
    procedure NewThenTypedValue()
    var
        P: TestPage "HF Seen Rows";
        Row: Record "HF Row";
        Stored: Text;
    begin
        Filtered(P);
        P.New();
        P.NoteCtl.SetValue('zz');
        P.Close();
        if Row.FindSet() then
            repeat
                Stored += Row."No." + '=' + Row.Note + ';';
            until Row.Next() = 0;
        Same('=zz;B1=;B2=;', Stored);
    end;

    // No code of this page sees the step, and the row is the one without these rules.
    [Test]
    procedure LastOfAQuietPage()
    var
        P: TestPage "HF Quiet Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.Last();
        Same('B2', P.NoCtl.Value());
    end;

    [Test]
    procedure PreviousOfAQuietPage()
    var
        P: TestPage "HF Quiet Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.Previous();
        Same('B2', P.NoCtl.Value());
    end;

    // The refresh alone, nothing after it: the page's own three triggers, then a subscriber or a page extension next to them.
    [Test]
    procedure RefreshOfOwnTriggers()
    var
        P: TestPage "HF Own Triggers";
        Trace: Codeunit "HF Trace";
    begin
        Rows();
        P.OpenEdit();
        Trace.Take();
        P.BatchCtl.SetValue(3);
        Same('RRRRCWC', Trace.Take());
        P.Close();
    end;

    [Test]
    procedure RefreshWithASubscriber()
    var
        P: TestPage "HF Subscribed";
        Trace: Codeunit "HF Trace";
    begin
        Rows();
        P.OpenEdit();
        Trace.Take();
        P.BatchCtl.SetValue(3);
        Same('RRRRCsWCs', Trace.Take());
        P.Close();
    end;

    [Test]
    procedure RefreshWithAnExtensionBody()
    var
        P: TestPage "HF Extended";
        Trace: Codeunit "HF Trace";
    begin
        Rows();
        P.OpenEdit();
        Trace.Take();
        P.BatchCtl.SetValue(3);
        Same('RxRxRxRxCWC', Trace.Take());
        P.Close();
    end;

    [Test]
    procedure PageVariableAfterFirst()
    var
        P: TestPage "HF Shown Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Same('', P.ShownCtl.Value());
        P.First();
        Same('B1', P.NoCtl.Value());
        Same('SB1', P.ShownCtl.Value());
        P.Next();
        Same('SB2', P.ShownCtl.Value());
        P.Close();
    end;

    [Test]
    procedure FillFromTheMiddle()
    var
        P: TestPage "HF Shown Rows";
        Row: Record "HF Row";
        Trace: Codeunit "HF Trace";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row."No." := 'B' + Format(I);
            Row.Batch := 4;
            Row.Insert();
        end;
        Trace.SetKeyOfNewRow('B15');
        P.OpenEdit();
        P.BatchCtl.SetValue(4);
        Same('N;N;GB2;GB3;GB2;GB1;N;', Trace.Take());
        P.First();
        Same('B1SB1', P.NoCtl.Value() + P.ShownCtl.Value());
        P.Close();
    end;

    local procedure Notes() Result: Text
    var
        Row: Record "HF Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Row."No." + '=' + Format(Row.Batch) + Row.Note + ';';
            until Row.Next() = 0;
    end;

    [Test]
    procedure AssignOnTheLineStoresARow()
    var
        P: TestPage "HF Assign Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.SetNote.Invoke();
        P.Close();
        Same('=0x;B1=3;B2=3;', Notes());
    end;

    [Test]
    procedure AssignIntoTheView()
    var
        P: TestPage "HF Assign Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.IntoView.Invoke();
        P.Close();
        Same('B1=3;B2=3;', Notes());
    end;

    [Test]
    procedure AssignWithOnNewRecord()
    var
        P: TestPage "HF Assign New Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.SetNote.Invoke();
        P.Close();
        Same('B1=3x;B2=3;', Notes());
    end;

    [Test]
    procedure AssignWithOnInsertRecord()
    var
        P: TestPage "HF Assign Insert Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.SetNote.Invoke();
        P.Close();
        Same('B1=3x;B2=3;', Notes());
    end;

    [Test]
    procedure SaveThenUpdateStoresARow()
    var
        P: TestPage "HF Assign Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.SaveThenUpdate.Invoke();
        P.Close();
        Same('=0x;B1=3;B2=3;', Notes());
    end;

    [Test]
    procedure SaveThenAssignAgain()
    var
        P: TestPage "HF Assign Rows";
    begin
        Rows();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.SaveThenSet.Invoke();
        P.Close();
        Same('?', Notes());
    end;

    [Test]
    procedure RefreshOfThreeRows()
    var
        P: TestPage "HF Own Triggers";
        Row: Record "HF Row";
    begin
        Rows();
        Row."No." := 'B3';
        Row.Batch := 3;
        Row.Insert();
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        P.Close();
    end;

    local procedure KeyRows(Batch: Integer; First: Integer; Last: Integer)
    var
        Row: Record "HF Row";
        I: Integer;
    begin
        Row.Batch := Batch;
        for I := First to Last do begin
            Row."No." := CopyStr(Format(1000 + I), 2);
            Row.Insert();
        end;
    end;

    [Test]
    procedure XRecOnTheLineAndItsRows()
    var
        Trace: Codeunit "HF Trace";
        P: TestPage "HF XRec Rows";
    begin
        KeyRows(3, 1, 4);
        KeyRows(4, 201, 203);
        P.OpenEdit();
        Trace.Take();
        P.BatchCtl.SetValue(4);
        Same('R201/;R202/201;R203/202;R201/203;R201/201;C201/;N/203;C/;', Trace.Take());
        P.BatchCtl.SetValue(3);
        Same('R001/;R002/001;R003/002;R004/003;R001/004;R001/001;C001/201;N/004;C/;', Trace.Take());
        P.Nothing.Invoke();
        Same('R/;R001/;R001/001;R002/001;R003/002;R004/003;R001/004;R001/001;C001/001;N/004;C/;', Trace.Take());
        P.Close();
    end;

    [Test]
    procedure XRecOfNewOnAViewNotLoadedToItsEnd()
    var
        Trace: Codeunit "HF Trace";
        P: TestPage "HF XRec Rows";
    begin
        KeyRows(3, 1, 45);
        P.OpenEdit();
        P.BatchCtl.SetValue(3);
        Same('001', P.NoCtl.Value());
        Trace.Take();
        P.New();
        Same('N/045;C/;', Trace.Take());
        P.Close();
    end;

    [Test]
    procedure NewThenClose()
    var
        P: TestPage "HF Seen Rows";
    begin
        Filtered(P);
        P.New();
        P.Close();
    end;
}
"#;

#[test]
fn a_step_on_the_line_carries_the_id_where_something_sees_it() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("FilterAlone", PASS, false),
            ("PlainSetValueBelowRows", PASS, true),
            ("PlainSetValueOnAViewWithoutRows", PASS, false),
            ("CodeReadsTheLineThenTypedField", PASS, true),
            ("PlainSetValueThenClose", PASS, false),
            ("NextFromTheLineBelowRows", PASS, true),
        ],
    );
}

/// The page answers as before the assumption, and takes no id for it: only a typed key carries the one of a key typed into a
/// stored row (`testpage-stored-key-setvalue`).
#[test]
fn a_typed_line_answers_as_on_the_row_and_takes_no_id() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("TypedKeyThenTheSameFilter", PASS, true),
            ("TypedFieldThenTheSameFilter", PASS, false),
            ("TypedFieldThenClose", PASS, false),
            ("TypedFieldThenSaveRecord", PASS, false),
            ("TypedFieldThenUpdateTrue", PASS, false),
            ("TypedKeyThenSaveRecord", PASS, true),
            ("TypedKeyThenUpdateTrue", PASS, true),
            ("FieldSetByCodeThenSaveRecord", PASS, false),
            ("TypedLineOfAViewWithoutRows", PASS, false),
            ("TypedLineAfterAnActionThatAddsRows", PASS, false),
        ],
    );
}

/// The triggers of the page run nothing, so no call here sees the line and the typed value takes no id.
#[test]
fn a_typed_line_of_a_descending_view_goes_to_the_row_the_page_stood_on() {
    check(
        &run(SRC, "HF Tests"),
        &[("TypedFieldOfADescendingViewThenClose", PASS, false)],
    );
}

/// The insert of a typed line with a blank NotBlank key is refused; the row before the assumption takes the value instead.
#[test]
fn a_typed_line_of_a_not_blank_key_answers_as_on_the_row() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("NotBlankKeyTypedFieldThenClose", PASS, false),
            ("NotBlankKeyTypedFieldThenFirst", PASS, false),
            ("NotBlankKeyTypedFieldThenAction", PASS, false),
        ],
    );
}

/// After the typed value the page is on the row it stood on in every way, so the xRec of the next OnAfterGetCurrRecord is too.
#[test]
fn page_code_that_moves_rec_after_a_typed_field_sees_the_xrec_of_the_row() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("TypedFieldThenCodeMovesRecAndUpdates", PASS, false),
            ("TypedFieldThenCodeMovesRecThenFirst", PASS, false),
        ],
    );
}

/// Rec is the row the page read, not only its values: the row LoadFields finds again and what IsDirty compares with.
#[test]
fn page_code_after_a_step_off_the_line_sees_rec_as_the_row_it_read() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("TypedFieldThenCodeReadsTheTriggersValue", PASS, false),
            ("TypedFieldThenCodeLoadsFields", PASS, false),
            ("FilterWithoutUpdateThenCodeLoadsFields", PASS, false),
            ("FilterWithoutUpdateThenCodeAsksIsDirty", PASS, false),
            ("CodeOnTheLineAsksIsDirty", PASS, true),
        ],
    );
}

/// The pinned pages run their own bodies only. A subscriber or an extension body next to a trigger the page declares itself
/// sees the refresh, so it takes the id although the set of trigger names is the pinned one.
#[test]
fn a_foreign_body_on_a_row_trigger_the_page_declares_takes_the_id() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("RefreshOfOwnTriggers", PASS, false),
            ("RefreshWithASubscriber", PASS, true),
            ("RefreshWithAnExtensionBody", PASS, true),
        ],
    );
}

/// Previous and Last from the line, and an action on the line New() started; a value typed on that line has no rule and
/// answers as before these rules. A page no code of which sees the step takes the id only where its row differs.
#[test]
fn moves_and_new_from_the_line_go_to_the_rows_of_the_view() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("PreviousFromTheLine", PASS, true),
            ("LastFromTheLineThenPrevious", PASS, true),
            ("NewThenAction", PASS, true),
            ("NewThenTypedValue", PASS, false),
            ("LastOfAQuietPage", PASS, false),
            ("PreviousOfAQuietPage", PASS, true),
        ],
    );
}

/// BC 28.5: Plain_3_First `B1/B/SB1` and Plain_3_FirstNext `B2/B/SB2`; NewKey_3_First `GB2;GB3;GB2;GB1;N;`, then `B1/B/SB1`.
#[test]
fn the_rows_a_fill_read_keep_what_the_page_variables_held() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("PageVariableAfterFirst", PASS, true),
            ("FillFromTheMiddle", PASS, true),
        ],
    );
}

/// An assignment in an action stores the line as a new row on the measured pages only. A row the view holds, OnNewRecord and
/// OnInsertRecord keep the answer from before these rules: the value goes to the row the page stood on. A second assignment
/// after the row is stored has no rule.
#[test]
fn an_assignment_on_the_line_stores_a_row_on_the_measured_pages_only() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("AssignOnTheLineStoresARow", PASS, true),
            ("AssignIntoTheView", PASS, true),
            ("AssignWithOnNewRecord", PASS, true),
            ("AssignWithOnInsertRecord", PASS, true),
            ("SaveThenUpdateStoresARow", PASS, true),
            (
                "SaveThenAssignAgain",
                "CurrPage.Update on a page that shows no row",
                true,
            ),
        ],
    );
}

/// The pinned cells have 1, 2 and 4 rows: a third row takes the id. The id New() owes is taken at Close.
#[test]
fn the_id_of_a_refresh_and_of_new_depends_on_what_is_pinned_and_seen() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("RefreshOfThreeRows", PASS, true),
            ("RefreshOfOwnTriggers", PASS, false),
            ("NewThenClose", PASS, true),
        ],
    );
}

/// BC 28 series: OnNewRecord sees the last row of the view as xRec, also where the page holds fewer rows; the next row trigger
/// after the line sees a blank one, and OnAfterGetCurrRecord on a row the row that was current before (the cells
/// c_XA_4_Second, c_XA_4_Action and c_XA_45_New).
#[test]
fn the_line_sees_the_last_row_of_the_view_as_xrec_and_the_rows_see_the_ones_before() {
    check(
        &run(SRC, "HF Tests"),
        &[
            ("XRecOnTheLineAndItsRows", PASS, true),
            ("XRecOfNewOnAViewNotLoadedToItsEnd", PASS, true),
        ],
    );
}

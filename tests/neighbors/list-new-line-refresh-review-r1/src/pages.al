// The pages: Lists with DelayedInsert whose header control sets a filter and calls CurrPage.Update(false). They differ in the row
// triggers they declare, in the triggers of their extensions and subscribers, and in their view.
table 78740 "NLS Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Rank; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByRank; Rank) { }
    }
}

codeunit 78740 "NLS Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure AddRow(No: Code[20]; Batch: Integer)
    begin
        InsertRow(No, Batch, '');
    end;

    procedure AddNoteRow(No: Code[20]; Batch: Integer)
    begin
        InsertRow(No, Batch, 'x');
    end;

    procedure DeleteRow(No: Code[20])
    var
        Row: Record "NLS Row";
    begin
        Row.Get(No);
        Row.Delete();
    end;

    procedure DeleteFirst(Batch: Integer)
    var
        Row: Record "NLS Row";
    begin
        Row.SetRange(Batch, Batch);
        Row.FindFirst();
        DeleteRow(Row."No.");
    end;

    procedure DeleteRows(Batch: Integer)
    var
        Row: Record "NLS Row";
    begin
        Row.SetRange(Batch, Batch);
        Row.DeleteAll();
    end;

    // Rank runs against the primary key within a batch: a view sorted by Rank shows the rows in the other order.
    local procedure InsertRow(No: Code[20]; Batch: Integer; Note: Text[30])
    var
        Row: Record "NLS Row";
        Digits: Integer;
    begin
        Row."No." := No;
        Row.Batch := Batch;
        Row.Note := Note;
        Evaluate(Digits, CopyStr(No, 2));
        Row.Rank := -Digits;
        Row.Insert();
    end;
}

page 78740 "NLS Both"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(NoteFilterCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        Rec.Note := 'n';
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(FindFilterCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        if Rec.FindLast() then;
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(PlainCtl; Plain) { ApplicationArea = All; }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(AddFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.AddRow('A0', BatchFilter);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(DelFirst)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.DeleteFirst(BatchFilter);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(DelAll)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.DeleteRows(BatchFilter);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(DelIns)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.DeleteRow('B1');
                    Log.AddNoteRow('B1', BatchFilter);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(FindLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Rec.FindLast();
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(FindLastUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Rec.FindLast();
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(SetNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Rec.Note := 'x';
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(SetNoteUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Rec.Note := 'x';
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    CurrPage.SaveRecord();
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(SaveRecUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    CurrPage.SaveRecord();
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
            action(UpdTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    CurrPage.Update(true);
                    Log.Add('a:' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;
        Plain: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78741 "NLS RecNew"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(ClearCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.FilterGroup(2);
                        Rec.SetRange(Batch);
                        Rec.FilterGroup(0);
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
                field(PlainCtl; Plain) { ApplicationArea = All; }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.Add('a:' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;
        Plain: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78742 "NLS GetCurr"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.AddRow('Z1', BatchFilter);
                    Log.AddRow('Z2', BatchFilter);
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78743 "NLS CurrNew"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.AddRow('Z1', BatchFilter);
                    Log.AddRow('Z2', BatchFilter);
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78744 "NLS New"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('A:' + Rec."No.");
                    Log.AddRow('Z1', BatchFilter);
                    Log.AddRow('Z2', BatchFilter);
                    CurrPage.Update(false);
                    Log.Add('a:' + Rec."No.");
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78745 "NLS BothByRank"
{
    PageType = List;
    SourceTable = "NLS Row";
    SourceTableView = sorting(Rank);
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78746 "NLS BothDesc"
{
    PageType = List;
    SourceTable = "NLS Row";
    SourceTableView = sorting("No.") order(descending);
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78747 "NLS RecNewExtCurr"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

pageextension 78740 "NLS RecNewExtCurr x" extends "NLS RecNewExtCurr"
{
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('xC:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

page 78748 "NLS CurrExtGet"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

pageextension 78741 "NLS CurrExtGet x" extends "NLS CurrExtGet"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('xR:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

page 78749 "NLS BareExtGet"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

pageextension 78742 "NLS BareExtGet x" extends "NLS BareExtGet"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('xR:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

page 78750 "NLS RecNewExtTwo"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

pageextension 78743 "NLS RecNewExtTwo x" extends "NLS RecNewExtTwo"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('xR:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('xC:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

pageextension 78744 "NLS RecNewExtTwo y" extends "NLS RecNewExtTwo"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('yR:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('yC:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

page 78751 "NLS RecNewSubGet"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78752 "NLS RecNewSubCurr"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78753 "NLS BothSubAll"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

page 78754 "NLS BothExtAll"
{
    PageType = List;
    SourceTable = "NLS Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(BatchCtl; BatchFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        FilterRows();
                        CurrPage.Update(false);
                        Log.Add('v');
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(RowBatchCtl; Rec.Batch) { ApplicationArea = All; }
                field(NoteCtl; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        FilterRows();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
        Log.Add('W:' + Format(BatchFilter));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
        BatchFilter: Integer;

    local procedure FilterRows()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Batch, BatchFilter);
        Rec.FilterGroup(0);
    end;
}

pageextension 78745 "NLS BothExtAll x" extends "NLS BothExtAll"
{
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('xW:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('xR:' + Rec."No." + Rec.Note);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('xC:' + Rec."No." + Rec.Note);
    end;

    var
        Log: Codeunit "NLS Log";
}

codeunit 78741 "NLS Subscribers"
{
    var
        Log: Codeunit "NLS Log";

    [EventSubscriber(ObjectType::Page, Page::"NLS RecNewSubGet", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure RecNewSubGetGet(var Rec: Record "NLS Row")
    begin
        Log.Add('sR:' + Rec."No." + Rec.Note);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NLS RecNewSubCurr", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure RecNewSubCurrCurr(var Rec: Record "NLS Row")
    begin
        Log.Add('sC:' + Rec."No." + Rec.Note);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NLS BothSubAll", 'OnNewRecordEvent', '', false, false)]
    local procedure BothSubAllNew(var Rec: Record "NLS Row"; BelowxRec: Boolean; var xRec: Record "NLS Row")
    begin
        Log.Add('sW:' + Rec."No." + Rec.Note);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NLS BothSubAll", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure BothSubAllGet(var Rec: Record "NLS Row")
    begin
        Log.Add('sR:' + Rec."No." + Rec.Note);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NLS BothSubAll", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure BothSubAllCurr(var Rec: Record "NLS Row")
    begin
        Log.Add('sC:' + Rec."No." + Rec.Note);
    end;
}

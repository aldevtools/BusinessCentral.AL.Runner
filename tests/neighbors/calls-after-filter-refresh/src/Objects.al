table 77400 "CFR Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// The measured row triggers: OnNewRecord and OnAfterGetRecord.
page 77400 "CFR Measured"
{
    PageType = List;
    SourceTable = "CFR Row";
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
            action(UpdateOnly)
            {
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(AddOne)
            {
                trigger OnAction()
                begin
                    Add(-1);
                end;
            }
            action(AddTwo)
            {
                trigger OnAction()
                begin
                    Add(-1);
                    Add(999);
                end;
            }
            action(Change)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'changed';
                    Rec.Modify();
                end;
            }
            action(Remove)
            {
                trigger OnAction()
                begin
                    Rec.Delete();
                end;
            }
            action(RenameRow)
            {
                trigger OnAction()
                begin
                    Rec.Rename(500);
                end;
            }
            action(MoveRec)
            {
                trigger OnAction()
                begin
                    Rec.Next();
                end;
            }
            action(SaveRow)
            {
                trigger OnAction()
                begin
                    CurrPage.SaveRecord();
                end;
            }
            action(UpdateSaving)
            {
                trigger OnAction()
                begin
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    local procedure Add(No: Integer)
    var
        Row: Record "CFR Row";
    begin
        Row."No." := No;
        Row.Batch := BatchFilter;
        Row.Insert();
    end;

    var
        BatchFilter: Integer;
}

page 77401 "CFR Current"
{
    PageType = List;
    SourceTable = "CFR Row";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

page 77402 "CFR No Triggers"
{
    PageType = List;
    SourceTable = "CFR Row";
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

    var
        BatchFilter: Integer;
}

page 77403 "CFR Get Only"
{
    PageType = List;
    SourceTable = "CFR Row";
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

    trigger OnAfterGetRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

page 77404 "CFR Reads XRec"
{
    PageType = List;
    SourceTable = "CFR Row";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
        if xRec."No." = 0 then;
    end;

    var
        BatchFilter: Integer;
}

page 77405 "CFR Descending"
{
    PageType = List;
    SourceTable = "CFR Row";
    SourceTableView = order(descending);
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

page 77406 "CFR Extended"
{
    PageType = List;
    SourceTable = "CFR Row";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        BatchFilter: Integer;
}

pageextension 77406 "CFR Extension" extends "CFR Extended"
{
    trigger OnAfterGetRecord()
    begin
    end;
}

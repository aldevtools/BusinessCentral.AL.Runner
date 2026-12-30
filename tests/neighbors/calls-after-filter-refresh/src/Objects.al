table 77400 "CFR Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Flag; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByNote; Note) { }
    }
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
                    case BatchFilter of
                        4:
                            Rec.SetRange(Batch, 1, 2);
                        7:
                            begin
                                // Another field of the same filter group.
                                Rec.SetRange(Batch);
                                Rec.SetRange(Flag, 7);
                            end;
                        else
                            Rec.SetRange(Batch, BatchFilter);
                    end;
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
            action(InsFive)
            {
                trigger OnAction()
                begin
                    InsFirst(5);
                end;
            }
            action(InsSix)
            {
                trigger OnAction()
                begin
                    InsFirst(6);
                end;
            }
            action(InsFour)
            {
                trigger OnAction()
                begin
                    InsFirst(4);
                end;
            }
            action(InsTen)
            {
                trigger OnAction()
                begin
                    InsFirst(10);
                end;
            }
            action(InsForty)
            {
                trigger OnAction()
                begin
                    InsFirst(40);
                end;
            }
            action(DelThree)
            {
                trigger OnAction()
                begin
                    DelFirst(3);
                end;
            }
            action(DelThirty)
            {
                trigger OnAction()
                begin
                    DelFirst(30);
                end;
            }
            action(RunCardOnRec)
            {
                RunObject = page "CFR Card";
                RunPageOnRec = true;
            }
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
            action(ChangeTwo)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    No: Integer;
                begin
                    for No := 1 to 2 do begin
                        Row.Get(No);
                        Row.Note := 'changed';
                        Row.Modify();
                    end;
                end;
            }
            action(RemoveTwo)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    No: Integer;
                begin
                    for No := 1 to 2 do begin
                        Row.Get(No);
                        Row.Delete();
                    end;
                end;
            }
            action(AddTwoFirst)
            {
                trigger OnAction()
                begin
                    Add(-2);
                    Add(-1);
                end;
            }
            action(AddTenFirst)
            {
                trigger OnAction()
                var
                    No: Integer;
                begin
                    for No := -10 to -1 do
                        Add(No);
                end;
            }
            action(Fail)
            {
                trigger OnAction()
                begin
                    Error('BOOM');
                end;
            }
            action(AddThenFail)
            {
                trigger OnAction()
                begin
                    Add(-1);
                    Error('BOOM');
                end;
            }
            action(SaveThenFail)
            {
                trigger OnAction()
                begin
                    CurrPage.SaveRecord();
                    Error('BOOM');
                end;
            }
            action(RunCard)
            {
                RunObject = page "CFR Card";
            }
            action(RunCardLinked)
            {
                RunObject = page "CFR Card";
                RunPageLink = "No." = field("No.");
            }
            action(RunUnit)
            {
                RunObject = codeunit "CFR Unit";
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

    local procedure InsFirst(Count: Integer)
    var
        I: Integer;
    begin
        for I := 1 to Count do
            Add(-I);
    end;

    local procedure DelFirst(Count: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        for I := 1 to Count do begin
            Row.Get(I);
            Row.Delete();
        end;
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
            action(RemoveThree)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    No: Integer;
                begin
                    for No := 1 to 3 do begin
                        Row.Get(No);
                        Row.Delete();
                    end;
                end;
            }
            action(RemoveSix)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                begin
                    Row.SetRange("No.", 1, 6);
                    Row.FindSet();
                    repeat
                        Row.Delete();
                    until Row.Next() = 0;
                end;
            }
            action(RemoveTwentyNine)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    No: Integer;
                begin
                    for No := 1 to 29 do begin
                        Row.Get(No);
                        Row.Delete();
                    end;
                end;
            }
            action(RemoveThirty)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    No: Integer;
                begin
                    for No := 1 to 30 do begin
                        Row.Get(No);
                        Row.Delete();
                    end;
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

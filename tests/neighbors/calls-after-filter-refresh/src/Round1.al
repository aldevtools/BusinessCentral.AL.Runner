// Round 1: the views and RunObject targets of the second probe.
page 77407 "CFR Key"
{
    PageType = List;
    SourceTable = "CFR Row";
    SourceTableView = sorting(Note);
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
            action(InsFive)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                    I: Integer;
                begin
                    for I := 1 to 5 do begin
                        Row."No." := -I;
                        Row.Batch := BatchFilter;
                        Row.Note := '0';
                        Row.Insert();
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

    var
        BatchFilter: Integer;
}

page 77408 "CFR Marked"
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
        for No := 6 to 46 do begin
            Rec.Get(No);
            Rec.Mark(true);
        end;
        Rec.MarkedOnly(true);
        Rec.Init();
        Rec."No." := 0;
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
        No: Integer;
}

page 77409 "CFR Card"
{
    PageType = Card;
    SourceTable = "CFR Row";

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { }
        }
    }
}

codeunit 77401 "CFR Unit"
{
    trigger OnRun()
    begin
        Error('the target ran');
    end;
}

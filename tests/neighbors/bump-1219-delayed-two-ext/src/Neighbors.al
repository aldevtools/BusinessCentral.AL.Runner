table 98004 "NB5 Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 98000 "NB5 Target"
{
    trigger OnRun()
    begin
    end;
}

page 98001 "NB5 Card"
{
    PageType = Card;
    SourceTable = "NB5 Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RunIt)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB5 Target";
            }
        }
    }
}

page 98005 "NB5 Card One"
{
    PageType = Card;
    SourceTable = "NB5 Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RunIt)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB5 Target";
            }
        }
    }
}

pageextension 98002 "NB5 Ext A" extends "NB5 Card"
{
    DelayedInsert = true;
}

pageextension 98003 "NB5 Ext B" extends "NB5 Card"
{
    DelayedInsert = true;
}

codeunit 98010 "NB5 Tests"
{
    Subtype = Test;

    [Test]
    procedure DirtyNewCardRunObjectAction()
    var
        Card: TestPage "NB5 Card";
    begin
        Card.OpenNew();
        Card.Code.SetValue('NB5');
        Card.RunIt.Invoke();
        Card.Close();
    end;

    [Test]
    procedure DirtyNewCardOneDelayedRunObjectAction()
    var
        Card: TestPage "NB5 Card One";
    begin
        Card.OpenNew();
        Card.Code.SetValue('NB5');
        Card.RunIt.Invoke();
        Card.Close();
    end;
}

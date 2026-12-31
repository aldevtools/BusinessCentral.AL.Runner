// Objects of the review round 1 tests: a table with modify code, lists with parts, a temporary list, a card on a row in
// memory, and parts without rows.
table 86655 "RW Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }

    var
        Log: Codeunit "RN Log";

    trigger OnModify()
    begin
        Log.Add('table(' + Rec.Txt + ',' + xRec.Txt + ')');
    end;
}

table 86656 "RW Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Txt; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 86655 "RW Row Ext" extends "RW Row"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('extBefore');
    end;

    trigger OnModify()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('ext');
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('extAfter');
    end;
}

codeunit 86655 "RW Subscribers"
{
    var
        Log: Codeunit "RN Log";

    [EventSubscriber(ObjectType::Table, Database::"RW Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure Before()
    begin
        Log.Add('subBefore');
    end;

    [EventSubscriber(ObjectType::Table, Database::"RW Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure After()
    begin
        Log.Add('subAfter');
    end;
}

page 86655 "RW Hook Card"
{
    PageType = Card;
    SourceTable = "RW Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }
}

page 86656 "RW Action Card"
{
    PageType = Card;

    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "RW Row";
                    Log: Codeunit "RN Log";
                begin
                    Row.Get('A');
                    Log.Add('ACTION(' + Row.Txt + ')');
                end;
            }
        }
    }
}

page 86657 "RW Lines"
{
    PageType = ListPart;
    SourceTable = "RW Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('lines');
    end;
}

page 86658 "RW Box"
{
    PageType = CardPart;
    SourceTable = "RW Line";

    layout
    {
        area(Content)
        {
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('box');
    end;
}

page 86659 "RW Quiet Lines"
{
    PageType = ListPart;
    SourceTable = "RW Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 86655 "RW Quiet Lines Ext" extends "RW Quiet Lines"
{
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('linesExt');
    end;
}

page 86660 "RW List With Parts"
{
    PageType = List;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "RW Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Box; "RW Box") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "RN Log";
}

page 86661 "RW Plain List"
{
    PageType = List;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "RN Log";
}

page 86662 "RW Temp List"
{
    PageType = List;
    SourceTable = "RN Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Txt; Rec.Txt) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."No." := 'A';
        Rec.Txt := 'a';
        Rec.Insert();
        Rec."No." := 'B';
        Rec.Txt := 'b';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "RN Log";
}

page 86663 "RW Memory Card"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt) { ApplicationArea = All; }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F(' + Which + ')');
        Rec."No." := 'M';
        Rec.Txt := 'memory';
        exit(true);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "RN Log";
}

page 86664 "RW Host"
{
    PageType = Card;
    SourceTable = "RN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "RW Quiet Lines") { ApplicationArea = All; }
            part(Box; "RW Box") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "RN Log";
    begin
        Log.Add('host');
    end;
}

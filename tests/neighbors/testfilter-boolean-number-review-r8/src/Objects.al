table 52230 "R8 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R8 Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

page 52231 "R8 Card"
{
    PageType = Card;
    SourceTable = "R8 Row";
    ApplicationArea = All;
    Caption = 'R8 Card';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(GoThree)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                end;
            }
            action(SecDelete)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Delete();
                end;
            }
            action(SecOther)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.SetRange(Id, 1, 4);
                end;
            }
            action(SecModifyFlag)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Flag := true;
                    Rec.Modify();
                end;
            }
            action(SecFindFirst)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
            action(GoNine)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 9);
                end;
            }
        }
    }
}
page 52233 "R8 List"
{
    PageType = List;
    SourceTable = "R8 Row";
    ApplicationArea = All;
    Caption = 'R8 List';

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
            }
        }
    }
}

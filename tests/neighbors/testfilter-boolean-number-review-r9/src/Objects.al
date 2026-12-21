table 52250 "R9 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Txt; Text[30]) { }
        field(4; Flag2; Boolean) { }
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
        Row: Record "R9 Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Flag2 := true;
        Row.Insert();
    end;
}

page 52251 "R9 Card"
{
    PageType = Card;
    SourceTable = "R9 Row";
    ApplicationArea = All;
    Caption = 'R9 Card';

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
                field(TxtCtl; Rec.Txt) { ApplicationArea = All; }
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
            action(SetFlag2True)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag2, true);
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
            action(SecOther)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.SetRange(Id, 1, 4);
                end;
            }
            action(GoTwoToThree)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 2, 3);
                end;
            }
            action(ModifyTxt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(GetTwo)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(2);
                end;
            }
            action(NextAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.Next() = 0 then;
                end;
            }
            action(FindFirstAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                end;
            }
            action(UpdateAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    CurrPage.Update(false);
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
        }
    }
}

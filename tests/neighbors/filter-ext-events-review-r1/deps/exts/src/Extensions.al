pageextension 52440 "XB HXW Ext" extends "XA HXW Host"
{
    layout
    {
        addfirst(Content)
        {
            field(NoneCtl; NoneText) { ApplicationArea = All; }
            field(EmptyCtl; EmptyText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                end;
            }
            field(RaiseCtl; RaiseText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    OnExtCriterion(Rec);
                end;
            }
            field(MoveCtl; MoveText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.FindLast();
                end;
            }
            field(ModifyCtl; ModifyText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.IsHist := not Rec.IsHist;
                    Rec.Modify();
                end;
            }
            field(RangeCtl; RangeText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Rec.SetRange(Id, 2, 5);
                end;
            }
            field(UpdateCtl; UpdateText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(false);
                end;
            }
            field(CodeCtl; CodeVar) { ApplicationArea = All; }
            field(IntCtl; IntVar) { ApplicationArea = All; }
            field(DecCtl; DecVar) { ApplicationArea = All; }
            field(DateCtl; DateVar) { ApplicationArea = All; }
            field(OptCtl; OptVar) { ApplicationArea = All; }
            field(EnumCtl; EnumVar) { ApplicationArea = All; }
            field(ArrCtl; ArrVar[2]) { ApplicationArea = All; }
            field(ShowCtl; Shown) { ApplicationArea = All; }
            field(DepCtl; Rec.Id)
            {
                ApplicationArea = All;
                Visible = Shown;
            }
        }
    }

    var
        NoneText: Text;
        EmptyText: Text;
        RaiseText: Text;
        MoveText: Text;
        ModifyText: Text;
        RangeText: Text;
        UpdateText: Text;
        CodeVar: Code[20];
        IntVar: Integer;
        DecVar: Decimal;
        DateVar: Date;
        OptVar: Option First,Second,Third;
        EnumVar: Enum "XA HXW Doc";
        ArrVar: array[2] of Text;
        Shown: Boolean;

    [IntegrationEvent(false, false)]
    local procedure OnExtCriterion(var Line: Record "XA HXW Line")
    begin
    end;
}

codeunit 52440 "XB HXW Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXW Host", 'OnExtCriterion', '', false, false)]
    local procedure OnCriterion(var Line: Record "XA HXW Line")
    var
        Log: Codeunit "XA HXW Log";
    begin
        Log.Add('X' + Format(Line.Id));
    end;
}

pageextension 52441 "XB HXW Pick Ext" extends "XA HXW Pick Host"
{
    layout
    {
        modify(PickCtl)
        {
            trigger OnAfterValidate()
            begin
                OnPicked(Rec);
            end;
        }
    }

    [IntegrationEvent(false, false)]
    local procedure OnPicked(var Line: Record "XA HXW Line")
    begin
    end;
}

codeunit 52441 "XB HXW Pick Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"XA HXW Pick Host", 'OnPicked', '', false, false)]
    local procedure OnPickedMove(var Line: Record "XA HXW Line")
    begin
        Line.FindLast();
    end;
}

table 50300 "SV Row"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; No) { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "SV Log";
    begin
        Log.Add('tmod' + Format(No) + '.' + Txt + '/x' + Format(xRec.No) + '.' + xRec.Txt);
    end;
}

codeunit 50300 "SV Log"
{
    SingleInstance = true;

    var
        L: Text;

    procedure Reset()
    begin
        L := '';
    end;

    procedure Add(T: Text)
    begin
        L += T + ' ';
    end;

    procedure Get(): Text
    begin
        exit(L);
    end;
}

page 50300 "SV List"
{
    PageType = List;
    SourceTable = "SV Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec.No) { Editable = false; }
                field(Txt; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Turn)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                end;
            }
            action(A_SaveThenTurnOn)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    Rec.MarkedOnly(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_UpdMovedThenTurnOn)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    Rec.MarkedOnly(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_S_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_S_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_S_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_S_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_L_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_L_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_L_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_L_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_G_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_G_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_G_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.MarkedOnly(true);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_On_G_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.MarkedOnly(true);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_S_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_S_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_S_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_S_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_L_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_L_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_L_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_L_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_G_C_Save)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_G_C_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.Txt := 'new';
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_G_U_Save)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.MarkedOnly(false);
                    CurrPage.SaveRecord();
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(A_Off_G_U_UpdT)
            {
                trigger OnAction()
                begin
                    Rec.Get(6);
                    Rec.MarkedOnly(false);
                    CurrPage.Update(true);
                    Log.Add('after' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        R: Record "SV Row";
    begin
        if R.FindSet() then
            repeat
                if R.No in [2, 4, 6] then begin
                    Rec.Get(R.No);
                    Rec.Mark(true);
                end;
            until R.Next() = 0;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('pmod' + Format(Rec.No) + '.' + Rec.Txt + '/x' + Format(xRec.No) + '.' + xRec.Txt);
        exit(true);
    end;

    var
        Log: Codeunit "SV Log";
}

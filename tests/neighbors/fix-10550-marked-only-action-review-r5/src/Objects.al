table 50300 "SVM Row"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; Txt; Text[30]) { }
    }
    keys { key(PK; No) { Clustered = true; } }

    trigger OnModify()
    var
        Log: Codeunit "SVM Log";
    begin
        Log.Add('tmod' + Format(No) + '.' + Txt + '/x' + Format(xRec.No) + '.' + xRec.Txt);
    end;
}

codeunit 50300 "SVM Log"
{
    SingleInstance = true;

    var
        L: Text;
        Kind: Text;

    procedure Reset(NewKind: Text)
    begin
        L := '';
        Kind := NewKind;
    end;

    procedure Marks(): Boolean
    begin
        exit(Kind <> 'P');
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

page 50300 "SVM List"
{
    PageType = List;
    SourceTable = "SVM Row";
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
            action(Look)
            {
                trigger OnAction()
                begin
                    Log.Add('look' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(SR_None)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(SR_Asg)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    Rec.Txt := 'asg';
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(SR_Mod)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    Other.Get(Rec.No);
                    Other.Txt := 'mod';
                    Other.Modify();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(SR_All)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    Other.ModifyAll(Txt, 'all');
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(SR_Del)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.SaveRecord();
                    Other.Get(Rec.No);
                    Other.Delete();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UT_None)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UT_Asg)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    Rec.Txt := 'asg';
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UT_Mod)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    Other.Get(Rec.No);
                    Other.Txt := 'mod';
                    Other.Modify();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UT_All)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    Other.ModifyAll(Txt, 'all');
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UT_Del)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(true);
                    Other.Get(Rec.No);
                    Other.Delete();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UF_None)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(false);
                    
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UF_Asg)
            {
                trigger OnAction()
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(false);
                    Rec.Txt := 'asg';
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UF_Mod)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(false);
                    Other.Get(Rec.No);
                    Other.Txt := 'mod';
                    Other.Modify();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UF_All)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(false);
                    Other.ModifyAll(Txt, 'all');
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
            action(UF_Del)
            {
                trigger OnAction()
                var
                    Other: Record "SVM Row";
                begin
                    Rec.Txt := 'new';
                    CurrPage.Update(false);
                    Other.Get(Rec.No);
                    Other.Delete();
                    Log.Add('end' + Format(Rec.No) + '.' + Rec.Txt);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        R: Record "SVM Row";
    begin
        if Log.Marks() then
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
        Log: Codeunit "SVM Log";
}

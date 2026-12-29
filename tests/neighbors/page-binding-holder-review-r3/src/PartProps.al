// Part properties (round 7). One Card host, one bound part per cell. Measured on 80 standalone hosts: BC 28 ends the
// binding whatever the part's area, Visible, Enabled, Editable or SubPageLink, and whether it is a ListPart, CardPart
// or List. `HiddenPart_ProcedureBeforeRun` keeps main's answer: the runner drops a `Visible = false` part's instance
// when the page opens, so nothing ends it. BC ends that one too ('oSx').
page 79034 "NB3 PP Part"
{
    PageType = ListPart;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";

    procedure Hold()
    var
        Log: Codeunit "NB3 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 79035 "NB3 PP List"
{
    PageType = List;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";

    procedure Hold()
    var
        Log: Codeunit "NB3 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 79036 "NB3 PP Card"
{
    PageType = Card;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(GoCtl; GoText)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Hidden.Page.Hold();
                end;
            }
            part(Hidden; "NB3 PP Part") { ApplicationArea = All; Visible = false; }
            part(ByExpr; "NB3 PP Part") { ApplicationArea = All; Visible = Show; }
            part(AsList; "NB3 PP List") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Facts; "NB3 PP Part") { ApplicationArea = All; }
        }
    }

    procedure HoldIn(Which: Integer)
    begin
        case Which of
            1:
                CurrPage.Facts.Page.Hold();
            2:
                CurrPage.Hidden.Page.Hold();
            3:
                CurrPage.ByExpr.Page.Hold();
            4:
                CurrPage.AsList.Page.Hold();
        end;
    end;

    var
        GoText: Text;
        Show: Boolean;
}

codeunit 79037 "NB3 Part Property Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 Log";
        Pub: Codeunit "NB3 Pub";

    // Which 0: the host control's OnValidate binds in the hidden part while the page is open.
    local procedure Cell(Which: Integer; EndNo: Integer)
    var
        Row: Record "NB3 Row";
        P: Page "NB3 PP Card";
        T: TestPage "NB3 PP Card";
    begin
        Log.Use(30000 + Which * 10 + EndNo, 1);
        Log.Add(';' + Format(30000 + Which * 10 + EndNo, 0, 9) + ':');
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Insert();
            Commit();
        end;
        if Which > 0 then
            P.HoldIn(Which);
        T.Trap();
        P.Run();
        if Which = 0 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
        if EndNo = 1 then
            T.Close();
    end;

    local procedure Both(Which: Integer; Expected: Text)
    var
        Result: Text;
    begin
        Log.TakeText();
        Cell(Which, 1);
        Pub.Raise('x');
        Cell(Which, 3);
        Pub.Raise('x');
        Result := Log.TakeText();
        if Result <> StrSubstNo(Expected, 30000 + Which * 10 + 1, 30000 + Which * 10 + 3) then
            Error('GOT %1', Result);
    end;

    [Test]
    procedure FactBoxListPart_Ends()
    begin
        Both(1, ';%1:oSx;%2:oSx');
    end;

    [Test]
    procedure HiddenPart_OnValidateWhileOpen_Ends()
    begin
        Both(0, ';%1:oSx;%2:oSx');
    end;

    [Test]
    procedure HiddenByExpressionPart_Ends()
    begin
        Both(3, ';%1:oSx;%2:oSx');
    end;

    [Test]
    procedure ListUsedAsPart_Ends()
    begin
        Both(4, ';%1:oSx;%2:oSx');
    end;

    // Main's answer (see the file comment).
    [Test]
    procedure HiddenPart_ProcedureBeforeRun()
    begin
        Both(2, ';%1:oSxS;%2:oSxS');
    end;
}

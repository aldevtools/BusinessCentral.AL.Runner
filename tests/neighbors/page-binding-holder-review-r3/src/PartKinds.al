// The other part kind on a Card host: a CardPart and its page extension. A part inside a part does not compile
// (error AL0215).
page 79009 "NB3 Card Part"
{
    PageType = CardPart;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.PartOpenBinds(false) then
            Hold();
    end;

    procedure Hold()
    var
        Log: Codeunit "NB3 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

pageextension 79009 "NB3 Card Part Ext" extends "NB3 Card Part"
{
    var
        XSub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.PartOpenBinds(true) then
            XHold();
    end;

    procedure XHold()
    var
        Log: Codeunit "NB3 Log";
    begin
        XSub.SetCell(Log.CurrCell());
        BindSubscription(XSub);
    end;
}

page 79011 "NB3 CardPart Host"
{
    PageType = Card;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart(Ext: Boolean)
    begin
        if Ext then
            CurrPage.Lines.Page.XHold()
        else
            CurrPage.Lines.Page.Hold();
    end;
}

codeunit 79019 "NB3 Part Kind Tests"
{
    Subtype = Test;

    local procedure OpenCardPart(Cell: Integer; var P: Page "NB3 CardPart Host"; var T: TestPage "NB3 CardPart Host")
    var
        Row: Record "NB3 Row";
        Log: Codeunit "NB3 Log";
    begin
        Log.Use(Cell, (Cell mod 1000) div 10);
        Log.Add(Format(Cell, 0, 9) + ':');
        Row.Get(1);
        if Log.PartMode() = 1 then
            P.HoldInPart(Log.PartExt());
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CardPart Host", Row)
        else
            P.Run();
    end;

    local procedure CloseCardPart(Cell: Integer)
    var
        P: Page "NB3 CardPart Host";
        T: TestPage "NB3 CardPart Host";
        Pub: Codeunit "NB3 Pub";
    begin
        OpenCardPart(Cell, P, T);
        Pub.Raise('o');
        T.Close();
        Pub.Raise('x');
    end;

    local procedure LeaveCardPart(Cell: Integer)
    var
        P: Page "NB3 CardPart Host";
        T: TestPage "NB3 CardPart Host";
        Pub: Codeunit "NB3 Pub";
    begin
        OpenCardPart(Cell, P, T);
        Pub.Raise('o');
    end;

    local procedure StayCardPart(Cell: Integer; var P: Page "NB3 CardPart Host"; var T: TestPage "NB3 CardPart Host")
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        OpenCardPart(Cell, P, T);
        Pub.Raise('o');
        Log.Add(';');
    end;

    [Test]
    procedure A_CardPart_Ends()
    var
        Row: Record "NB3 Row";
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
        Combo: Integer;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        for Combo := 1 to 6 do begin
            CloseCardPart(19001 + Combo * 10);
            Log.Add(';');
            LeaveCardPart(19003 + Combo * 10);
            Pub.Raise('x');
            Log.Add(';');
        end;
    end;

    [Test]
    procedure B_CardPart_Open()
    var
        P1, P2, P3, P4, P5, P6 : Page "NB3 CardPart Host";
        T1, T2, T3, T4, T5, T6 : TestPage "NB3 CardPart Host";
    begin
        StayCardPart(19014, P1, T1);
        StayCardPart(19024, P2, T2);
        StayCardPart(19034, P3, T3);
        StayCardPart(19044, P4, T4);
        StayCardPart(19054, P5, T5);
        StayCardPart(19064, P6, T6);
    end;

    [Test]
    procedure C_CardPart_Next()
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.PartCheck(19000);
    end;
}

page 78986 "NB3 StdDialog"
{
    PageType = StandardDialog;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(BindAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Hold();
                end;
            }
        }
    }

    var
        Sub: Codeunit "NB3 Sub";
        PageCell: Integer;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        PageCell := Log.CurrCell();
        if Log.OpenBinds(false) then
            Hold();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB3 Log";
    begin
        Log.Trig('q', PageCell);
        exit(true);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "NB3 Log";
    begin
        Log.Trig('c', PageCell);
    end;

    procedure Hold()
    var
        Log: Codeunit "NB3 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

pageextension 78986 "NB3 StdDialog Ext" extends "NB3 StdDialog"
{
    actions
    {
        addlast(Processing)
        {
            action(XBind)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    XHold();
                end;
            }
        }
    }

    var
        XSub: Codeunit "NB3 Sub";

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 Log";
    begin
        if Log.OpenBinds(true) then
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

codeunit 78996 "NB3 StdDialog Tests"
{
    Subtype = Test;

    local procedure Open(var P: Page "NB3 StdDialog"; var T: TestPage "NB3 StdDialog")
    var
        Row: Record "NB3 Row";
        Log: Codeunit "NB3 Log";
    begin
        Row.Get(1);
        if Log.Mode() = 5 then
            if Log.Ext() then P.XHold() else P.Hold();
        T.Trap();
        if Log.Mode() in [1, 3] then
            Page.Run(Page::"NB3 StdDialog", Row)
        else
            P.Run();
        if Log.Mode() in [3, 4] then
            if Log.Ext() then T.XBind.Invoke() else T.BindAct.Invoke();
    end;

    local procedure Mark(Combo: Integer; EndNo: Integer)
    var
        Log: Codeunit "NB3 Log";
        Cell: Integer;
    begin
        Cell := 6000 + Combo * 10 + EndNo;
        Log.Use(Cell, Combo);
        Log.Add(Format(Cell, 0, 9) + ':');
    end;

    local procedure CloseOrClear(Close: Boolean)
    var
        P: Page "NB3 StdDialog";
        T: TestPage "NB3 StdDialog";
        Pub: Codeunit "NB3 Pub";
    begin
        Open(P, T);
        Pub.Raise('o');
        if Close then
            T.Close()
        else
            Clear(T);
        Pub.Raise('x');
    end;

    local procedure Leave()
    var
        P: Page "NB3 StdDialog";
        T: TestPage "NB3 StdDialog";
        Pub: Codeunit "NB3 Pub";
    begin
        Open(P, T);
        Pub.Raise('o');
    end;

    [Test]
    procedure A_Ends()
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
        // TestPage does not find an action of this page type, so no action cell (combos 3, 4, 8, 9).
        for Combo := 1 to 10 do
            if not (Combo in [3, 4, 8, 9]) then begin
                Mark(Combo, 1);
                CloseOrClear(true);
                Log.Add(';');
                Mark(Combo, 2);
                CloseOrClear(false);
                Log.Add(';');
                Mark(Combo, 3);
                Leave();
                Pub.Raise('x');
                Log.Add(';');
            end;
    end;

    [Test]
    procedure B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10 : Page "NB3 StdDialog";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10 : TestPage "NB3 StdDialog";
    begin
        One(1, P1, T1);
        One(2, P2, T2);
        One(5, P5, T5);
        One(6, P6, T6);
        One(7, P7, T7);
        One(10, P10, T10);
    end;

    local procedure One(Combo: Integer; var P: Page "NB3 StdDialog"; var T: TestPage "NB3 StdDialog")
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        Mark(Combo, 4);
        Open(P, T);
        Pub.Raise('o');
        Log.Add(';');
    end;

    [Test]
    procedure C_Next()
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.Check(6000, true);
    end;
}

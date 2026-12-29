page 79005 "NB3 Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "NB3 Part") { ApplicationArea = All; }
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

codeunit 79015 "NB3 Worksheet Part Tests"
{
    Subtype = Test;

    local procedure Open(Combo: Integer; EndNo: Integer; var P: Page "NB3 Worksheet Host"; var T: TestPage "NB3 Worksheet Host")
    var
        Row: Record "NB3 Row";
        Log: Codeunit "NB3 Log";
    begin
        Log.Use(15000 + Combo * 10 + EndNo, Combo);
        Log.Add(Format(15000 + Combo * 10 + EndNo, 0, 9) + ':');
        Row.Get(1);
        if Log.PartMode() = 1 then
            P.HoldInPart(Log.PartExt());
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 Worksheet Host", Row)
        else
            P.Run();
    end;

    local procedure CloseIt(Combo: Integer)
    var
        P: Page "NB3 Worksheet Host";
        T: TestPage "NB3 Worksheet Host";
        Pub: Codeunit "NB3 Pub";
    begin
        Open(Combo, 1, P, T);
        Pub.Raise('o');
        T.Close();
        Pub.Raise('x');
    end;

    local procedure Leave(Combo: Integer)
    var
        P: Page "NB3 Worksheet Host";
        T: TestPage "NB3 Worksheet Host";
        Pub: Codeunit "NB3 Pub";
    begin
        Open(Combo, 3, P, T);
        Pub.Raise('o');
    end;

    local procedure Stay(Combo: Integer; var P: Page "NB3 Worksheet Host"; var T: TestPage "NB3 Worksheet Host")
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        Open(Combo, 4, P, T);
        Pub.Raise('o');
        Log.Add(';');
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
        for Combo := 1 to 6 do begin
            CloseIt(Combo);
            Log.Add(';');
            Leave(Combo);
            Pub.Raise('x');
            Log.Add(';');
        end;
    end;

    [Test]
    procedure B_Open()
    var
        P1, P2, P3, P4, P5, P6 : Page "NB3 Worksheet Host";
        T1, T2, T3, T4, T5, T6 : TestPage "NB3 Worksheet Host";
    begin
        Stay(1, P1, T1);
        Stay(2, P2, T2);
        Stay(3, P3, T3);
        Stay(4, P4, T4);
        Stay(5, P5, T5);
        Stay(6, P6, T6);
    end;

    [Test]
    procedure C_Next()
    var
        Pub: Codeunit "NB3 Pub";
        Log: Codeunit "NB3 Log";
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.PartCheck(15000);
    end;
}

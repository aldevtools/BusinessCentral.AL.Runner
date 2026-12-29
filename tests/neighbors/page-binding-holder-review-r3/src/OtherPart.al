// A page that is neither a ListPart nor a CardPart, used as a part (the compiler warns AL0269 and builds the app). No cell
// on Business Central has this shape: page-binding-trap-close does not serve it, and these tests hold main's answers,
// not measured ones: a binding made before the Run stays, one made by the part's OnOpenPage ends with the page.
page 79029 "NB3 Card As Part"
{
    PageType = Card;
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
        if Log.CurrCell() = 31002 then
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

page 79030 "NB3 Other Part Host"
{
    PageType = Card;
    SourceTable = "NB3 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            part(Lines; "NB3 Card As Part") { ApplicationArea = All; }
        }
    }

    procedure HoldInPart()
    begin
        CurrPage.Lines.Page.Hold();
    end;
}

codeunit 79021 "NB3 Other Part Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 Log";
        Pub: Codeunit "NB3 Pub";

    [Test]
    procedure CardAsPart_HostProcedureBeforeRun()
    var
        Row: Record "NB3 Row";
        P: Page "NB3 Other Part Host";
        T: TestPage "NB3 Other Part Host";
    begin
        Start(31001, Row);
        P.HoldInPart();
        T.Trap();
        P.Run();
        Pub.Raise('o');
        T.Close();
        Pub.Raise('x');
        Check('oSxS');
    end;

    [Test]
    procedure CardAsPart_PartOnOpenPage()
    var
        Row: Record "NB3 Row";
        T: TestPage "NB3 Other Part Host";
    begin
        Start(31002, Row);
        T.Trap();
        Page.Run(Page::"NB3 Other Part Host", Row);
        Pub.Raise('o');
        T.Close();
        Pub.Raise('x');
        Check('oSx');
    end;

    local procedure Start(Cell: Integer; var Row: Record "NB3 Row")
    begin
        Log.TakeText();
        Log.Use(Cell, 1);
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Insert();
            Commit();
        end;
    end;

    local procedure Check(Expected: Text)
    var
        Result: Text;
    begin
        Result := Log.TakeText();
        if Result <> Expected then
            Error('GOT %1', Result);
    end;
}

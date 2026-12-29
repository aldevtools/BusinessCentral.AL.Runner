// Each test expects the binding to end when the TestPage closes. A failure message shows what was observed.
codeunit 78943 "NB2 Tests"
{
    Subtype = Test;

    local procedure Start(Cell: Integer; OpenBinds: Boolean; var Row: Record "NB2 Row")
    var
        Log: Codeunit "NB2 Log";
    begin
        Log.Start(Cell, OpenBinds);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
    end;

    local procedure Check(Expected: Text)
    var
        Log: Codeunit "NB2 Log";
    begin
        if Log.Get() <> Expected then
            Error('GOT %1', Log.Get());
    end;

    [Test]
    procedure R_Document()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 Document";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(1, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 Document", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure V_Document()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 Document";
        P: Page "NB2 Document";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(2, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure R_ListPlus()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 ListPlus";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(3, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 ListPlus", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure V_ListPlus()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 ListPlus";
        P: Page "NB2 ListPlus";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(4, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure R_Worksheet()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 Worksheet";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(5, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 Worksheet", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure V_Worksheet()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 Worksheet";
        P: Page "NB2 Worksheet";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(6, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure R_StandardDialog()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 StandardDialog";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(7, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 StandardDialog", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure V_StandardDialog()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 StandardDialog";
        P: Page "NB2 StandardDialog";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(8, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure R_ConfirmationDialog()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 ConfirmationDialog";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(9, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 ConfirmationDialog", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure V_ConfirmationDialog()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 ConfirmationDialog";
        P: Page "NB2 ConfirmationDialog";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(10, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure XCard_R_Open()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(11, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 XCard", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XCard_R_Action()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(12, false, Row);
        T.Trap();
        Page.Run(Page::"NB2 XCard", Row);
        T.ExtBind.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XCard_V_Open()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        P: Page "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(13, true, Row);
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XCard_V_Action()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        P: Page "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(14, false, Row);
        T.Trap();
        P.Run();
        T.ExtBind.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XCard_V_HoldBeforeRun()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        P: Page "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(15, false, Row);
        P.ExtHold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    [Test]
    procedure XList_R_Open()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XList";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(16, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 XList", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XList_R_Action()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XList";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(17, false, Row);
        T.Trap();
        Page.Run(Page::"NB2 XList", Row);
        T.ExtBind.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XList_V_Open()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XList";
        P: Page "NB2 XList";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(18, true, Row);
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XList_V_Action()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XList";
        P: Page "NB2 XList";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(19, false, Row);
        T.Trap();
        P.Run();
        T.ExtBind.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure XList_V_HoldBeforeRun()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XList";
        P: Page "NB2 XList";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(20, false, Row);
        P.ExtHold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;

    // A page type no cell measured: the runner keeps main's result, the binding stays after the close.
    [Test]
    procedure CardPart_R_KeepsMain()
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 CardPart";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(22, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 CardPart", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;SUB;');
    end;

    [Test]
    procedure XCard_HelperClosedAndReturned()
    var
        Pub: Codeunit "NB2 Pub";
    begin
        OpenAndCloseXCard(21);
        Pub.Raise('returned');
        Check('open;SUB;returned;');
    end;

    local procedure OpenAndCloseXCard(Cell: Integer)
    var
        Row: Record "NB2 Row";
        T: TestPage "NB2 XCard";
        Pub: Codeunit "NB2 Pub";
    begin
        Start(Cell, true, Row);
        T.Trap();
        Page.Run(Page::"NB2 XCard", Row);
        Pub.Raise('open');
        T.Close();
    end;
}

// A CardPart's global and its page extension's global, on every host page type (hosts: CardPartHosts.al).
// Per host: _A TestPage.Close (end 1) and the helper's return (end 3), _B the pages stay open at the end of the test
// (end 4), _C the next test, which checks the log of all three.
codeunit 79020 "NB3 CardPart Host Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 Log";
        Pub: Codeunit "NB3 Pub";

    local procedure OpenCard(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP Card"; var T: TestPage "NB3 CP Card")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(1, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP Card", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndCard(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP Card";
        T: TestPage "NB3 CP Card";
    begin
        OpenCard(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure Card_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do begin
            EndCard(Combo, 1);
            Pub.Raise('x');
            EndCard(Combo, 3);
            Pub.Raise('x');
        end;
    end;

    [Test]
    procedure Card_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10, P11, P12 : Page "NB3 CP Card";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T11, T12 : TestPage "NB3 CP Card";
    begin
        OpenCard(1, 4, P1, T1);
        OpenCard(2, 4, P2, T2);
        OpenCard(3, 4, P3, T3);
        OpenCard(4, 4, P4, T4);
        OpenCard(5, 4, P5, T5);
        OpenCard(6, 4, P6, T6);
        OpenCard(7, 4, P7, T7);
        OpenCard(8, 4, P8, T8);
        OpenCard(9, 4, P9, T9);
        OpenCard(10, 4, P10, T10);
        OpenCard(11, 4, P11, T11);
        OpenCard(12, 4, P12, T12);
    end;

    [Test]
    procedure Card_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(1);
    end;

    local procedure OpenList(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP List"; var T: TestPage "NB3 CP List")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(2, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP List", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndList(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP List";
        T: TestPage "NB3 CP List";
    begin
        OpenList(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure List_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do begin
            EndList(Combo, 1);
            Pub.Raise('x');
            EndList(Combo, 3);
            Pub.Raise('x');
        end;
    end;

    [Test]
    procedure List_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10, P11, P12 : Page "NB3 CP List";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T11, T12 : TestPage "NB3 CP List";
    begin
        OpenList(1, 4, P1, T1);
        OpenList(2, 4, P2, T2);
        OpenList(3, 4, P3, T3);
        OpenList(4, 4, P4, T4);
        OpenList(5, 4, P5, T5);
        OpenList(6, 4, P6, T6);
        OpenList(7, 4, P7, T7);
        OpenList(8, 4, P8, T8);
        OpenList(9, 4, P9, T9);
        OpenList(10, 4, P10, T10);
        OpenList(11, 4, P11, T11);
        OpenList(12, 4, P12, T12);
    end;

    [Test]
    procedure List_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(2);
    end;

    local procedure OpenDocument(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP Document"; var T: TestPage "NB3 CP Document")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(3, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP Document", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndDocument(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP Document";
        T: TestPage "NB3 CP Document";
    begin
        OpenDocument(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure Document_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do begin
            EndDocument(Combo, 1);
            Pub.Raise('x');
            EndDocument(Combo, 3);
            Pub.Raise('x');
        end;
    end;

    [Test]
    procedure Document_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10, P11, P12 : Page "NB3 CP Document";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T11, T12 : TestPage "NB3 CP Document";
    begin
        OpenDocument(1, 4, P1, T1);
        OpenDocument(2, 4, P2, T2);
        OpenDocument(3, 4, P3, T3);
        OpenDocument(4, 4, P4, T4);
        OpenDocument(5, 4, P5, T5);
        OpenDocument(6, 4, P6, T6);
        OpenDocument(7, 4, P7, T7);
        OpenDocument(8, 4, P8, T8);
        OpenDocument(9, 4, P9, T9);
        OpenDocument(10, 4, P10, T10);
        OpenDocument(11, 4, P11, T11);
        OpenDocument(12, 4, P12, T12);
    end;

    [Test]
    procedure Document_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(3);
    end;

    local procedure OpenListPlus(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP ListPlus"; var T: TestPage "NB3 CP ListPlus")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(4, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP ListPlus", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndListPlus(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP ListPlus";
        T: TestPage "NB3 CP ListPlus";
    begin
        OpenListPlus(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure ListPlus_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do begin
            EndListPlus(Combo, 1);
            Pub.Raise('x');
            EndListPlus(Combo, 3);
            Pub.Raise('x');
        end;
    end;

    [Test]
    procedure ListPlus_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10, P11, P12 : Page "NB3 CP ListPlus";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T11, T12 : TestPage "NB3 CP ListPlus";
    begin
        OpenListPlus(1, 4, P1, T1);
        OpenListPlus(2, 4, P2, T2);
        OpenListPlus(3, 4, P3, T3);
        OpenListPlus(4, 4, P4, T4);
        OpenListPlus(5, 4, P5, T5);
        OpenListPlus(6, 4, P6, T6);
        OpenListPlus(7, 4, P7, T7);
        OpenListPlus(8, 4, P8, T8);
        OpenListPlus(9, 4, P9, T9);
        OpenListPlus(10, 4, P10, T10);
        OpenListPlus(11, 4, P11, T11);
        OpenListPlus(12, 4, P12, T12);
    end;

    [Test]
    procedure ListPlus_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(4);
    end;

    local procedure OpenWorksheet(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP Worksheet"; var T: TestPage "NB3 CP Worksheet")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(5, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP Worksheet", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndWorksheet(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP Worksheet";
        T: TestPage "NB3 CP Worksheet";
    begin
        OpenWorksheet(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure Worksheet_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do begin
            EndWorksheet(Combo, 1);
            Pub.Raise('x');
            EndWorksheet(Combo, 3);
            Pub.Raise('x');
        end;
    end;

    [Test]
    procedure Worksheet_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P8, P9, P10, P11, P12 : Page "NB3 CP Worksheet";
        T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T11, T12 : TestPage "NB3 CP Worksheet";
    begin
        OpenWorksheet(1, 4, P1, T1);
        OpenWorksheet(2, 4, P2, T2);
        OpenWorksheet(3, 4, P3, T3);
        OpenWorksheet(4, 4, P4, T4);
        OpenWorksheet(5, 4, P5, T5);
        OpenWorksheet(6, 4, P6, T6);
        OpenWorksheet(7, 4, P7, T7);
        OpenWorksheet(8, 4, P8, T8);
        OpenWorksheet(9, 4, P9, T9);
        OpenWorksheet(10, 4, P10, T10);
        OpenWorksheet(11, 4, P11, T11);
        OpenWorksheet(12, 4, P12, T12);
    end;

    [Test]
    procedure Worksheet_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(5);
    end;

    local procedure OpenNavigate(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP NavigatePage"; var T: TestPage "NB3 CP NavigatePage")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(6, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP NavigatePage", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndNavigate(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP NavigatePage";
        T: TestPage "NB3 CP NavigatePage";
    begin
        OpenNavigate(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure NavigatePage_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do
            if Log.PartBinds(6, Combo) then begin
                EndNavigate(Combo, 1);
                Pub.Raise('x');
                EndNavigate(Combo, 3);
                Pub.Raise('x');
            end;
    end;

    [Test]
    procedure NavigatePage_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P10 : Page "NB3 CP NavigatePage";
        T1, T2, T3, T4, T5, T6, T7, T10 : TestPage "NB3 CP NavigatePage";
    begin
        OpenNavigate(1, 4, P1, T1);
        OpenNavigate(2, 4, P2, T2);
        OpenNavigate(3, 4, P3, T3);
        OpenNavigate(4, 4, P4, T4);
        OpenNavigate(5, 4, P5, T5);
        OpenNavigate(6, 4, P6, T6);
        OpenNavigate(7, 4, P7, T7);
        OpenNavigate(10, 4, P10, T10);
    end;

    [Test]
    procedure NavigatePage_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(6);
    end;

    local procedure OpenStdDialog(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP StandardDialog"; var T: TestPage "NB3 CP StandardDialog")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(7, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP StandardDialog", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndStdDialog(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP StandardDialog";
        T: TestPage "NB3 CP StandardDialog";
    begin
        OpenStdDialog(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure StandardDialog_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do
            if Log.PartBinds(7, Combo) then begin
                EndStdDialog(Combo, 1);
                Pub.Raise('x');
                EndStdDialog(Combo, 3);
                Pub.Raise('x');
            end;
    end;

    [Test]
    procedure StandardDialog_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P10 : Page "NB3 CP StandardDialog";
        T1, T2, T3, T4, T5, T6, T7, T10 : TestPage "NB3 CP StandardDialog";
    begin
        OpenStdDialog(1, 4, P1, T1);
        OpenStdDialog(2, 4, P2, T2);
        OpenStdDialog(3, 4, P3, T3);
        OpenStdDialog(4, 4, P4, T4);
        OpenStdDialog(5, 4, P5, T5);
        OpenStdDialog(6, 4, P6, T6);
        OpenStdDialog(7, 4, P7, T7);
        OpenStdDialog(10, 4, P10, T10);
    end;

    [Test]
    procedure StandardDialog_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(7);
    end;

    local procedure OpenConfirm(Combo: Integer; EndNo: Integer; var P: Page "NB3 CP ConfirmationDialog"; var T: TestPage "NB3 CP ConfirmationDialog")
    var
        Row: Record "NB3 Row";
    begin
        Log.StartCardPartCell(8, Combo, EndNo, Row);
        if Log.PartMode() = 1 then
            P.HoldInPart();
        T.Trap();
        if Log.PartMode() = 2 then
            Page.Run(Page::"NB3 CP ConfirmationDialog", Row)
        else
            P.Run();
        Pub.Raise('o');
    end;

    local procedure EndConfirm(Combo: Integer; EndNo: Integer)
    var
        P: Page "NB3 CP ConfirmationDialog";
        T: TestPage "NB3 CP ConfirmationDialog";
    begin
        OpenConfirm(Combo, EndNo, P, T);
        if EndNo = 1 then
            T.Close();
    end;

    [Test]
    procedure ConfirmationDialog_A_Ends()
    var
        Combo: Integer;
    begin
        for Combo := 1 to 12 do
            if Log.PartBinds(8, Combo) then begin
                EndConfirm(Combo, 1);
                Pub.Raise('x');
                EndConfirm(Combo, 3);
                Pub.Raise('x');
            end;
    end;

    [Test]
    procedure ConfirmationDialog_B_Open()
    var
        P1, P2, P3, P4, P5, P6, P7, P10 : Page "NB3 CP ConfirmationDialog";
        T1, T2, T3, T4, T5, T6, T7, T10 : TestPage "NB3 CP ConfirmationDialog";
    begin
        OpenConfirm(1, 4, P1, T1);
        OpenConfirm(2, 4, P2, T2);
        OpenConfirm(3, 4, P3, T3);
        OpenConfirm(4, 4, P4, T4);
        OpenConfirm(5, 4, P5, T5);
        OpenConfirm(6, 4, P6, T6);
        OpenConfirm(7, 4, P7, T7);
        OpenConfirm(10, 4, P10, T10);
    end;

    [Test]
    procedure ConfirmationDialog_C_Next()
    begin
        Log.SetListing(true);
        Pub.Raise('next=');
        Log.CardPartCheck(8);
    end;
}

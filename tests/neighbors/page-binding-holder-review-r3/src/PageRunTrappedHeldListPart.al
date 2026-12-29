// A List page used as a part holds a manual binding (a global of the part, or of its page extension), on every root page
// type and in both areas of the host. The cell numbering is in PageRunTrappedHeldListPartObjects.al.
codeunit 94263 "PTL Held List Part Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "PTL Log";
        Pub: Codeunit "PTL Pub";

    local procedure NothingHeard()
    var
        Heard: Text;
    begin
        Log.SetListing(true);
        Pub.Raise('');
        Heard := Log.Take();
        Log.SetListing(false);
        if Heard <> '' then
            Error('still bound: %1', Heard);
    end;

    local procedure Open1(Cell: Integer; var P: Page "PTL Card Host"; var T: TestPage "PTL Card Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL Card Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End1(Cell: Integer)
    var
        P: Page "PTL Card Host";
        T: TestPage "PTL Card Host";
    begin
        Open1(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends1(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(1, I, Gaps);
            if Cell <> 0 then begin
                End1(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End1(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen1()
    var
        P: array[64] of Page "PTL Card Host";
        T: array[64] of TestPage "PTL Card Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(1, I, false);
            if Cell <> 0 then begin
                Open1(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure Card_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends1(false);
    end;

    [Test]
    procedure Card_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen1();
    end;

    [Test]
    procedure Card_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open2(Cell: Integer; var P: Page "PTL List Host"; var T: TestPage "PTL List Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL List Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End2(Cell: Integer)
    var
        P: Page "PTL List Host";
        T: TestPage "PTL List Host";
    begin
        Open2(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends2(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(2, I, Gaps);
            if Cell <> 0 then begin
                End2(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End2(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen2()
    var
        P: array[64] of Page "PTL List Host";
        T: array[64] of TestPage "PTL List Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(2, I, false);
            if Cell <> 0 then begin
                Open2(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure List_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends2(false);
    end;

    [Test]
    procedure List_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen2();
    end;

    [Test]
    procedure List_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open3(Cell: Integer; var P: Page "PTL ListPlus Host"; var T: TestPage "PTL ListPlus Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL ListPlus Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End3(Cell: Integer)
    var
        P: Page "PTL ListPlus Host";
        T: TestPage "PTL ListPlus Host";
    begin
        Open3(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends3(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(3, I, Gaps);
            if Cell <> 0 then begin
                End3(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End3(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen3()
    var
        P: array[64] of Page "PTL ListPlus Host";
        T: array[64] of TestPage "PTL ListPlus Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(3, I, false);
            if Cell <> 0 then begin
                Open3(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure ListPlus_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends3(false);
    end;

    [Test]
    procedure ListPlus_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen3();
    end;

    [Test]
    procedure ListPlus_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open4(Cell: Integer; var P: Page "PTL Document Host"; var T: TestPage "PTL Document Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL Document Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End4(Cell: Integer)
    var
        P: Page "PTL Document Host";
        T: TestPage "PTL Document Host";
    begin
        Open4(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends4(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(4, I, Gaps);
            if Cell <> 0 then begin
                End4(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End4(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen4()
    var
        P: array[64] of Page "PTL Document Host";
        T: array[64] of TestPage "PTL Document Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(4, I, false);
            if Cell <> 0 then begin
                Open4(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure Document_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends4(false);
    end;

    [Test]
    procedure Document_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen4();
    end;

    [Test]
    procedure Document_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open5(Cell: Integer; var P: Page "PTL Worksheet Host"; var T: TestPage "PTL Worksheet Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL Worksheet Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End5(Cell: Integer)
    var
        P: Page "PTL Worksheet Host";
        T: TestPage "PTL Worksheet Host";
    begin
        Open5(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends5(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(5, I, Gaps);
            if Cell <> 0 then begin
                End5(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End5(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen5()
    var
        P: array[64] of Page "PTL Worksheet Host";
        T: array[64] of TestPage "PTL Worksheet Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(5, I, false);
            if Cell <> 0 then begin
                Open5(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure Worksheet_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends5(false);
    end;

    [Test]
    procedure Worksheet_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen5();
    end;

    [Test]
    procedure Worksheet_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open6(Cell: Integer; var P: Page "PTL Navigate Host"; var T: TestPage "PTL Navigate Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL Navigate Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End6(Cell: Integer)
    var
        P: Page "PTL Navigate Host";
        T: TestPage "PTL Navigate Host";
    begin
        Open6(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends6(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(6, I, Gaps);
            if Cell <> 0 then begin
                End6(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End6(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen6()
    var
        P: array[64] of Page "PTL Navigate Host";
        T: array[64] of TestPage "PTL Navigate Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(6, I, false);
            if Cell <> 0 then begin
                Open6(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure NavigatePage_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends6(false);
    end;

    [Test]
    procedure NavigatePage_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen6();
    end;

    [Test]
    procedure NavigatePage_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open7(Cell: Integer; var P: Page "PTL StdDialog Host"; var T: TestPage "PTL StdDialog Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL StdDialog Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End7(Cell: Integer)
    var
        P: Page "PTL StdDialog Host";
        T: TestPage "PTL StdDialog Host";
    begin
        Open7(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends7(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(7, I, Gaps);
            if Cell <> 0 then begin
                End7(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End7(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen7()
    var
        P: array[64] of Page "PTL StdDialog Host";
        T: array[64] of TestPage "PTL StdDialog Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(7, I, false);
            if Cell <> 0 then begin
                Open7(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure StandardDialog_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends7(false);
    end;

    [Test]
    procedure StandardDialog_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen7();
    end;

    [Test]
    procedure StandardDialog_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;

    local procedure Open8(Cell: Integer; var P: Page "PTL Confirm Host"; var T: TestPage "PTL Confirm Host")
    var
        Row: Record "PTL Row";
        Mode: Integer;
    begin
        Mode := ((Cell div 10) mod 10 - 1) mod 4;
        Log.Start(Cell);
        Row.Get(1);
        if Mode = 0 then
            P.HoldInPart();
        T.Trap();
        if Mode in [1, 3] then
            Page.Run(Page::"PTL Confirm Host", Row)
        else
            P.Run();
        if Mode = 3 then
            T.GoCtl.SetValue('go');
        Pub.Raise('o');
    end;

    local procedure End8(Cell: Integer)
    var
        P: Page "PTL Confirm Host";
        T: TestPage "PTL Confirm Host";
    begin
        Open8(Cell, P, T);
        if Cell mod 10 = 1 then
            T.Close();
    end;

    local procedure Ends8(Gaps: Boolean)
    var
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(8, I, Gaps);
            if Cell <> 0 then begin
                End8(Cell + 1);
                Pub.Raise('x');
                Log.Check(Cell + 1, Log.Take());
                End8(Cell + 3);
                Pub.Raise('x');
                Log.Check(Cell + 3, Log.Take());
            end;
        end;
        Log.Report();
    end;

    local procedure LeftOpen8()
    var
        P: array[64] of Page "PTL Confirm Host";
        T: array[64] of TestPage "PTL Confirm Host";
        I: Integer;
        Cell: Integer;
    begin
        for I := 1 to 64 do begin
            Cell := Log.At(8, I, false);
            if Cell <> 0 then begin
                Open8(Cell + 4, P[I], T[I]);
                Log.Check(Cell + 4, Log.Take());
            end;
        end;
        Log.Report();
    end;

    [Test]
    procedure ConfirmationDialog_ListAsPart_CloseAndHelperReturnEndIt()
    begin
        Ends8(false);
    end;

    [Test]
    procedure ConfirmationDialog_ListAsPart_LeftOpenAtTestEnd()
    begin
        LeftOpen8();
    end;

    [Test]
    procedure ConfirmationDialog_ListAsPart_NotSeenByTheNextTest()
    begin
        NothingHeard();
    end;
}

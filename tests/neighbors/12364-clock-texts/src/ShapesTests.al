codeunit 50002 "NB Clock Shapes Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure Lookup_RequestPageWithTableEmptyText()
    begin
        Rows();
        Report.RunModal(Report::"NB Clock Request Table");
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Request: TestRequestPage "NB Clock Request Table")
    begin
        asserterror Request.T.Lookup();
        if StrPos(GetLastErrorText(), 'is not an acceptable value') = 0 then
            Error(GetLastErrorText());
        Request.Cancel().Invoke();
    end;

    [Test]
    procedure Lookup_ListRepeaterVariable()
    var
        P: TestPage "NB Clock List Vars";
    begin
        Rows();
        P.OpenEdit();
        asserterror P.GT.Lookup();
        if StrPos(GetLastErrorText(), 'is not an acceptable value') = 0 then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Lookup_CardFieldRefused()
    var
        Log: Codeunit "CTX Clock Route Log";
        P: TestPage "CTX Clock Route Card";
    begin
        OpenCard(P);
        Log.Reset('12:34');
        asserterror P.T.Lookup();
    end;

    [Test]
    procedure Typed_FourBlanks()
    begin
        Reads('03/05/25    12.34', CreateDateTime(20250305D, 123400T));
    end;

    [Test]
    procedure Typed_IsoDate()
    begin
        Reads('2025-03-05 12.34', CreateDateTime(20250305D, 123400T));
    end;

    [Test]
    procedure Typed_TabAlone()
    var
        Tab: Char;
    begin
        Tab := 9;
        Reads('03/05/25' + Format(Tab) + '12.34', CreateDateTime(20250305D, 000000T));
    end;

    [Test]
    procedure Typed_BlankAndTwoTabsKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('03/05/25 ' + Format(Tab) + Format(Tab) + '12.34');
    end;

    [Test]
    procedure Typed_BlankAfterTabKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('03/05/25 ' + Format(Tab) + ' 12.34');
    end;

    [Test]
    procedure Typed_TabAfterTwoBlanksKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('03/05/25  ' + Format(Tab) + '12.34');
    end;

    [Test]
    procedure Typed_DashDateTwoBlanksKeepsMain()
    begin
        KeepsMain('3-5-25  12.34');
    end;

    [Test]
    procedure Typed_DashDateTabAloneKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('3-5-25' + Format(Tab) + '12.34');
    end;

    [Test]
    procedure Typed_DotDateTabAloneKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('3.5.25' + Format(Tab) + '12.34');
    end;

    [Test]
    procedure Typed_DateWordTabAloneKeepsMain()
    var
        Tab: Char;
    begin
        Tab := 9;
        KeepsMain('t' + Format(Tab) + '1234');
    end;

    [Test]
    procedure Typed_TodayWordKeepsMain()
    begin
        KeepsMain('today 12.34');
    end;

    [Test]
    procedure Typed_NoBlankTwoDigitYear()
    begin
        Reads('03/05/2512.34', CreateDateTime(25120305D, 000000T));
    end;

    [Test]
    procedure Typed_ShortDateDotClock()
    begin
        Reads('030525 12.34', CreateDateTime(20250305D, 123400T));
    end;

    [Test]
    procedure Typed_ShortDateOtherClockKeepsMain()
    begin
        KeepsMain('030525 1706');
    end;

    [Test]
    procedure Typed_WithoutDateDayOfMonth()
    begin
        Reads('9', CreateDateTime(DMY2Date(9, Date2DMY(WorkDate(), 2), Date2DMY(WorkDate(), 3)), 000000T));
    end;

    [Test]
    procedure Typed_WithoutDateColonIsDate()
    begin
        Reads('9:05', CreateDateTime(DMY2Date(5, 9, Date2DMY(Today(), 3)), 000000T));
    end;

    [Test]
    procedure Typed_TimeFourDecimalsRefused()
    var
        P: TestPage "CTX Clock Route Card";
    begin
        OpenCard(P);
        asserterror P.T.SetValue('23:59:59.9999');
        if StrPos(GetLastErrorText(), 'evaluated into type Time') = 0 then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Typed_TimeHour24Refused()
    var
        P: TestPage "CTX Clock Route Card";
    begin
        OpenCard(P);
        asserterror P.T.SetValue('24:00');
        if StrPos(GetLastErrorText(), 'evaluated into type Time') = 0 then
            Error(GetLastErrorText());
    end;

    local procedure KeepsMain(Txt: Text)
    var
        P: TestPage "CTX Clock Route Card";
    begin
        OpenCard(P);
        asserterror P.DT.SetValue(Txt);
        Error(GetLastErrorText());
    end;

    local procedure Rows()
    var
        R: Record "CTX Clock Route";
    begin
        R.DeleteAll();
        R.Code := 'A';
        R.DT := CreateDateTime(20240101D, 010101T);
        R.Insert();
        R.Code := 'B';
        R.Insert();
        Commit();
    end;

    local procedure OpenCard(var P: TestPage "CTX Clock Route Card")
    var
        R: Record "CTX Clock Route";
    begin
        Rows();
        R.Get('A');
        P.OpenEdit();
        P.GoToRecord(R);
    end;

    local procedure Reads(Txt: Text; Expected: DateTime)
    var
        R: Record "CTX Clock Route";
        P: TestPage "CTX Clock Route Card";
    begin
        OpenCard(P);
        P.DT.SetValue(Txt);
        P.Close();
        R.Get('A');
        if R.DT <> Expected then
            Error('%1 read as %2', Txt, R.DT);
    end;
}

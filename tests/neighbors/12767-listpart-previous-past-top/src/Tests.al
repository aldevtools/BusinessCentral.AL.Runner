codeunit 60010 "NB RFW Walk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Walker: Codeunit "NB RFW Walker";
        Script: Text;
        Out: Text;

    local procedure Initialize(NewScript: Text; LastDayNo: Integer; StartDayNo: Integer; Rows: Integer)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        if Rows = 2 then begin
            HostRow.Code := 'B';
            HostRow.Insert();
        end;
        Walker.SetDays(LastDayNo, StartDayNo);
        Script := NewScript;
        Out := '';
    end;

    local procedure DrivePlain(var P: TestPage "NB RFW Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'H':
                    Note('H=' + Format(P.Next()) + ':' + P.Lines."Day No.".Value());
                'D':
                    P.Edit().Invoke();
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure Note(Entry: Text)
    begin
        Out += Entry + ' [' + Walker.Take() + '] ';
    end;

    local procedure RunPlain(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerPlain(var P: TestPage "NB RFW Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.OK().Invoke();
    end;

    local procedure DriveQuiet(var P: TestPage "NB RFW Quiet Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunQuiet(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Quiet Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerQuiet(var P: TestPage "NB RFW Quiet Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveQuiet(P);
        P.OK().Invoke();
    end;

    local procedure DriveExt(var P: TestPage "NB RFW Ext Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunExt(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Ext Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerExt(var P: TestPage "NB RFW Ext Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveExt(P);
        P.OK().Invoke();
    end;

    local procedure DriveCard(var P: TestPage "NB RFW Card Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunCard(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Card Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerCard(var P: TestPage "NB RFW Card Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveCard(P);
        P.OK().Invoke();
    end;

    local procedure DriveClose(var P: TestPage "NB RFW Close Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunClose(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Close Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerClose(var P: TestPage "NB RFW Close Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveClose(P);
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('HandlerDesc')]
    procedure DescPart_Walk()
    begin
        Initialize('A,P41', 200, 100, 1);
        RunDesc(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerDesc')]
    procedure DescPart_ShortRefill()
    begin
        Initialize('L2,P2', 200, 100, 1);
        RunDesc(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerList')]
    procedure ListPart_Walk()
    begin
        Initialize('A,P41', 200, 100, 1);
        RunList(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerList')]
    procedure ListPart_ShortRefill()
    begin
        Initialize('L2,P2', 200, 100, 1);
        RunList(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure FewRows_AfterPartUpdate()
    begin
        Initialize('L50,C,P4', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerClose')]
    procedure Walk_CloseTriggerHost()
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        RunClose(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_AfterLateHostMove()
    begin
        Initialize('A,N17,P17,H,P39,N1', 200, 100, 2);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure FewRows_ViewThenEdit()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('D,L50,P4', 200, 100, 1);
        P.OpenView();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerCard')]
    procedure Walk_CardHost()
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        RunCard(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_AfterReadOn()
    begin
        Initialize('A,N25,P45', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_StopOnTopHeld()
    begin
        Initialize('A,P20,N1', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_OneWindowAndClose()
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_19RowsAbove()
    begin
        Initialize('A,P41', 200, 40, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerQuiet')]
    procedure Walk_NoRefill_OpenOnly()
    begin
        Initialize('P30,N1', 200, 100, 1);
        RunQuiet(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerExt')]
    procedure Walk_ExtensionPart()
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        RunExt(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure Walk_OpenEdit()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        P.OpenEdit();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure Walk_OpenView()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('A,P39,N1', 200, 100, 1);
        P.OpenView();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure FewRows_Previous()
    begin
        Initialize('L50,P3,N1,P2', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure FewRows_OpenView()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('L50,P4', 200, 100, 1);
        P.OpenView();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerQuiet')]
    procedure FewRows_QuietHost()
    begin
        Initialize('L50,P4', 200, 100, 1);
        RunQuiet(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_PlainPrevious()
    begin
        Initialize('P2', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerQuiet')]
    procedure Close_QuietHost()
    begin
        Initialize('P2', 200, 100, 1);
        RunQuiet(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_OnePrevious()
    begin
        Initialize('P1', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_ThreePrevious()
    begin
        Initialize('P3', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_NoMove()
    begin
        Initialize('', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_AfterNext()
    begin
        Initialize('N2', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_AfterFirst()
    begin
        Initialize('P2,F', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_AfterAction()
    begin
        Initialize('C,P2', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_TwoHostRows()
    begin
        Initialize('P2', 200, 100, 2);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Close_NoFilter()
    begin
        Initialize('P2', 200, 100, 1);
        RunPlain(false);
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure Close_OpenView()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('P2', 200, 100, 1);
        P.OpenView();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    procedure Close_OpenEdit()
    var
        P: TestPage "NB RFW Host";
    begin
        Initialize('P2', 200, 100, 1);
        P.OpenEdit();
        Note('open:' + P.Lines."Day No.".Value());
        DrivePlain(P);
        P.Close();
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_SecondWindow()
    begin
        Initialize('A,P41', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_ThenFirst()
    begin
        Initialize('A,P25,F', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_ThenLast()
    begin
        Initialize('A,P25,E', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_ThenNextToTheEnd()
    begin
        Initialize('A,P25,N60', 200, 100, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_20RowsAbove()
    begin
        Initialize('A,P41', 200, 41, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    [Test]
    [HandlerFunctions('HandlerPlain')]
    procedure Walk_21RowsAbove()
    begin
        Initialize('A,P41', 200, 42, 1);
        RunPlain(true);
        Note('closed');
        Error(Out);
    end;

    local procedure DriveDesc(var P: TestPage "NB RFW Desc Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'H':
                    Note('H=' + Format(P.Next()) + ':' + P.Lines."Day No.".Value());
                'D':
                    P.Edit().Invoke();
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunDesc(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW Desc Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerDesc(var P: TestPage "NB RFW Desc Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveDesc(P);
        P.OK().Invoke();
    end;

    local procedure DriveList(var P: TestPage "NB RFW List Host")
    var
        Op: Text;
        Count: Integer;
        i: Integer;
        Result: Boolean;
    begin
        foreach Op in Script.Split(',') do
            case CopyStr(Op, 1, 1) of
                'H':
                    Note('H=' + Format(P.Next()) + ':' + P.Lines."Day No.".Value());
                'D':
                    P.Edit().Invoke();
                'L':
                    P.PeriodLen.SetValue(CopyStr(Op, 2));
                'A':
                    P.Again.SetValue(true);
                'C':
                    P.AskUpdateAction.Invoke();
                'P', 'N':
                    begin
                        Evaluate(Count, CopyStr(Op, 2));
                        for i := 1 to Count do begin
                            if CopyStr(Op, 1, 1) = 'P' then
                                Result := P.Lines.Previous()
                            else
                                Result := P.Lines.Next();
                        end;
                        Note(Op + '=' + Format(Result) + ':' + P.Lines."Day No.".Value());
                    end;
                'F':
                    Note('F=' + Format(P.Lines.First()) + ':' + P.Lines."Day No.".Value());
                'E':
                    Note('E=' + Format(P.Lines.Last()) + ':' + P.Lines."Day No.".Value());
            end;
    end;

    local procedure RunList(Filtered: Boolean)
    var
        HostRow: Record "NB RFW Host Row";
    begin
        HostRow.Get('A');
        if Filtered then
            HostRow.SetRange(Code, 'A');
        Page.RunModal(Page::"NB RFW List Host", HostRow);
    end;

    [ModalPageHandler]
    procedure HandlerList(var P: TestPage "NB RFW List Host")
    begin
        Note('open:' + P.Lines."Day No.".Value());
        DriveList(P);
        P.OK().Invoke();
    end;
}

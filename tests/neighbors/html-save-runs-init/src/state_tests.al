// The Table_ tests of corpus-pr3119:"H8 Init State Tests": every sequence of six uses on one report variable, compared with
// the state machine `Expected`. Uses: p F() (writes a row), n Run, e Execute(''), h SaveAs Html as a statement, H the same
// with its result used, l SaveAs Xml. A step is <use><result><error><log><rows>; log: i(Own,P) is an OnInitReport run,
// d OnPreDataItem, H the request page handler. Errors: !B 'init boom', !N ReportNoLayout, !U ReportUnsupportedFormat,
// !R ObjectHasAlreadyBeenRun.
codeunit 50133 "HST Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HST Log";

    local procedure Err(): Text
    begin
        if GetLastErrorText() = 'NOERR' then
            exit('');
        if (GetLastErrorCode() = 'Dialog') and (GetLastErrorText() = 'init boom') then
            exit('!B');
        case GetLastErrorCode() of
            'ReportNoLayout':
                exit('!N');
            'ReportUnsupportedFormat':
                exit('!U');
            'ObjectHasAlreadyBeenRun':
                exit('!R');
        end;
        exit('!{' + GetLastErrorCode() + ':' + GetLastErrorText() + '}');
    end;

    local procedure B(V: Boolean): Text
    begin
        if V then
            exit('=T');
        exit('=F');
    end;

    // Kind: 1 Rdlc, 2 RdlcPage, 3 Page. Modes holds the OnInitReport mode of each use.
    local procedure Expected(Kind: Integer; Seq: Text; Modes: Text): Text
    var
        Initialized: Boolean;
        Quitted: Boolean;
        HasRun: Boolean;
        P: Text;
        K: Text;
        Mode: Text;
        Res: Text;
        Error_: Text;
        Trace: Text;
        Rows: Integer;
        Result: Text;
        i: Integer;
    begin
        for i := 1 to StrLen(Seq) do begin
            K := CopyStr(Seq, i, 1);
            Mode := CopyStr(Modes, i, 1);
            Res := '';
            Error_ := '';
            Trace := '';
            Rows := 0;
            if not Initialized then begin
                P := '';
                Trace := 'i(,)';
                if Mode = '1' then
                    Error_ := '!B'
                else begin
                    Initialized := true;
                    Quitted := (Mode = '2') or (Mode = '3');
                    if Mode = '2' then
                        Rows += 1;
                end;
            end;
            if Error_ = '' then
                if K = 'p' then begin
                    P += 'p';
                    Rows += 1;
                    Res := '=o,' + P;
                end else begin
                    if HasRun then begin
                        if K = 'H' then
                            Res := '=F'
                        else
                            Error_ := '!R';
                    end else
                        if Quitted then begin
                            if K = 'H' then
                                Res := '=F';
                        end else
                            case K of
                                'n':
                                    if Kind = 1 then
                                        Trace += 'd'
                                    else
                                        Trace += 'H';
                                'e':
                                    if Kind = 3 then
                                        Error_ := '!N'
                                    else
                                        Trace += 'd';
                                'h':
                                    if Kind = 3 then
                                        Error_ := '!N'
                                    else
                                        Error_ := '!U';
                                'H':
                                    Res := '=F';
                                'l':
                                    Trace += 'd';
                            end;
                    if K <> 'n' then
                        HasRun := true;
                end;
            if K = 'n' then begin
                Initialized := false;
                Quitted := false;
                HasRun := false;
            end;
            Result += K + Res + Error_ + Trace;
            if Rows > 0 then
                Result += '#' + Format(Rows);
            Result += ';';
        end;
        exit(Result);
    end;

    local procedure OpRdlc(var Rep: Report "HST Rdlc"; K: Text; var O: OutStream; var Res: Text)
    begin
        case K of
            'p':
                Res := '=' + Rep.F();
            'n':
                Rep.Run();
            'e':
                Rep.Execute('');
            'h':
                Rep.SaveAs('', ReportFormat::Html, O);
            'H':
                Res := B(Rep.SaveAs('', ReportFormat::Html, O));
            'l':
                Rep.SaveAs('', ReportFormat::Xml, O);
        end;
    end;

    local procedure OpRdlcPage(var Rep: Report "HST RdlcPage"; K: Text; var O: OutStream; var Res: Text)
    begin
        case K of
            'p':
                Res := '=' + Rep.F();
            'n':
                Rep.Run();
            'e':
                Rep.Execute('');
            'h':
                Rep.SaveAs('', ReportFormat::Html, O);
            'H':
                Res := B(Rep.SaveAs('', ReportFormat::Html, O));
            'l':
                Rep.SaveAs('', ReportFormat::Xml, O);
        end;
    end;

    local procedure OpPage(var Rep: Report "HST Page"; K: Text; var O: OutStream; var Res: Text)
    begin
        case K of
            'p':
                Res := '=' + Rep.F();
            'n':
                Rep.Run();
            'e':
                Rep.Execute('');
            'h':
                Rep.SaveAs('', ReportFormat::Html, O);
            'H':
                Res := B(Rep.SaveAs('', ReportFormat::Html, O));
            'l':
                Rep.SaveAs('', ReportFormat::Xml, O);
        end;
    end;

    // All uses of one sequence on a new variable.
    local procedure Sequence(Kind: Integer; Seq: Text; Modes: Text)
    var
        RdlcRep: Report "HST Rdlc";
        RdlcPageRep: Report "HST RdlcPage";
        PageRep: Report "HST Page";
        Row: Record "HST Row";
        TempBlob: Record "HSI Blob" temporary;
        O: OutStream;
        K: Text;
        Res: Text;
        Rows: Text;
        Actual: Text;
        Mode: Integer;
        i: Integer;
    begin
        TempBlob.Data.CreateOutStream(O);
        Log.Take();
        for i := 1 to StrLen(Seq) do begin
            K := CopyStr(Seq, i, 1);
            Evaluate(Mode, CopyStr(Modes, i, 1));
            Log.SetMode(Mode);
            Res := '';
            Rows := '';
            ClearLastError();
            asserterror
            begin
                case Kind of
                    1:
                        OpRdlc(RdlcRep, K, O, Res);
                    2:
                        OpRdlcPage(RdlcPageRep, K, O, Res);
                    3:
                        OpPage(PageRep, K, O, Res);
                end;
                if not Row.IsEmpty() then
                    Rows := '#' + Format(Row.Count());
                Error('NOERR');
            end;
            Actual += K + Res + Err() + Log.Take() + Rows + ';';
        end;
        if Expected(Kind, Seq, Modes) <> Actual then
            Error('%1 modes %2: expected <%3> got <%4>', Seq, Modes, Expected(Kind, Seq, Modes), Actual);
    end;

    // Every sequence with one use of each set, in order. A set of one letter holds that use fixed.
    local procedure Cells(Kind: Integer; Modes: Text; Set1: Text; Set2: Text; Set3: Text; Set4: Text)
    var
        a: Integer;
        b2: Integer;
        c: Integer;
        d: Integer;
    begin
        for a := 1 to StrLen(Set1) do
            for b2 := 1 to StrLen(Set2) do
                for c := 1 to StrLen(Set3) do
                    for d := 1 to StrLen(Set4) do
                        Sequence(Kind, CopyStr(Set1, a, 1) + CopyStr(Set2, b2, 1) + CopyStr(Set3, c, 1) + CopyStr(Set4, d, 1), Modes);
    end;

    local procedure Three(Kind: Integer; Modes: Text)
    var
        a: Integer;
        b2: Integer;
        c: Integer;
        U: Text;
    begin
        U := 'pnehHl';
        for a := 1 to StrLen(U) do
            for b2 := 1 to StrLen(U) do
                for c := 1 to StrLen(U) do
                    Sequence(Kind, CopyStr(U, a, 1) + CopyStr(U, b2, 1) + CopyStr(U, c, 1), Modes);
    end;

    // The uses that can follow a row written before the Quit: BC stops the transaction at a Run with a request page.
    local procedure AfterRow(Kind: Integer): Text
    begin
        if Kind = 1 then
            exit('pnehHl');
        exit('pehHl');
    end;

    local procedure QuitFirst(Kind: Integer)
    var
        a: Integer;
        b2: Integer;
        U: Text;
        Firsts: Text;
    begin
        Three(Kind, '300');
        U := 'pnehHl';
        Firsts := AfterRow(Kind);
        for a := 1 to StrLen(Firsts) do
            for b2 := 1 to StrLen(U) do
                Sequence(Kind, CopyStr(Firsts, a, 1) + CopyStr(U, b2, 1) + 'p', '200');
    end;

    // The first use raises, the second quits.
    local procedure QuitInRerun(Kind: Integer)
    var
        a: Integer;
        b2: Integer;
        U: Text;
        Seconds: Text;
    begin
        U := 'pnehHl';
        Cells(Kind, '1300', 'p', U, U, U);
        Cells(Kind, '1300', U, U, U, 'p');
        Seconds := AfterRow(Kind);
        for a := 1 to StrLen(Seconds) do
            for b2 := 1 to StrLen(U) do
                Sequence(Kind, 'p' + CopyStr(Seconds, a, 1) + CopyStr(U, b2, 1), '120');
    end;

    [Test]
    procedure Table_Rdlc_Returned()
    begin
        Three(1, '000');
    end;

    [Test]
    procedure Table_Rdlc_RaisedOnce()
    begin
        Three(1, '100');
    end;

    [Test]
    procedure Table_Rdlc_RaisedTwice()
    begin
        Three(1, '110');
    end;

    [Test]
    procedure Table_Rdlc_QuitFirst()
    begin
        QuitFirst(1);
    end;

    [Test]
    procedure Table_Rdlc_QuitInRerun()
    begin
        QuitInRerun(1);
    end;

    [Test]
    [HandlerFunctions('RdlcPageHandler')]
    procedure Table_RdlcPage_Returned()
    begin
        Three(2, '000');
    end;

    [Test]
    [HandlerFunctions('RdlcPageHandler')]
    procedure Table_RdlcPage_RaisedOnce()
    begin
        Three(2, '100');
    end;

    [Test]
    [HandlerFunctions('RdlcPageHandler')]
    procedure Table_RdlcPage_RaisedTwice()
    begin
        Three(2, '110');
    end;

    [Test]
    [HandlerFunctions('RdlcPageHandler')]
    procedure Table_RdlcPage_QuitFirst()
    begin
        QuitFirst(2);
    end;

    [Test]
    [HandlerFunctions('RdlcPageHandler')]
    procedure Table_RdlcPage_QuitInRerun()
    begin
        QuitInRerun(2);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Table_Page_Returned()
    begin
        Three(3, '000');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Table_Page_RaisedOnce()
    begin
        Three(3, '100');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Table_Page_RaisedTwice()
    begin
        Three(3, '110');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Table_Page_QuitFirst()
    begin
        QuitFirst(3);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Table_Page_QuitInRerun()
    begin
        QuitInRerun(3);
    end;

    [RequestPageHandler]
    procedure RdlcPageHandler(var RequestPage: TestRequestPage "HST RdlcPage")
    begin
        Log.Add('H');
        RequestPage.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "HST Page")
    begin
        Log.Add('H');
        RequestPage.Cancel().Invoke();
    end;
}

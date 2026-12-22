codeunit 80630 "NB NRH Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB NRH Log";
        LogPlus: Codeunit "NB NRH Log Plus";
        NrxLog: Codeunit "NB NRX Log";

    local procedure Initialize(Rows: Text)
    var
        Row: Record "NB NRH Row";
    begin
        Row.DeleteAll();
        if Rows = 'R1R3' then
            Log.InsertRows(Row);
        if Rows = 'R1' then begin
            Row.Init();
            Row."No." := 'R1';
            Row.Insert();
        end;
        if Rows = 'R1R2' then begin
            Row.Init();
            Row."No." := 'R1';
            Row.Insert();
            Row.Init();
            Row."No." := 'R2';
            Row.Insert();
        end;
        Log.Clear();
        LogPlus.Clear();
        NrxLog.Clear();
    end;

    // The first Which of a read (=> or =><) is the business of al-runner pull request 10506: it is written as *.
    local procedure Norm(Entries: Text): Text
    begin
        exit(Entries.Replace('F:=><=', 'F:*=').Replace('F:=>=', 'F:*='));
    end;

    local procedure CheckClose(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1; want %2', Got, Want);
    end;

    local procedure Check(Open: Text; Cur: Text; Call: Text; CallLog: Text; After: Text; Want: Text)
    var
        Got: Text;
    begin
        Got := StrSubstNo('open=[%1] cur=[%2] call=[%3] calllog=[%4] after=[%5]', Norm(Open), Cur, Call, Norm(CallLog), After);
        if Got <> Want then
            Error('got %1; want %2', Got, Want);
    end;

    // The cell :400: the part reads as on a host with a row. Served.
    [Test]
    procedure Doc_NoRow_Reads()
    var
        H: TestPage "NB NRH Doc Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :418. Served.
    [Test]
    procedure ListPlus_NoRow_Reads()
    var
        H: TestPage "NB NRH ListPlus Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :436. Served.
    [Test]
    procedure Card_NoRow_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        // The first Which, unmasked: a part that fills its own temporary source.
        if not Open.StartsWith('F:=>=') then
            Error('open %1', Open);
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :550, a Card host whose only trigger is an empty OnOpenPage. Served.
    [Test]
    procedure CardOpen_NoRow_Reads()
    var
        H: TestPage "NB NRH Card Host Open";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :491: the stored part reads its rows from =><. Served.
    [Test]
    procedure Stored_NoRow_Rows()
    var
        H: TestPage "NB NRH Card Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        // The first Which, unmasked: the stored part.
        if not Open.StartsWith('F:=><=') then
            Error('open %1', Open);
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :491 on a Document host: the stored part reads its rows from =><, as on the Card host. Served: the host does
    // not decide the read (corpus PR 2179 NoRowHostCalls.al:1887 - :2374), unmeasured for the stored part (al-runner PR 10724
    // Self-review (a)).
    [Test]
    procedure Stored_DocNoRow_Rows()
    var
        H: TestPage "NB NRH Doc Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :511: =>< finds nothing, then OnNewRecord. Served.
    [Test]
    procedure Stored_NoRow_Empty()
    var
        H: TestPage "NB NRH Card Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=No;W;] cur=[] call=[] calllog=[] after=[]');
    end;

    // The cell :594 (NoRowHostNeighbors.al). Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure Card_NoRow_ThenFirst()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText += Format(H.Lines.First());
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R1]');
    end;

    // The host's filter, then Close: the part keeps R1, which OnAfterGetRecord read last (corpus PR 2231
    // NoRowHostClosePartKinds.al:3470 `''`, this part as NRH).
    [Test]
    procedure Card_NoRow_ThenHostFilterThenClose_ReadsNothing()
    var
        H: TestPage "NB NRH Card Host No Row";
        Got: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Filter.SetFilter("No.", 'H');
        Got := Log.Take() + '|';
        H.Close();
        CheckClose(Got + Log.Take(), '|');
    end;

    // First, then Close: the part stands on R1, which OnAfterGetRecord read last (corpus PR 2231 :3086 `''`).
    [Test]
    procedure Card_NoRow_ThenFirstThenClose_ReadsNothing()
    var
        H: TestPage "NB NRH Card Host No Row";
        Got: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.First();
        Got := Log.Take() + '|';
        H.Close();
        CheckClose(Got + Log.Take(), '|');
    end;

    // The part's filter 'R2..R3', then Close: OnAfterGetRecord read R3 last, the part stands on R2 (corpus PR 2231 :2924
    // `R:R2;`).
    [Test]
    procedure Card_NoRow_ThenSetFilterThenClose_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Got: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Got := Log.Take() + '|';
        H.Close();
        CheckClose(Got + Log.Take(), 'F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;|R:R2;');
    end;

    // Next, then the OK action: OnAfterGetRecord read R1 last, the part stands on R2; the OK logs what the Close logs
    // (corpus PR 2231 :3167 `R:R2;`).
    [Test]
    procedure Card_NoRow_ThenNextThenOK_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Got: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.Next();
        Got := Log.Take() + '|';
        H.OK().Invoke();
        CheckClose(Got + Log.Take(), '|R:R2;');
    end;

    // The part's filter 'R2..R3', then First, then Close: OnAfterGetRecord read R3 last, the part stands on R2 and First
    // reads nothing (corpus PR 2238 NoRowHostCloseMoreCalls.al:1953 `R:R2;`).
    [Test]
    procedure Card_NoRow_ThenSetFilterFirstThenClose_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Got: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Lines.First();
        Got := Log.Take() + '|';
        H.Close();
        CheckClose(Got + Log.Take(), 'F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;|R:R2;');
    end;

    // The stored part over R1, R2, R3: First, Next, then Close: OnAfterGetRecord read R1 last, the part stands on R2 (corpus
    // PR 2238 NoRowHostCloseMoreCalls.al:3161 `R:R2;`).
    [Test]
    procedure Stored_NoRow_ThenFirstNextThenClose_Reads()
    var
        H: TestPage "NB NRH Card Host Stored";
        Got: Text;
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.First();
        H.Lines.Next();
        Got := Log.Take() + '|';
        H.Close();
        CheckClose(Got + Log.Take(), '|R:R2;');
    end;

    // The cell :618. Served. The OK after it: Card_NoRow_ThenNextThenOK_Reads.
    [Test]
    procedure Card_NoRow_ThenNext()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText += Format(H.Lines.Next());
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R2]');
    end;

    // The cell :642. Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure Card_NoRow_ThenLast()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText += Format(H.Lines.Last());
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R3]');
    end;

    // The cell :569: the filter lands from - with no step back. Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure Card_NoRow_ThenSetFilter()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // The cell :666. Served.
    [Test]
    procedure DocRow_ThenSetFilter()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // The control :691: the same on main.
    [Test]
    procedure DocRow_ThenFirst()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText += Format(H.Lines.First());
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R1]');
    end;

    // The cell's host opened once only, with no open and close before: it reads as every open does (corpus PR 2179
    // NoRowHostCalls.al:1887). Served.
    [Test]
    procedure Card_NoRow_FirstOpen_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // A Document host with an empty OnOpenPage: the host is no deciding fact (corpus PR 2179 NoRowHostCalls.al:2015,
    // :2271; PR 2151 NoRowHostNeighborsMore.al:1729). Served.
    [Test]
    procedure DocOpen_NoRow_Reads()
    var
        H: TestPage "NB NRH Doc Host Open";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The part's OnOpenPage does not call FindFirst, so Rec stands on R3: main.
    [Test]
    procedure Card_NoFindFirst()
    var
        H: TestPage "NB NRH Card Host NoFindFirst";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[] cur=[] call=[] calllog=[] after=[]');
    end;

    // The store holds R1 only, with this log (PR 2151 NoRowHostNeighborsMore.al:1784 with its own log; the log is no
    // deciding fact for the stored part's rows). Served.
    [Test]
    procedure Stored_NoRow_OneRow_Reads()
    var
        H: TestPage "NB NRH Card Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=0;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The stored part without OnNewRecord: main.
    [Test]
    procedure StoredNoNew_NoRow_Empty()
    var
        H: TestPage "NB NRH Card Host NoNew";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[] cur=[] call=[] calllog=[] after=[]');
    end;

    // The log codeunit with one more procedure: main.
    [Test]
    procedure LogPlus_Card_NoRow()
    var
        H: TestPage "NB NRH Card Host LogPlus";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        LogPlus.Clear();
        H.OpenView();
        Open := LogPlus.Take();
        // The first Which, unmasked: a part that fills its own temporary source.
        if not Open.StartsWith('F:=>=') then
            Error('open %1', Open);
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[] cur=[] call=[] calllog=[] after=[]');
    end;

    // The filter as the second call on the part, after First, on the row host (PR 2151 NoRowHostNeighborsMore.al:1989,
    // with its own log). Served.
    [Test]
    procedure DocRow_FirstThenSetFilter_Reads()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText += Format(H.Lines.First());
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // A filter that leaves R2 only, on the row host: the filter's value is no deciding fact (corpus PR 2179
    // NoRowHostCalls.al:2705 on a host with no row). Served.
    [Test]
    procedure DocRow_SetFilterOneRow_Reads()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=0;] after=[R2]');
    end;

    // A filter on Name, on the row host (PR 2151 NoRowHostNeighborsMore.al:2017). Served.
    [Test]
    procedure DocRow_SetFilterOnName_Reads()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter(Name, 'bravo|charlie');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // The part with an OnAfterGetCurrRecord: main.
    [Test]
    procedure DocRowCurrRec_SetFilter()
    var
        H: TestPage "NB NRH Doc Host Row CurrRec";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:==Yes;R:R1;C:R1;] cur=[R1] call=[] calllog=[F:*=Yes;R:R2;N:1=1;R:R3;N:1=0;R:R2;N:-1=0;F:==Yes;R:R2;C:R2;] after=[R2]');
    end;

    // The Document host with a row opened once only: which open it is is no deciding fact (corpus PR 2179
    // NoRowHostCalls.al:1887 - :2374). Served.
    [Test]
    procedure DocRow_FirstOpen_SetFilter_Reads()
    var
        H: TestPage "NB NRH Doc Host Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // PR 2151 (0b30e9ca) NoRowHostNeighborsMore.al:1612: the first open of the host and its part reads. Served.
    [Test]
    procedure NrxCard_FirstOpen_Reads()
    var
        H: TestPage "NB NRX Card Host First";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // PR 2151 :1865, its open: the open after the test's OpenView and Close reads. Served.
    [Test]
    procedure NrxCard_Again_Reads()
    var
        H: TestPage "NB NRX Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        // The first Which, unmasked: a part that fills its own temporary source.
        if not Open.StartsWith('F:=>=') then
            Error('open %1', Open);
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The host's first open, its part opened before under another host: which open it is is no deciding fact (corpus PR
    // 2179 NoRowHostCalls.al:1887 - :2374). Served.
    [Test]
    procedure NrxCard_PartOpenedBefore_Reads()
    var
        H: TestPage "NB NRX Card Host Shared B";
        A: TestPage "NB NRX Card Host Shared A";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        A.OpenView();
        A.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // A Document host with no trigger, opened again (corpus PR 2179 NoRowHostCalls.al:2030). Served.
    [Test]
    procedure NrxDoc_Again_Reads()
    var
        H: TestPage "NB NRX Doc Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // PR 2151 :1917: a filter on Name lands at the view's start. Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure NrxCard_SetFilterName_Reads()
    var
        H: TestPage "NB NRX Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter(Name, 'bravo|charlie');
        CallLog := NrxLog.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // The part with OnAfterGetCurrRecord on a Document host with no row: the host is no deciding fact (PR 2151
    // NoRowHostNeighborsMore.al:1941 on the Card host). Served.
    [Test]
    procedure NrxDocCur_NoRow_Reads()
    var
        H: TestPage "NB NRX Doc Host Cur No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:==Yes;R:R1;C:R1;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The cell :436 and its First (:594), with a read of the host's own control before each part read: a read takes no
    // step (review of PR 10724, HIGH 2). Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure Card_NoRow_HostReadThenPartRead()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
        HostNo: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        HostNo := H.HostNo.Value();
        Cur := H.Lines.NoCtl.Value();
        HostNo += H.HostNo.Value();
        CallText += Format(H.Lines.First());
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R1]');
        if HostNo <> '' then
            Error('host shows [%1]', HostNo);
    end;

    // The cell :436, then calls on the host that only read it and its OK: they do not touch the part, so they run as on
    // main (review of PR 10724, HIGH 1). Served.
    [Test]
    procedure Card_NoRow_HostOnlyCalls()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText := Format(H.Editable()) + Format(H.HostNo.Visible()) + Format(H.HostNo.Enabled()) + H.Filter.GetFilter("No.");
        if H.Caption() = '' then
            Error('no caption');
        H.HostNo.AssertEquals('');
        After := H.Lines.NoCtl.Value();
        H.OK().Invoke();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[NoYesYes] calllog=[] after=[R1]');
    end;

    // The cell :436, then calls on the host and the part that only read them: ShowMandatory, ValidationErrorCount,
    // HideValue, the filter's CurrentKey, the part control's Visible and Editable (review of PR 10724, round 3). Served.
    [Test]
    procedure Card_NoRow_ReadOnlyProps()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        CallText := Format(H.HostNo.ShowMandatory()) + Format(H.ValidationErrorCount()) + Format(H.HostNo.HideValue())
            + H.Filter.CurrentKey() + Format(H.Lines.NoCtl.Visible()) + Format(H.Lines.NoCtl.Editable());
        After := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[No0NoNo.YesNo] calllog=[] after=[R1]');
    end;

    // The cell :436, then a write to the store and reads of the part, which is over a temporary table the write cannot
    // change (review of PR 10724, round 3). Served. The Close after a call: Card_NoRow_Then*ThenClose*.
    [Test]
    procedure Card_NoRow_WriteThenPartRead()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
        Row: Record "NB NRH Row";
    begin
        Initialize('none');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        Row."No." := 'W1';
        Row.Insert();
        CallText := Format(H.Lines.NoCtl.Visible());
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[Yes] calllog=[] after=[R1]');
    end;

    // A filter that leaves R2 only after the served open (corpus PR 2179 NoRowHostCalls.al:2705). Served.
    [Test]
    procedure Card_NoRow_ThenSetFilterOneRow_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2');
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=0;] after=[R2]');
    end;

    // First and then Next after the served open (corpus PR 2179 NoRowHostCalls.al:2944, the start of its sequence).
    // Served.
    [Test]
    procedure Card_NoRow_ThenFirstThenNext_Reads()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.First();
        H.Lines.Next();
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[R2]');
    end;

    // First after the served open of the Document host (corpus PR 2179 NoRowHostCalls.al:2991). Served.
    [Test]
    procedure Doc_NoRow_ThenFirst_Reads()
    var
        H: TestPage "NB NRH Doc Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.First();
        CallLog := Log.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[R1]');
    end;

    // A filter that leaves R2 and R3 by another expression (corpus PR 2179 NoRowHostCalls.al:2759). Served.
    [Test]
    procedure NrxCard_SetFilterR2OrR3_Reads()
    var
        H: TestPage "NB NRX Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter("No.", 'R2|R3');
        CallLog := NrxLog.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;] after=[R2]');
    end;

    // A filter on Name leaving R1 and R3: the filter's field and value are no deciding fact (corpus PR 2179
    // NoRowHostCalls.al:2651 - :2813; PR 2151 NoRowHostNeighborsMore.al:1917). Served.
    [Test]
    procedure NrxCard_SetFilterNameOther_Reads()
    var
        H: TestPage "NB NRX Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Lines.Filter.SetFilter(Name, 'alpha|charlie');
        CallLog := NrxLog.Take();
        After := H.Lines.NoCtl.Value();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[F:-=Yes;R:R1;N:1=1;R:R3;N:1=0;] after=[R1]');
    end;

    // The last three open a measured part and log without being served, which marks the log for the rest of its life
    // (unlinked_part.rs `note_unserved_open`), so they run after every served test of this codeunit.
    // The cell's host opened for edit (the cells open it for view): main.
    [Test]
    procedure Card_NoRow_OpenEdit()
    var
        H: TestPage "NB NRH Card Host No Row";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('none');
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1] call=[] calllog=[] after=[]');
    end;

    // The stored part linked by SubPageLink to the host's key: the pinned no row (PartLineBeforeHostKey.al:1797).
    [Test]
    procedure StoredLinked_NoRow_Rows()
    var
        H: TestPage "NB NRH Card Host Linked";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1R3');
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Open := Log.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[W;] cur=[] call=[] calllog=[] after=[]');
    end;

    // The stored part with two rows (measured: none, one, three, sixty): main.
    [Test]
    procedure NrxStored_TwoRows_NoRow()
    var
        H: TestPage "NB NRX Card Host Stored";
        Open: Text;
        Cur: Text;
        CallText: Text;
        CallLog: Text;
        After: Text;
    begin
        Initialize('R1R2');
        H.OpenView();
        H.Close();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        Check(Open, Cur, CallText, CallLog, After, 'open=[W;] cur=[] call=[] calllog=[] after=[]');
    end;
}

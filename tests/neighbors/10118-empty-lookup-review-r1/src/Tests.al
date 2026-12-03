
codeunit 79601 "NR ELK Open Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
        Rev: Record "NR ELK Rev";
    begin
        Hdr.DeleteAll();
        Rev.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
        ClearLastError();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // Key "No.", "Doc Type": validated in key order (corpus PR 1873 :1432).
    [Test]
    [HandlerFunctions('RevCancel')]
    procedure KeyOrder_Rev_RunModal0()
    var
        Rev: Record "NR ELK Rev";
    begin
        Start(false);
        Rev.SetRange("Doc Type", Rev."Doc Type"::Order);
        Rev.SetRange("No.", 'ORD-X');
        if Page.RunModal(0, Rev) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);DT(Order);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A failing first key field validates no later key field (corpus PR 1873 :1516).
    [Test]
    [HandlerFunctions('RevCancel')]
    procedure KeyOrder_Rev_NoFails()
    var
        Rev: Record "NR ELK Rev";
    begin
        Start(false);
        Log.SetFailNo(true);
        Rev.SetRange("Doc Type", Rev."Doc Type"::Order);
        Rev.SetRange("No.", 'ORD-X');
        asserterror if Page.RunModal(0, Rev) = Action::LookupOK then;
        Log.Add(GetLastErrorText());
        Check('Open;V(ORD-X,x=);NR ELK Rev No. validate ORD-X');
    end;

    // Filter group -1 stamps (corpus PR 1873 :1749).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroupMinus1_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(-1);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // Filter group 7 stamps (corpus PR 1873 :1728).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroup7_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(7);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // Filter group 8: not measured, keeps main.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroup8_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(8);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // SetRange with two equal ends stamps (corpus PR 1873 :1770).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure SetRangeEqualEnds_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X', 'ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // BC copies no SetFilter range with equal ends (corpus PR 1873 :1789); the runner stamps it, as main does (known gap).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure SetFilterEqualRange_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetFilter("No.", 'ORD-X..ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;New();AGCR();H(,first=No)');
    end;

    // The statement form on a Worksheet (corpus PR 1873 :1376).
    [Test]
    [HandlerFunctions('WsOK')]
    procedure Statement_Worksheet()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        Page.RunModal(Page::"NR ELK Ws", Hdr);
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(ORD-X)');
    end;

    // The statement Worksheet with a failing validation (corpus PR 1873 :1393).
    [Test]
    [HandlerFunctions('WsOK')]
    procedure Statement_Worksheet_Fails()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Log.SetFailNo(true);
        Hdr.SetRange("No.", 'ORD-X');
        Page.RunModal(Page::"NR ELK Ws", Hdr);
        Log.Add(GetLastErrorText());
        Check('Open;V(ORD-X,x=);H();NR ELK No. validate ORD-X');
    end;

    // The statement Card with a failing validation (corpus PR 1873 :1358).
    [Test]
    [HandlerFunctions('CardOK')]
    procedure Statement_Card_Fails()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Log.SetFailNo(true);
        Hdr.SetRange("No.", 'ORD-X');
        Page.RunModal(Page::"NR ELK Card", Hdr);
        Log.Add(GetLastErrorText());
        Check('Open;V(ORD-X,x=);V(ORD-X,x=);H();NR ELK No. validate ORD-X');
    end;

    // Page.Run of an editable List (corpus PR 1873 :626).
    [Test]
    procedure PageRun_EdList()
    var
        Hdr: Record "NR ELK Hdr";
        TP: TestPage "NR ELK Ed List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        TP.Trap();
        Page.Run(Page::"NR ELK Ed List", Hdr);
        Log.Add('TP(' + TP."No.".Value() + ')');
        TP.Close();
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);TP(ORD-X)');
    end;

    // Page.Run of an editable List with a failing validation (corpus PR 1873 :1410).
    [Test]
    procedure PageRun_EdList_Fails()
    var
        Hdr: Record "NR ELK Hdr";
        TP: TestPage "NR ELK Ed List";
    begin
        Start(false);
        Log.SetFailNo(true);
        Hdr.SetRange("No.", 'ORD-X');
        TP.Trap();
        Page.Run(Page::"NR ELK Ed List", Hdr);
        Log.Add('TP(' + TP."No.".Value() + ')');
        TP.Close();
        Log.Add(GetLastErrorText());
        Check('Open;V(ORD-X,x=);TP();NR ELK No. validate ORD-X');
    end;

    // Page.Run of a read-only List: not measured, keeps main.
    [Test]
    procedure PageRun_ReadOnlyList()
    var
        Hdr: Record "NR ELK Hdr";
        TP: TestPage "NR ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        TP.Trap();
        Page.Run(Page::"NR ELK List", Hdr);
        Log.Add('TP(' + TP."No.".Value() + ')');
        TP.Close();
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);TP()');
    end;

    // Page.Run of an editable List over a hidden row: not measured, keeps main.
    [Test]
    procedure PageRun_EdList_TableWithRows()
    var
        Hdr: Record "NR ELK Hdr";
        TP: TestPage "NR ELK Ed List";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        TP.Trap();
        Page.Run(Page::"NR ELK Ed List", Hdr);
        Log.Add('TP(' + TP."No.".Value() + ')');
        TP.Close();
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);TP(ORD-X)');
    end;

    // Page.RunModal(Id, Rec) and the test's Cancel: the caller's record is not measured (1882 ran Page.RunModal(0, Rec)), keeps main.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalId_TpCancel_Caller()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NR ELK List", Hdr) = Action::LookupOK then;
        Log.Add('caller=' + Show(Hdr));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);caller=Quote/ORD-X//V-ORD-X/N-ORD-X');
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NR ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure RevCancel(var P: TestPage "NR ELK Rev List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure WsOK(var P: TestPage "NR ELK Ws")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOK(var P: TestPage "NR ELK Card")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;
}

codeunit 79602 "NR ELK GetRecord Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
        Rev: Record "NR ELK Rev";
    begin
        Hdr.DeleteAll();
        Rev.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
        ClearLastError();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // GetRecord: the page's Rec as the open left it, no filters (1882 GetRecordPageVarEmpty.al:592).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure PageVar_KeyFg0_TpCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur) + '|' + Cur.GetFilters());
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);Quote/ORD-X//V-ORD-X/N-ORD-X|');
    end;

    // Review H2 row 1: the key filter in group 2 (1882 GetRecordPageVarEmpty.al, KeyFg2_*_TpCancel).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure PageVar_KeyFg2_TpCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        Hdr.FilterGroup(2);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);Quote/ORD-X//V-ORD-X/N-ORD-X');
    end;

    // Review H2 row 2: a key and a non-key filter; the non-key is not stamped (1882 KeyAndNonKey_*_TpCancel).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure PageVar_KeyAndNonKey_TpCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.SetRange("Group Code", 'G1');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);Quote/ORD-X//V-ORD-X/N-ORD-X');
    end;

    // No filter: the OnNewRecord write comes back (1882 GetRecordPageVarEmpty.al:296).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure PageVar_NoFilter_TpCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur));
        Check('Open;New();AGCR();H(,first=No);Quote////N-');
    end;

    // A row the filter hides: as over an empty table (1882 GetRecordHiddenRows.al).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure PageVar_HiddenRow_TpCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);Quote/ORD-X//V-ORD-X/N-ORD-X');
    end;

    // A Page-typed handler's LookupCancel: blank, main's answer (1882 GetRecordPageVarEmpty.al:427).
    [Test]
    [HandlerFunctions('PgCancel')]
    procedure PageVar_KeyFg0_PgCancel()
    var
        Hdr: Record "NR ELK Hdr";
        Cur: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add(Show(Cur));
        Check('Quote////');
    end;

    // Page.RunModal(0, Rec) and the test's Cancel: the caller gets the page's Rec and keeps its filters (1882 GetRecordRunModal0Empty.al).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_TpCancel_Caller()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Log.Add('caller=' + Show(Hdr) + '|' + Hdr.GetFilters());
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No);caller=Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X');
    end;

    // Page.RunModal(0, Rec) and a Page-typed LookupCancel: the caller stays blank (1882 GetRecordRunModal0Empty.al).
    [Test]
    [HandlerFunctions('PgCancel')]
    procedure RunModal0_PgCancel_Caller()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Log.Add('caller=' + Show(Hdr));
        Check('caller=Quote////');
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NR ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure PgCancel(var P: Page "NR ELK List"; var Response: Action)
    begin
        Response := Action::LookupCancel;
    end;
}

// Own codeunit: a group 1 filter holds for the session.

codeunit 79603 "NR ELK Group1 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
        Rev: Record "NR ELK Rev";
    begin
        Hdr.DeleteAll();
        Rev.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
        ClearLastError();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // Filter group 1 stamps (corpus PR 1873 :1623); the filter holds for the session, so the test takes it back.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroup1_RunModal0()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(1);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
        Hdr.FilterGroup(1);
        Hdr.SetRange("No.");
        Hdr.FilterGroup(0);
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NR ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;
}

// Own codeunit: OK on no row leaves the page open on BC.

codeunit 79604 "NR ELK OK Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
        Rev: Record "NR ELK Rev";
    begin
        Hdr.DeleteAll();
        Rev.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
        ClearLastError();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // Review H2 row 3: OK on no row raises TestActionNotFound (Y68LookupGetRecord.al:383); keeps main.
    [Test]
    [HandlerFunctions('ListOK')]
    procedure PageVar_TpOK_NoRow()
    var
        Hdr: Record "NR ELK Hdr";
        P: Page "NR ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        asserterror P.RunModal();
        Log.Add(GetLastErrorCode());
    end;

    [ModalPageHandler]
    procedure ListOK(var P: TestPage "NR ELK List")
    begin
        P.OK().Invoke();
    end;
}

// Own codeunit: the head refuses these.

codeunit 79605 "NR ELK Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
        Rev: Record "NR ELK Rev";
    begin
        Hdr.DeleteAll();
        Rev.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
        ClearLastError();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // A validation that passes in the first landing and fails in the second: not measured, refused.
    [Test]
    [HandlerFunctions('CardOK')]
    procedure Statement_Card_FailsSecondOnly()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Log.SetFailFrom(2);
        Hdr.SetRange("No.", 'ORD-X');
        Page.RunModal(Page::"NR ELK Card", Hdr);
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);H()');
    end;

    [ModalPageHandler]
    procedure CardOK(var P: TestPage "NR ELK Card")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;
}

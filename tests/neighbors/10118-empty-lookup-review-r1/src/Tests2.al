codeunit 79606 "NR ELK Part3 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Hdr.DeleteAll();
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

    local procedure StartPlain()
    var
        Plain: Record "NR ELK Plain";
    begin
        Plain.DeleteAll();
        Plain."Doc Type" := Plain."Doc Type"::Order;
        Plain."No." := 'ORD-001';
        Plain.Insert(false);
        Log.Reset();
        ClearLastError();
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // Moved from NR ELK Open Tests: there they ran after main's refusals.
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

    // Served: corpus PR 1873 :814 RunModalTemp_RecNormal_PkFg0.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure Temp_RecNormal_Empty()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NR ELK Temp List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);H(,first=No)');
    end;

    // Served: :957 RunModalTemp_TempRec_Empty_PkFg0.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure Temp_TempRec_Empty()
    var
        TempHdr: Record "NR ELK Hdr" temporary;
    begin
        Start(false);
        TempHdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NR ELK Temp List", TempHdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);H(,first=No)');
    end;

    // The database table has a row the filter hides: not measured for a temporary page, main's landing.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure Temp_RecNormal_StoredRowHidden()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NR ELK Temp List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);H(,first=No)');
    end;

    // :851 RunModalTemp_RecNormalWithRow_PkFg0: BC shows the stored row; main's landing (al-runner issue 10166).
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure Temp_RecNormal_StoredRowShown()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-001');
        if Page.RunModal(Page::"NR ELK Temp List", Hdr) = Action::LookupOK then;
        Check('Open;H(ORD-001,first=Yes)');
    end;

    // A Page variable in lookup mode on the temporary page: not measured, main's landing.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure Temp_PageVariable_Empty()
    var
        Hdr: Record "NR ELK Hdr";
        P: Page "NR ELK Temp List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);H(,first=No)');
    end;

    // Y68LookupGetRecord.al:446 shape: a silent open, Cancel, GetRecord (no flag).
    [Test]
    [HandlerFunctions('QuietCancel')]
    procedure Quiet_GetRecord()
    var
        Hdr: Record "NR ELK Plain";
        P: Page "NR ELK Quiet List";
    begin
        StartPlain();
        Hdr.SetRange("No.", 'ZZ');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Clear(Hdr);
        P.GetRecord(Hdr);
        Log.Add(StrSubstNo('%1/%2/%3', Hdr."Doc Type", Hdr."No.", Hdr.Descr));
        Check('Quote/ZZ/');
    end;

    // The same with a FilterGroup(2) filter: the read marks.
    [Test]
    [HandlerFunctions('QuietCancel')]
    procedure Quiet_GetRecord_Group2()
    var
        Hdr: Record "NR ELK Plain";
        P: Page "NR ELK Quiet List";
    begin
        StartPlain();
        Hdr.FilterGroup(2);
        Hdr.SetRange("No.", 'ZZ');
        Hdr.FilterGroup(0);
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Clear(Hdr);
        P.GetRecord(Hdr);
        Log.Add(StrSubstNo('%1/%2/%3', Hdr."Doc Type", Hdr."No.", Hdr.Descr));
        Check('Quote/ZZ/');
    end;

    // An OnClosePage trigger: not silent.
    [Test]
    [HandlerFunctions('QuietCloseCancel')]
    procedure Quiet_OnClosePage_GetRecord()
    var
        Hdr: Record "NR ELK Plain";
        P: Page "NR ELK Quiet Close List";
    begin
        StartPlain();
        Hdr.SetRange("No.", 'ZZ');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Clear(Hdr);
        P.GetRecord(Hdr);
        Log.Add(StrSubstNo('%1/%2/%3', Hdr."Doc Type", Hdr."No.", Hdr.Descr));
        Check('Quote/ZZ/');
    end;

    // A subscriber to the page's events: not silent.
    [Test]
    [HandlerFunctions('QuietSubCancel')]
    procedure Quiet_Subscriber_GetRecord()
    var
        Hdr: Record "NR ELK Plain";
        P: Page "NR ELK Quiet Sub List";
    begin
        StartPlain();
        Hdr.SetRange("No.", 'ZZ');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Clear(Hdr);
        P.GetRecord(Hdr);
        Log.Add(StrSubstNo('%1/%2/%3', Hdr."Doc Type", Hdr."No.", Hdr.Descr));
        Check('Quote/ZZ/');
    end;

    // An editable list: not in the allowlist, main's landing.
    [Test]
    [HandlerFunctions('QuietEdCancel')]
    procedure Quiet_Editable_GetRecord()
    var
        Hdr: Record "NR ELK Plain";
        P: Page "NR ELK Quiet Ed List";
    begin
        StartPlain();
        Hdr.SetRange("No.", 'ZZ');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if P.RunModal() = Action::LookupOK then;
        Clear(Hdr);
        P.GetRecord(Hdr);
        Log.Add(StrSubstNo('%1/%2/%3', Hdr."Doc Type", Hdr."No.", Hdr.Descr));
        Check('Quote/ZZ/');
    end;

    // SetFilter X..X next to a SetRange X of the field in group 2: main's stamp.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure EqualEnds_WithGroup2SetRange()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetFilter("No.", 'ORD-X..ORD-X');
        Hdr.FilterGroup(2);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // SetFilter('%1..%1'): placeholder arguments, main's stamp.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure EqualEnds_Placeholders()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetFilter("No.", '%1..%1', 'ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;New();AGCR();H(,first=No)');
    end;

    // FieldRef.SetFilter X..X: main's stamp.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure EqualEnds_FieldRef()
    var
        Hdr: Record "NR ELK Hdr";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Start(false);
        RecRef.GetTable(Hdr);
        FRef := RecRef.Field(3);
        FRef.SetFilter('ORD-X..ORD-X');
        RecRef.SetTable(Hdr);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;New();AGCR();H(,first=No)');
    end;

    // Two handed FilterGroup(-1) filters: not measured, main's landing.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure TwoHandedMinus1()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(-1);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.SetRange("Group Code", 'G');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // Filter group 3: served (:1665 RunModal0_Empty_PkFg3).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroup3()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(3);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    [ModalPageHandler]
    procedure TempCancel(var P: TestPage "NR ELK Temp List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NR ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure QuietCancel(var P: TestPage "NR ELK Quiet List")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure QuietCloseCancel(var P: TestPage "NR ELK Quiet Close List")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure QuietSubCancel(var P: TestPage "NR ELK Quiet Sub List")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure QuietEdCancel(var P: TestPage "NR ELK Quiet Ed List")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 79608 "NR ELK Ws Lookup Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Hdr.DeleteAll();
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

    local procedure StartPlain()
    var
        Plain: Record "NR ELK Plain";
    begin
        Plain.DeleteAll();
        Plain."Doc Type" := Plain."Doc Type"::Order;
        Plain."No." := 'ORD-001';
        Plain.Insert(false);
        Log.Reset();
        ClearLastError();
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // Served: :1210 RunModalWs_Empty_PkFg0.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_OK()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        Log.Add(Format(Page.RunModal(Page::"NR ELK Ws", Hdr)));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(ORD-X);LookupOK');
    end;

    // Served: :1339 RunModalWs_Empty_PkFg0_Cancel.
    [Test]
    [HandlerFunctions('WsCancel')]
    procedure LookupWs_Cancel()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        Log.Add(Format(Page.RunModal(Page::"NR ELK Ws", Hdr)));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(ORD-X);LookupCancel');
    end;

    // Served: :1317 RunModalWs_Empty_PkFg0_Fails.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_Fails()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Log.SetFailNo(true);
        Hdr.SetRange("No.", 'ORD-X');
        asserterror if Page.RunModal(Page::"NR ELK Ws", Hdr) = Action::LookupOK then;
        Log.Add(GetLastErrorCode());
        Check('Open;V(ORD-X,x=);ClientPageAbort:FormAbort');
    end;

    // The table has a row the filter hides: not measured for the Worksheet, main's landing.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_RowHidden()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        Log.Add(Format(Page.RunModal(Page::"NR ELK Ws", Hdr)));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(ORD-X);LookupOK');
    end;

    // A Worksheet Page variable in lookup mode: not measured, main's landing.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_PageVariable()
    var
        Hdr: Record "NR ELK Hdr";
        P: Page "NR ELK Ws";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        Log.Add(Format(P.RunModal()));
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);H(ORD-X);LookupOK');
    end;

    [ModalPageHandler]
    procedure WsOK(var P: TestPage "NR ELK Ws")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WsCancel(var P: TestPage "NR ELK Ws")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.Cancel().Invoke();
    end;
}

// Own codeunit: the head refuses these.
codeunit 79609 "NR ELK Ws Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NR ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Hdr.DeleteAll();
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

    local procedure StartPlain()
    var
        Plain: Record "NR ELK Plain";
    begin
        Plain.DeleteAll();
        Plain."Doc Type" := Plain."Doc Type"::Order;
        Plain."No." := 'ORD-001';
        Plain.Insert(false);
        Log.Reset();
        ClearLastError();
    end;

    local procedure Show(R: Record "NR ELK Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note));
    end;

    // The validation passes in the first landing and fails in the second: not measured, refused.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_FailsSecondOnly()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Log.SetFailFrom(2);
        Hdr.SetRange("No.", 'ORD-X');
        asserterror if Page.RunModal(Page::"NR ELK Ws", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X,x=);New(ORD-X);AGCR(ORD-X);V(ORD-X,x=)');
    end;

    // The caller's record after the OK: not measured, a read of it refuses.
    [Test]
    [HandlerFunctions('WsOK')]
    procedure LookupWs_OK_ReadsRec()
    var
        Hdr: Record "NR ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NR ELK Ws", Hdr) = Action::LookupOK then;
        Log.Take();
        Log.Add(Show(Hdr));
        Check('Quote/ORD-X//V-ORD-X/N-ORD-X');
    end;

    [ModalPageHandler]
    procedure WsOK(var P: TestPage "NR ELK Ws")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WsCancel(var P: TestPage "NR ELK Ws")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.Cancel().Invoke();
    end;
}

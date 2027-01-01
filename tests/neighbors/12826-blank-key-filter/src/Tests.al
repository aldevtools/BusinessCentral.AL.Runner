// Each test expects what main answers, except the Served_ ones, which expect the head's answer.
codeunit 50101 "NB Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        L: Record "NB Line";

    local procedure Init(Mode: Integer)
    begin
        L.Reset();
        L.DeleteAll();
        Commit();
        Log.Reset(Mode);
        ClearLastError();
    end;

    local procedure RunList()
    begin
        Page.Run(Page::"NB List", L);
    end;

    local procedure Expect(Value: Text)
    begin
        if Log.Get() <> Value then
            Error('saw "%1"', Log.Get());
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_KeyFilter()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB List", L);
        Expect('qc=D;');
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_ErrorInNewRecordIsHeld()
    begin
        Init(1);
        L.SetRange("Doc No.", 'D');
        asserterror
        begin
            Page.RunModal(Page::"NB List", L);
            Error('DONE');
        end;
        Expect('qc=D;');
    end;

    [Test]
    [HandlerFunctions('ListRunH')]
    procedure Served_TestFieldUnderPageRun()
    begin
        Init(2);
        L.SetRange("Doc No.", 'D');
        asserterror RunList();
        if GetLastErrorCode() <> 'FormAbort:TestField' then
            Error('code "%1"', GetLastErrorCode());
        if GetLastErrorText() <> 'Page NB List has to close.' then
            Error('text "%1"', GetLastErrorText());
        // The handler has to run once.
        Log.Reset(0);
        Page.Run(Page::"NB List", L);
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_RangeOfValuesStaysBlank()
    begin
        Init(0);
        L.SetFilter("Doc No.", 'A..C');
        Page.RunModal(Page::"NB List", L);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Unchanged_DecimalFilter()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        L.SetRange(Amount, 1);
        Page.RunModal(Page::"NB List", L);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('TestFilterH')]
    procedure Unchanged_TestFilterAfterOpen()
    begin
        Init(0);
        Page.RunModal(Page::"NB List", L);
        Expect('qc=D;');
    end;

    [Test]
    [HandlerFunctions('InsertableH')]
    procedure Unchanged_InsertAllowed()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB Insertable", L);
        Expect('qc=D;');
    end;

    [Test]
    [HandlerFunctions('TextH')]
    procedure Unchanged_TextKeyFilter()
    var
        T: Record "NB Text";
    begin
        Init(0);
        T.SetRange(Name, 'D');
        Page.RunModal(Page::"NB Text List", T);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('ChildH')]
    procedure Served_RelatedRowMissing()
    var
        C: Record "NB Child";
    begin
        Init(0);
        C.SetRange("Rel Code", 'NOPE');
        Page.RunModal(Page::"NB Child List", C);
        Expect('qc=NOPE;');
    end;

    // The else arm misses like any other arm: the error is held and the value stays on the record.
    [Test]
    [HandlerFunctions('ArmH')]
    procedure Served_ElseArmRelationMissing()
    var
        A: Record "NB Arm";
    begin
        Init(0);
        A.SetRange("Rel Code", 'NOPE');
        Page.RunModal(Page::"NB Arm List", A);
        Expect('qc=NOPE;');
    end;

    // A missing object under RunModal: BC's text is not pinned, so main's answer stays.
    [Test]
    [HandlerFunctions('ListH')]
    procedure Unchanged_MissingObjectUnderRunModal()
    begin
        Init(4);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB List", L);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_DuplicateInsertIsRaisedByTheOpen()
    begin
        Init(3);
        L.SetRange("Doc No.", 'D');
        asserterror Page.RunModal(Page::"NB List", L);
        if GetLastErrorCode() <> 'DB:RecordExists' then
            Error('code "%1"', GetLastErrorCode());
        Log.Reset(0);
        Page.RunModal(Page::"NB List", L);
    end;

    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_OrGroupFilterStaysBlank()
    begin
        Init(0);
        L.FilterGroup(-1);
        L.SetRange("Doc No.", 'D');
        L.FilterGroup(0);
        Page.RunModal(Page::"NB List", L);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('PairH')]
    procedure Served_KeyOrderDiffersFromFieldOrder()
    var
        P: Record "NB Pair";
    begin
        Init(0);
        P.SetRange("Field One", 'A');
        P.SetRange("Field Two", 'B');
        Page.RunModal(Page::"NB Pair List", P);
        Expect('two;one;qc=A,B;');
    end;

    [Test]
    [HandlerFunctions('NumH')]
    procedure Served_IntegerKeyWithOnValidate()
    var
        N: Record "NB Num";
    begin
        Init(0);
        N.SetRange(No, 7);
        Page.RunModal(Page::"NB Num List", N);
        Expect('val=7;qc=7;');
    end;

    [Test]
    [HandlerFunctions('NumH')]
    procedure Served_IntegerKeyNamedTwice()
    var
        N: Record "NB Num";
    begin
        Init(0);
        N.SetFilter(No, '7|7');
        Page.RunModal(Page::"NB Num List", N);
        Expect('val=7;qc=7;');
    end;

    [Test]
    [HandlerFunctions('NumH')]
    procedure Served_IntegerKeyDateErrorIsHeld()
    var
        N: Record "NB Num";
    begin
        Init(6);
        N.SetRange(No, 7);
        Page.RunModal(Page::"NB Num List", N);
        Expect('val=7;qc=7;');
    end;

    // main does not run this: an unmeasured error of the Integer key's OnValidate at the landing.
    [Test]
    [HandlerFunctions('NumH')]
    procedure Unchanged_IntegerKeyUnmeasuredError()
    var
        N: Record "NB Num";
    begin
        Init(7);
        N.SetRange(No, 7);
        Page.RunModal(Page::"NB Num List", N);
        Expect('val=7;qc=0;');
    end;

    [Test]
    [HandlerFunctions('SheetH')]
    procedure Served_WorksheetWithACodeFilter()
    var
        C: Record "NB Code";
    begin
        Init(0);
        C.SetRange("Code", 'D');
        Page.RunModal(Page::"NB Sheet", C);
        Expect('val=D;qc=D;');
    end;

    // main does not run this: an unmeasured error of the Code key's OnValidate at the landing of a Worksheet.
    [Test]
    [HandlerFunctions('SheetH')]
    procedure Unchanged_WorksheetUnmeasuredError()
    var
        C: Record "NB Code";
    begin
        Init(7);
        C.SetRange("Code", 'D');
        Page.RunModal(Page::"NB Sheet", C);
        Expect('val=D;qc=;');
    end;

    [Test]
    [HandlerFunctions('BareRowGoneH')]
    procedure Unchanged_GoToKeyAfterTheRowIsGone()
    begin
        Init(0);
        L."Doc No." := 'D';
        L.Insert();
        Page.RunModal(Page::"NB Bare", L);
        Expect('Yes;');
    end;

    [Test]
    [HandlerFunctions('BareGoToKeyH')]
    procedure Served_GoToKeyAfterLaterRow()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB Bare", L);
        Expect('No;');
    end;

    [Test]
    [HandlerFunctions('BareFirstH')]
    procedure Served_FirstAfterLaterRow()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB Bare", L);
        Expect('No;');
    end;

    // GetRecord of the page variable gives the filter value after OK only.
    [Test]
    [HandlerFunctions('ListH')]
    procedure Served_GetRecordOfPageWithCode()
    var
        P: Page "NB List";
        R: Record "NB Line";
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        P.SetTableView(L);
        P.RunModal();
        P.GetRecord(R);
        if R."Doc No." <> 'D' then
            Error('read "%1"', R."Doc No.");
    end;

    [Test]
    [HandlerFunctions('ListCloseH')]
    procedure Served_GetRecordAfterClose()
    var
        P: Page "NB List";
        R: Record "NB Line";
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        P.SetTableView(L);
        P.RunModal();
        P.GetRecord(R);
        if R."Doc No." <> 'D' then
            Error('read "%1"', R."Doc No.");
    end;

    [Test]
    [HandlerFunctions('BareH')]
    procedure Served_GetRecordOfPageWithoutCode()
    var
        P: Page "NB Bare";
        R: Record "NB Line";
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        P.SetTableView(L);
        P.RunModal();
        P.GetRecord(R);
        if R."Doc No." <> 'D' then
            Error('read "%1"', R."Doc No.");
    end;

    [Test]
    [HandlerFunctions('ListRunH')]
    procedure Unchanged_GetRecordAfterPageRun()
    var
        P: Page "NB List";
        R: Record "NB Line";
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        P.SetTableView(L);
        P.Run();
        P.GetRecord(R);
        if R."Doc No." <> '' then
            Error('read "%1"', R."Doc No.");
    end;

    [Test]
    [HandlerFunctions('SheetH')]
    procedure Served_GetRecordOfWorksheet()
    var
        P: Page "NB Sheet";
        C: Record "NB Code";
        R: Record "NB Code";
    begin
        Init(0);
        C.SetRange("Code", 'D');
        P.SetTableView(C);
        P.RunModal();
        P.GetRecord(R);
        if R."Code" <> 'D' then
            Error('read "%1"', R."Code");
    end;

    [Test]
    [HandlerFunctions('PlusH')]
    procedure Served_GetRecordOfListPlus()
    var
        P: Page "NB Plus";
        R: Record "NB Line";
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        P.SetTableView(L);
        P.RunModal();
        P.GetRecord(R);
        if R."Doc No." <> 'D' then
            Error('read "%1"', R."Doc No.");
    end;

    local procedure ExpectError(Code: Text; TextPart: Text)
    begin
        if GetLastErrorCode() <> Code then
            Error('code "%1"', GetLastErrorCode());
        if StrPos(GetLastErrorText(), TextPart) = 0 then
            Error('text "%1"', GetLastErrorText());
    end;

    local procedure OpenCurr()
    var
        P: TestPage "NB Curr";
    begin
        P.OpenEdit();
        P.Close();
    end;

    // Page.Run as the asserterror statement itself: the error keeps its own text.
    [Test]
    [HandlerFunctions('ListRunH')]
    procedure Served_AssertErrorOnPageRunItself()
    begin
        Init(2);
        L.SetRange("Doc No.", 'D');
        asserterror Page.Run(Page::"NB List", L);
        ExpectError('TestField:TargetInvocation', 'Flag must have a value');
        // The handler has to run once.
        Log.Reset(0);
        Page.Run(Page::"NB List", L);
    end;

    [Test]
    procedure Served_CurrRecordErrorInACalledOpenEdit()
    begin
        Init(2);
        asserterror OpenCurr();
        ExpectError('FormAbort:TestField', 'Page NB Curr has to close.');
    end;

    [Test]
    procedure Served_CurrRecordErrorOnOpenEditItself()
    var
        P: TestPage "NB Curr";
    begin
        Init(2);
        asserterror P.OpenEdit();
        ExpectError('TestField:TargetInvocation', 'Flag must have a value');
    end;

    // No asserterror around the open: not measured, the page opens.
    [Test]
    procedure Unchanged_CurrRecordErrorWithoutAssertError()
    begin
        Init(2);
        OpenCurr();
        if GetLastErrorText() <> '' then
            Error('text "%1"', GetLastErrorText());
    end;

    [ModalPageHandler]
    procedure PlusH(var P: TestPage "NB Plus")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('PartH')]
    procedure Unchanged_PageWithPart()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB With Part", L);
        Expect('qc=D;');
    end;

    [Test]
    [HandlerFunctions('LookupH')]
    procedure Unchanged_Lookup()
    var
        Result: Action;
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Result := Page.RunModal(0, L);
        Expect('qc=;');
    end;

    [ModalPageHandler]
    procedure ListH(var P: TestPage "NB List")
    begin
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure ListRunH(var P: TestPage "NB List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TestFilterH(var P: TestPage "NB List")
    begin
        P.Filter.SetFilter("Doc No.", 'D');
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure InsertableH(var P: TestPage "NB Insertable")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TextH(var P: TestPage "NB Text List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ChildH(var P: TestPage "NB Child List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PartH(var P: TestPage "NB With Part")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure LookupH(var P: TestPage "NB List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ArmH(var P: TestPage "NB Arm List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PairH(var P: TestPage "NB Pair List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NumH(var P: TestPage "NB Num List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure SheetH(var P: TestPage "NB Sheet")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListCloseH(var P: TestPage "NB List")
    begin
        P.CloseIt.Invoke();
    end;

    [ModalPageHandler]
    procedure BareRowGoneH(var P: TestPage "NB Bare")
    var
        R: Record "NB Line";
    begin
        R.DeleteAll();
        if P.First() then;
        R."Doc No." := 'D';
        R.Insert();
        Log.Add(Format(P.GoToKey('D')));
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure BareH(var P: TestPage "NB Bare")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure BareGoToKeyH(var P: TestPage "NB Bare")
    var
        R: Record "NB Line";
    begin
        R."Doc No." := 'D';
        R.Insert();
        Log.Add(Format(P.GoToKey('D')));
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure BareFirstH(var P: TestPage "NB Bare")
    var
        R: Record "NB Line";
    begin
        R."Doc No." := 'D';
        R.Insert();
        Log.Add(Format(P.First()));
        P.OK().Invoke();
    end;
}

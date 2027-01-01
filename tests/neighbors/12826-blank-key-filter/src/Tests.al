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
    procedure UnmeasuredErrorRoute_TestFieldUnderPageRun()
    begin
        Init(2);
        L.SetRange("Doc No.", 'D');
        Page.Run(Page::"NB List", L);
        Expect('qc=;');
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
        Expect('qc=;');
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
    procedure Unchanged_RelatedRowMissing()
    var
        C: Record "NB Child";
    begin
        Init(0);
        C.SetRange("Rel Code", 'NOPE');
        Page.RunModal(Page::"NB Child List", C);
        Expect('qc=;');
    end;

    [Test]
    [HandlerFunctions('PartH')]
    procedure Unchanged_PageWithPart()
    begin
        Init(0);
        L.SetRange("Doc No.", 'D');
        Page.RunModal(Page::"NB With Part", L);
        Expect('qc=;');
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
        Expect('');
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
}

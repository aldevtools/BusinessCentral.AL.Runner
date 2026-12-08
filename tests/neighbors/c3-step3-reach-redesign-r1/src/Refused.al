// The shapes that refuse: a value marked by the assumed read reaches an effect the marks do not follow. H2: builtins that write session or platform state. H3: rows removed under a
// marked filter. H4: a record with marks only in its buffer (the lookup row of Page.RunModal), returned
// through a result register; the page builtin refuses first. P1-P3: a TestPage.
table 53296 "RV Trig"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    begin
        IsolatedStorage.Set('rvtrig', 'x', DataScope::Module);
    end;
}

table 53297 "RV IntRow"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; N; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

page 53298 "RV IntRow List"
{
    PageType = List;
    SourceTable = "RV IntRow";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(K; Rec.K) { }
                field(N; Rec.N) { }
            }
        }
    }
}

codeunit 53299 "RV Refused Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RV Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    local procedure NewBuf(var B: Record "RV Buf"; NewK: Code[20])
    begin
        B.K := NewK;
        B.V := '';
        B.Insert();
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAndRead(T: Text): Text
    var
        EI: ErrorInfo;
        Errs: List of [ErrorInfo];
        Msg: Text;
    begin
        EI.Message := T;
        EI.Collectible := true;
        Error(EI);
        Errs := GetCollectedErrors();
        Msg := Errs.Get(1).Message;
        ClearCollectedErrors();
        exit(Msg);
    end;

    local procedure MarkedRowC()
    var
        R: Record "RV Row";
        Row: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        Row.K := 'C';
        Row.N := StrLen(R.V);
        Ok := Row.Insert();
    end;

    local procedure GetPicked(): Record "RV IntRow"
    var
        B: Record "RV IntRow";
        A: Action;
    begin
        A := Page.RunModal(Page::"RV IntRow List", B);
        exit(B);
    end;

    [ModalPageHandler]
    procedure PickC(var P: TestPage "RV IntRow List")
    begin
        P.GoToKey('C');
        P.OK().Invoke();
    end;

    // TestPage: SetValue writes the marked text into the page's record; the control's Value reads it back.
    [Test]
    procedure P1_TestPageSetValueThenValue_Jump()
    var
        R: Record "RV Row";
        B: Record "RV Buf";
        TP: TestPage "RV Buf Card";
    begin
        Open(R);
        NewBuf(B, 'P1');
        TP.OpenEdit();
        TP.GoToRecord(B);
        TP.V.SetValue(R.V);
        if TP.V.Value() = '' then
            Error('not written');
    end;

    // TestPage: SetValue, then Close writes the row; a read of the row decides a jump.
    [Test]
    procedure P2_TestPageSetValueClose_ThenGet_Jump()
    var
        R: Record "RV Row";
        B: Record "RV Buf";
        B2: Record "RV Buf";
        TP: TestPage "RV Buf Card";
    begin
        Open(R);
        NewBuf(B, 'P2');
        TP.OpenEdit();
        TP.GoToRecord(B);
        TP.V.SetValue(R.V);
        TP.Close();
        B2.Get('P2');
        if B2.V = '' then
            Error('not saved');
    end;

    // TestPage: the page's own trigger reads the marked row into a page global the control shows.
    [Test]
    procedure P3_PageTriggerReadsMarked_ControlValue_Jump()
    var
        B: Record "RV Buf";
        TP: TestPage "RV Buf Card";
    begin
        NewBuf(B, 'P3');
        TP.OpenView();
        TP.GoToRecord(B);
        if TP.Shown.Value() = '' then
            Error('not shown');
    end;

    // IsolatedStorage: the marked text stored and read back.
    [Test]
    procedure I1_IsolatedStorageRoundTrip_Jump()
    var
        R: Record "RV Row";
        T: Text;
    begin
        Open(R);
        IsolatedStorage.Set('rv', R.V, DataScope::Module);
        IsolatedStorage.Get('rv', DataScope::Module, T);
        if T = '' then
            Error('not stored');
    end;

    // WorkDate set from a marked value, read back.
    [Test]
    procedure W1_WorkDateSetFromMarked_Jump()
    var
        R: Record "RV Row";
    begin
        Open(R);
        WorkDate(DMY2Date(StrLen(R.V), 1, 2020));
        if Date2DMY(WorkDate(), 1) <> 6 then
            Error('work date %1', WorkDate());
    end;

    // Randomize with a marked seed; the draw decides a jump.
    [Test]
    procedure N1_RandomizeMarkedSeed_Jump()
    var
        R: Record "RV Row";
        X: Integer;
    begin
        Open(R);
        Randomize(StrLen(R.V));
        X := Random(1000);
        Randomize(6);
        if Random(1000) <> X then
            Error('seed differs');
    end;

    // DeleteAll under a marked filter; another variable's IsEmpty decides a jump (V = 'no row', length 6).
    [Test]
    procedure D1_DeleteAllMarkedFilter_IsEmpty_Jump()
    var
        R: Record "RV Row";
        T1: Record "RV IntBuf" temporary;
        T2: Record "RV IntBuf" temporary;
    begin
        Open(R);
        T1.K := 6;
        T1.Insert();
        T2.Copy(T1, true);
        T1.SetRange(K, StrLen(R.V));
        T1.DeleteAll();
        if not T2.IsEmpty() then
            Error('not deleted');
    end;

    // Collectible errors: the marked message is collected, not raised, and read back.
    [Test]
    procedure E1_CollectedErrorMessage_Jump()
    var
        R: Record "RV Row";
    begin
        Open(R);
        if CollectAndRead(R.V) = '' then
            Error('not collected');
    end;

    // NumberSequence created with a marked start value.
    [Test]
    procedure Q1_NumberSequenceMarkedStart_Jump()
    var
        R: Record "RV Row";
    begin
        Open(R);
        if NumberSequence.Exists('rvseq') then
            NumberSequence.Delete('rvseq');
        NumberSequence.Insert('rvseq', StrLen(R.V), 1);
        if NumberSequence.Next('rvseq') <> 6 then
            Error('start not taken');
    end;

    // H2: GlobalLanguage set from a marked value (1027 + 6 = 1033), read back.
    [Test]
    procedure G1_GlobalLanguageSetFromMarked_Jump()
    var
        R: Record "RV Row";
    begin
        Open(R);
        GlobalLanguage(1027 + StrLen(R.V));
        if GlobalLanguage() <> 1033 then
            Error('language %1', GlobalLanguage());
    end;

    // H2: SessionSettings takes a marked language id.
    [Test]
    procedure S1_SessionSettingsLanguageFromMarked_Jump()
    var
        R: Record "RV Row";
        SS: SessionSettings;
    begin
        Open(R);
        SS.Init();
        SS.LanguageId(1027 + StrLen(R.V));
        if SS.LanguageId() <> 1033 then
            Error('language %1', SS.LanguageId());
    end;

    // H2: a marked text written to a file and read back.
    [Test]
    procedure F1_FileWriteRead_Jump()
    var
        R: Record "RV Row";
        F: File;
        OS: OutStream;
        IS: InStream;
        T: Text;
    begin
        Open(R);
        F.Create('rv1.txt');
        F.CreateOutStream(OS);
        OS.WriteText(R.V);
        F.Close();
        F.Open('rv1.txt');
        F.CreateInStream(IS);
        IS.ReadText(T);
        F.Close();
        if T = '' then
            Error('not written');
    end;

    // H2: a trigger that runs inside an insert of a marked field sets session state.
    [Test]
    procedure T2_TriggerUnderMarkedInsert_SetsStorage()
    var
        R: Record "RV Row";
        T: Record "RV Trig";
        Ok: Boolean;
    begin
        Open(R);
        T.K := 'T2';
        T.V := R.V;
        Ok := T.Insert(true);
    end;

    // H3: DeleteAll under a marked filter on a database table; another variable's Count decides a jump.
    [Test]
    procedure D2_DeleteAllMarkedFilter_Database_Count_Jump()
    var
        R: Record "RV Row";
        A: Record "RV IntRow";
        B: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        A.K := 'D2';
        A.N := 6;
        Ok := A.Insert();
        A.SetRange(N, StrLen(R.V));
        A.DeleteAll();
        B.SetRange(K, 'D2');
        if B.Count() <> 0 then
            Error('not deleted');
    end;

    // H3: DeleteAll under a marked filter; the same variable after Reset.
    [Test]
    procedure D3_DeleteAllMarkedFilter_Reset_FindFirst_Jump()
    var
        R: Record "RV Row";
        A: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        A.K := 'D3';
        A.N := 6;
        Ok := A.Insert();
        A.SetRange(N, StrLen(R.V));
        A.DeleteAll();
        A.Reset();
        A.SetRange(K, 'D3');
        if A.FindFirst() then
            Error('not deleted');
    end;

    // H3: Delete with its result used, of a row a marked key picked.
    [Test]
    procedure D4_DeleteMarkedKey_ResultUsed_IsEmpty_Jump()
    var
        R: Record "RV Row";
        A: Record "RV IntRow";
        B: Record "RV IntRow";
        Ok: Boolean;
    begin
        Open(R);
        A.K := 'NO ROW';
        Ok := A.Insert();
        A.K := CopyStr(UpperCase(R.V), 1, 20);
        Ok := A.Delete();
        B.SetRange(K, 'NO ROW');
        if not B.IsEmpty() then
            Error('not deleted');
    end;

    // H4: the row the lookup hands back is returned and its field read off the call's result.
    [Test]
    [HandlerFunctions('PickC')]
    procedure R1_RunModalHandBack_ExitField_Jump()
    begin
        MarkedRowC();
        if GetPicked().N > 0 then
            exit;
    end;

    // H4 control: the returned record assigned first.
    [Test]
    [HandlerFunctions('PickC')]
    procedure R2_RunModalHandBack_ExitAssign_Jump()
    var
        X: Record "RV IntRow";
    begin
        MarkedRowC();
        X := GetPicked();
        if X.N > 0 then
            exit;
    end;

    // H4: the returned record formatted.
    [Test]
    [HandlerFunctions('PickC')]
    procedure R3_RunModalHandBack_ExitFormat_Jump()
    begin
        MarkedRowC();
        if Format(GetPicked()) <> '' then
            exit;
    end;
}

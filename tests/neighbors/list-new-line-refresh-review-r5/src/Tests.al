codeunit 80120 "NLM c Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure c_PN_3_First_Read()
    // CLAIM: page PN, 3 rows in the view; OpenEdit on a view without rows, then 1, act:MFirst.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MFirst.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure c_PN_45_Get45_Read()
    // CLAIM: page PN, 45 rows in the view; OpenEdit on a view without rows, then 1, act:MGet45.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 45);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MGet45.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure c_PN_45_Next_Read()
    // CLAIM: page PN, 45 rows in the view; OpenEdit on a view without rows, then 1, act:MNext.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 45);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MNext.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure c_PB_1_FirstU_OK()
    // CLAIM: page PB, 1 rows in the view; OpenEdit on a view without rows, then 1, act:MFirstU, OK.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MFirstU.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.OK().Invoke();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure c_PB_3_Get3_Read()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:MGet3.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MGet3.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure c_PB_45_Prev_New()
    // CLAIM: page PB, 45 rows in the view; OpenEdit on a view without rows, then 1, act:MPrev, New.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 45);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.MPrev.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('3New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}

codeunit 80121 "NLM d Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure d_PN_1_Note_Read()
    // CLAIM: page PN, 1 rows in the view; OpenEdit on a view without rows, then 1, act:SNote.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNote.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure d_PN_3_BothUF_Read()
    // CLAIM: page PN, 3 rows in the view; OpenEdit on a view without rows, then 1, act:SBothUF.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SBothUF.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure d_PB_1_NoteSR_OK()
    // CLAIM: page PB, 1 rows in the view; OpenEdit on a view without rows, then 1, act:SNoteSR, OK.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNoteSR.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.OK().Invoke();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure d_PB_3_NoteUT_New()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:SNoteUT, New.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNoteUT.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('3New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure d_PB_3_Key_Next()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:SKey, Next.
    var
        P: TestPage "NLM PB";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SKey.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Next();
        Observer.Observe('3Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}

codeunit 80122 "NLM b Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure b_VN_1_New()
    // CLAIM: page VN, 1 rows in the view; OpenEdit on a view without rows, then 1, New.
    var
        P: TestPage "NLM VN";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('2New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure b_VB_3_Read()
    // CLAIM: page VB, 3 rows in the view; OpenEdit on a view without rows, then 1.
    var
        P: TestPage "NLM VB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure b_VB_3_Next()
    // CLAIM: page VB, 3 rows in the view; OpenEdit on a view without rows, then 1, Next.
    var
        P: TestPage "NLM VB";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Next();
        Observer.Observe('2Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure b_OB_45_Second()
    // CLAIM: page OB, 45 rows in the view; OpenEdit on a view without rows, then 1, 2.
    var
        P: TestPage "NLM OB";
    begin
        Initialize();
        Log.Rows(1, 1, 45);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        Log.Seed('K800', 1, 0, 0);
        Log.Rows(2, 201, 203);
        Log.Seed('K200', 2, 200, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(2);
        Observer.Observe('2f2', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure b_MN_3_Read()
    // CLAIM: page MN, 3 rows in the view; OpenEdit on a view without rows, then 1.
    var
        P: TestPage "NLM MN";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure b_MB_1_Read()
    // CLAIM: page MB, 1 rows in the view; OpenEdit on a view without rows, then 1.
    var
        P: TestPage "NLM MB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        Log.Seed('K000', 1, 1, 1);
        Log.Seed('K900', 1, 900, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}

codeunit 80123 "NLM a Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure a_PR_10_OK()
    // CLAIM: page PR, 10 rows in the view; OpenEdit on a view without rows, then 1, OK.
    var
        P: TestPage "NLM PR";
    begin
        Initialize();
        Log.Rows(1, 1, 10);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.OK().Invoke();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure a_PC_19_Next()
    // CLAIM: page PC, 19 rows in the view; OpenEdit on a view without rows, then 1, Next.
    var
        P: TestPage "NLM PC";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 19);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Next();
        Observer.Observe('2Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure a_PB_5_Read()
    // CLAIM: page PB, 5 rows in the view; OpenEdit on a view without rows, then 1.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 5);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure a_PB_5_New()
    // CLAIM: page PB, 5 rows in the view; OpenEdit on a view without rows, then 1, New.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 5);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('2New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure a_PB_20_Read()
    // CLAIM: page PB, 20 rows in the view; OpenEdit on a view without rows, then 1.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 20);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure a_PB_21_Next()
    // CLAIM: page PB, 21 rows in the view; OpenEdit on a view without rows, then 1, Next.
    var
        P: TestPage "NLM PB";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 21);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Next();
        Observer.Observe('2Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}

codeunit 80124 "NLM e Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure e_EC_3_Last()
    // CLAIM: page EC, 3 rows in the view; OpenEdit on a view without rows, then 1, Last.
    var
        P: TestPage "NLM EC";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Last();
        Observer.Observe('2Last', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure e_EB_1_New()
    // CLAIM: page EB, 1 rows in the view; OpenEdit on a view without rows, then 1, New.
    var
        P: TestPage "NLM EB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('2New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}

codeunit 80125 "NLM x Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "NLM Log";

    local procedure Initialize()
    var
        NlmRow: Record "NLM Row";
    begin
        NlmRow.DeleteAll();
        Log.Start();
        Observer.Discard();
    end;

    [Test]
    procedure x_SaveSet_Read()
    // CLAIM: page PN, 1 rows in the view; OpenEdit on a view without rows, then 1, act:CSaveSet.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CSaveSet.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_SaveSet_Next()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:CSaveSet, Next.
    var
        P: TestPage "NLM PB";
        Moved: Boolean;
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CSaveSet.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        Moved := P.Next();
        Observer.Observe('3Next', Format(Moved, 0, 9) + ',' + P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_SaveSet_New()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:CSaveSet, New.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CSaveSet.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.New();
        Observer.Observe('3New', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_SaveUF_Read()
    // CLAIM: page PN, 3 rows in the view; OpenEdit on a view without rows, then 1, act:CSaveUF.
    var
        P: TestPage "NLM PN";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CSaveUF.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_SaveSetUF_Read()
    // CLAIM: page PB, 1 rows in the view; OpenEdit on a view without rows, then 1, act:CSaveSetUF.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CSaveSetUF.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_InView_Read()
    // CLAIM: page PB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:CInView.
    var
        P: TestPage "NLM PB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.CInView.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_OnNewRecord_Note()
    // CLAIM: page EB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:SNote.
    var
        P: TestPage "NLM EB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNote.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_OnNewRecord_NoteSR()
    // CLAIM: page EB, 1 rows in the view; OpenEdit on a view without rows, then 1, act:SNoteSR.
    var
        P: TestPage "NLM EB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNoteSR.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_OnInsertRecord_Note()
    // CLAIM: page IB, 3 rows in the view; OpenEdit on a view without rows, then 1, act:SNote.
    var
        P: TestPage "NLM IB";
    begin
        Initialize();
        Log.Rows(1, 1, 3);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNote.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;

    [Test]
    procedure x_OnInsertRecord_NoteSR()
    // CLAIM: page IB, 1 rows in the view; OpenEdit on a view without rows, then 1, act:SNoteSR.
    var
        P: TestPage "NLM IB";
    begin
        Initialize();
        Log.Rows(1, 1, 1);
        P.OpenEdit();
        Observer.Observe('open', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.BatchCtl.SetValue(1);
        Observer.Observe('1f1', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.SNoteSR.Invoke();
        Observer.Observe('2act', P.NoCtl.Value() + '/' + P.NoteCtl.Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('end', Log.Take());
        Observer.Observe('db', Log.Stored());
        Observer.Finish();
    end;
}


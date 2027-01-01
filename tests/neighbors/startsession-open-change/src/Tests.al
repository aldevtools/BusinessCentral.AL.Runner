codeunit 50106 "NB SOC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Tool: Codeunit "NB SOC Tool";
        SavedPers: Record "User Personalization";
        HadPers: Boolean;
        Id: Integer;

    // Committed: rows A and B with the value old, the personalization row 1033/UTC (none for PersRow false), the mode.
    local procedure Arm(Mode: Code[20]; PersRow: Boolean)
    var
        B: Record "NB SOC Blob";
    begin
        HadPers := SavedPers.Get(UserSecurityId());
        Clean();
        Tool.AddRow('A', 'old');
        Tool.AddRow('B', 'old');
        B.PK := 'A';
        B.Val := 'old';
        B.Insert();
        Tool.Put('MODE', Mode);
        if PersRow then
            Tool.SetPers(1033, 'UTC')
        else
            Tool.DeletePers();
        Commit();
    end;

    local procedure Clean()
    var
        R: Record "NB SOC Row";
        B: Record "NB SOC Blob";
        L: Record "NB SOC Log";
    begin
        R.DeleteAll();
        B.DeleteAll();
        L.DeleteAll();
    end;

    local procedure WaitForEnd()
    var
        I: Integer;
    begin
        while Session.IsSessionActive(Id) and (I < 200) do begin
            Sleep(200);
            I += 1;
        end;
        if not Database.IsInWriteTransaction() then
            Error('the transaction of the starter is not open');
    end;

    local procedure Launch()
    begin
        if not StartSession(Id, Codeunit::"NB SOC Ran") then
            Error('not started');
        WaitForEnd();
    end;

    // What the session logged, what the starter reads in its open transaction and after the end of it: A, C and the row of
    // User Personalization.
    local procedure Check(Commits: Boolean; SessionRead: Text; Own: Text; AtEnd: Text)
    var
        Seen: Text;
    begin
        Seen := State();
        if Commits then
            Commit()
        else
            asserterror Error('planned');
        SelectLatestVersion();
        Seen := 'session <' + Tool.Take('READ') + '> own <' + Seen + '> end <' + State() + '> gone <' + Tool.Take('GONE') + '>';
        Clean();
        Tool.DeletePers();
        if HadPers then
            SavedPers.Insert();
        Commit();
        if Seen <> 'session <' + SessionRead + '> own <' + Own + '> end <' + AtEnd + '> gone <nothing>' then
            Error('%1', Seen);
    end;

    local procedure State(): Text
    begin
        exit(Tool.Val('A') + ' ' + Tool.Val('C') + ' ' + Tool.PersVal());
    end;

    local procedure DeleteA()
    var
        R: Record "NB SOC Row";
    begin
        R.Get('A');
        R.Delete();
    end;

    local procedure GetThenInsertC()
    begin
        if Tool.Val('C') = 'none' then
            Tool.AddRow('C', 'new');
    end;

    // Served.

    [Test]
    procedure Modify_Get_Commit()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_Get_Rollback()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(false, 'old', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_GetTwice()
    begin
        Arm('GETATWICE', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_GetAfterInsertElsewhere()
    begin
        Arm('LOGTHENGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(false, 'old', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_SessionReadsNothing()
    begin
        Arm('NOTHING', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'not read', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Delete_Get_Commit()
    begin
        Arm('GETA', true);
        DeleteA();
        Launch();
        Check(true, 'old', 'none none 1033/1033/UTC', 'none none 1033/1033/UTC');
    end;

    [Test]
    procedure Delete_Get_Rollback()
    begin
        Arm('GETA', true);
        DeleteA();
        Launch();
        Check(false, 'old', 'none none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure GetInsert_Get_Commit()
    begin
        Arm('GETC', true);
        GetThenInsertC();
        Launch();
        Check(true, 'none', 'old new 1033/1033/UTC', 'old new 1033/1033/UTC');
    end;

    [Test]
    procedure GetInsert_Get_Rollback()
    begin
        Arm('GETC', true);
        GetThenInsertC();
        Launch();
        Check(false, 'none', 'old new 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure TwoModifies_Get()
    var
        R: Record "NB SOC Row";
    begin
        Arm('GETA', true);
        R.Get('A');
        R.Val := 'between';
        R.Modify();
        R.Val := 'new';
        R.Modify();
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure TwoTables_Both_Commit()
    begin
        Arm('BOTH', true);
        Tool.SetRow('A', 'new');
        Tool.SetPers(1031, 'Tokyo Standard Time');
        Launch();
        Check(true, 'old 1033/1033/UTC 1033/1033/UTC', 'new none 1031/1031/Tokyo Standard Time', 'new none 1031/1031/Tokyo Standard Time');
    end;

    [Test]
    procedure TwoTables_Both_Rollback()
    begin
        Arm('BOTH', true);
        Tool.SetRow('A', 'new');
        Tool.SetPers(1031, 'Tokyo Standard Time');
        Launch();
        Check(false, 'old 1033/1033/UTC 1033/1033/UTC', 'new none 1031/1031/Tokyo Standard Time', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure PersModify_InitOnly()
    begin
        Arm('INIT', true);
        Tool.SetPers(1031, 'Tokyo Standard Time');
        Launch();
        Check(true, '1033/1033/UTC', 'old none 1031/1031/Tokyo Standard Time', 'old none 1031/1031/Tokyo Standard Time');
    end;

    [Test]
    procedure PersModify_InitThenGet()
    begin
        Arm('INITGET', true);
        Tool.SetPers(1031, 'Tokyo Standard Time');
        Launch();
        Check(false, '1033/1033/UTC 1033/1033/UTC', 'old none 1031/1031/Tokyo Standard Time', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_StatementForm()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        StartSession(Id, Codeunit::"NB SOC Ran");
        WaitForEnd();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_Timeout()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        if not StartSession(Id, Codeunit::"NB SOC Ran", 60000) then
            Error('not started');
        WaitForEnd();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_SessionFailsAfterCommit()
    begin
        Arm('GETAFAIL', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Modify_WriteAfterTheSession()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        Launch();
        Tool.AddRow('C', 'after');
        Check(false, 'old', 'new after 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure PersInsert_InitThenGet()
    begin
        Arm('INITGET', false);
        Tool.SetPers(1031, 'Tokyo Standard Time');
        Launch();
        Check(false, '1033/1033/UTC none', 'old none 1031/1031/Tokyo Standard Time', 'old none none');
    end;

    // Refused: the profile of the row goes with it, and no cell reads that after SessionSettings.Init.
    [Test]
    procedure PersDelete_InitThenGet()
    begin
        Arm('INITGET', true);
        Tool.DeletePers();
        Launch();
        Check(false, '1033/1033/UTC 1033/1033/UTC', 'old none none', 'old none 1033/1033/UTC');
    end;

    // Refused: the reads and writes of the session.

    [Test]
    procedure Session_FindSet()
    begin
        Arm('FINDSET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'A=new B=old ', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_FindEqual()
    begin
        Arm('FINDEQUAL', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetReadUncommitted()
    begin
        Arm('UNCOMMITTEDGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetWithLoadFields()
    begin
        Arm('LOADFIELDSGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetWithAFilter()
    begin
        Arm('FILTERGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_Count()
    begin
        Arm('COUNT', true);
        DeleteA();
        Launch();
        Check(true, '1', 'none none 1033/1033/UTC', 'none none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_RecordRefGet()
    begin
        Arm('REFGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetOtherRow()
    begin
        Arm('GETB', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetAfterCommit()
    begin
        Arm('COMMITGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetAfterRollback()
    begin
        Arm('ROLLBACKGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetAfterSelectLatestVersion()
    begin
        Arm('LATESTGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'new', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_GetAfterLockTable()
    begin
        Arm('LOCKGET', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_WritesOtherRow()
    begin
        Arm('WRITEB', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'written', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Session_StartsASession()
    begin
        Arm('START', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'Yes', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    // Refused: the open transaction of the starter.

    [Test]
    procedure Starter_InsertWithoutGet()
    begin
        Arm('GETC', true);
        Tool.AddRow('C', 'new');
        Launch();
        Check(true, 'none', 'old new 1033/1033/UTC', 'old new 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ReadsItsChange()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        if Tool.Val('A') <> 'new' then
            Error('not new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_FindsTheRow()
    var
        R: Record "NB SOC Row";
    begin
        Arm('GETA', true);
        R.FindFirst();
        R.Val := 'new';
        R.Modify();
        Launch();
        Check(true, 'new', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_TwoRowsOfATable()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        Tool.SetRow('B', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_Renames()
    var
        R: Record "NB SOC Row";
    begin
        Arm('GETA', true);
        R.Get('A');
        R.Rename('C');
        Launch();
        Check(true, 'old', 'none old 1033/1033/UTC', 'none old 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesAll()
    var
        R: Record "NB SOC Row";
    begin
        Arm('GETA', true);
        R.ModifyAll(Val, 'new');
        Launch();
        Check(true, 'new', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_LocksTheTable()
    var
        R: Record "NB SOC Row";
    begin
        Arm('GETA', true);
        R.LockTable();
        R.Get('A');
        R.Val := 'new';
        R.Modify();
        Launch();
        Check(true, 'new', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_SelectsLatestVersion()
    begin
        Arm('GETA', true);
        SelectLatestVersion();
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesThroughRecordRef()
    var
        R: Record "NB SOC Row";
        Ref: RecordRef;
    begin
        Arm('GETA', true);
        R.Get('A');
        Ref.GetTable(R);
        Ref.Field(2).Value := 'new';
        Ref.Modify();
        Launch();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesATableWithABlob()
    var
        B: Record "NB SOC Blob";
    begin
        Arm('BLOB', true);
        B.Get('A');
        B.Val := 'new';
        B.Modify();
        Launch();
        Check(true, 'old', 'old none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_HandsOverARecord()
    var
        L: Record "NB SOC Log";
    begin
        Arm('GETA', true);
        L.Get('MODE');
        Tool.SetRow('A', 'new');
        if not StartSession(Id, Codeunit::"NB SOC Ran", CompanyName(), L) then
            Error('not started');
        WaitForEnd();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesATableWithATrigger()
    var
        T: Record "NB SOC Trig";
    begin
        Arm('NOTHING', true);
        T.DeleteAll();
        T.PK := 'A';
        T.Insert();
        Commit();
        T.Get('A');
        T.Val := 'new';
        T.Modify(true);
        Launch();
        Check(false, 'not read', 'old none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesAnExtendedTable()
    var
        T: Record "NB SOC Extended";
    begin
        Arm('NOTHING', true);
        T.DeleteAll();
        T.PK := 'A';
        T.Insert();
        Commit();
        T.Get('A');
        T.Val := 'new';
        T.Modify();
        Launch();
        Check(false, 'not read', 'old none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_ModifiesASubscribedTable()
    var
        T: Record "NB SOC Subscribed";
    begin
        Arm('NOTHING', true);
        T.DeleteAll();
        T.PK := 'A';
        T.Insert();
        Commit();
        T.Get('A');
        T.Val := 'new';
        T.Modify();
        Launch();
        Check(false, 'not read', 'old none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_InCodeunitRun()
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        Codeunit.Run(Codeunit::"NB SOC Starter");
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure Starter_InAPageTrigger()
    var
        P: TestPage "NB SOC Page";
    begin
        Arm('GETA', true);
        Tool.SetRow('A', 'new');
        P.OpenView();
        P.Close();
        Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;
}

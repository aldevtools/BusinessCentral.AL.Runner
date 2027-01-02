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

    // The session fails to open its company, or fails before a Commit.

    [Test]
    procedure OpenFails_Function_Commit()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    local procedure LaunchFails()
    begin
        if StartSession(Id, Codeunit::"NB SOC Ran") then
            Error('started');
        WaitForEnd();
    end;

    // What the subscriber committed before its error stays.
    [Test]
    procedure OpenFails_Function_AfterACommit()
    begin
        Arm('OPENCOMMITERROR', true);
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(false, 'open', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure OpenFails_Function_Rollback()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(false, 'nothing', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure OpenFails_Function_AfterAWrite()
    begin
        Arm('OPENWRITEERROR', true);
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    // Refused: the subscriber reads the changed row.
    [Test]
    procedure OpenFails_ReadsTheChangedRow()
    begin
        Arm('OPENREADERROR', true);
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure OpenFails_Function_Timeout()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        if StartSession(Id, Codeunit::"NB SOC Ran", 60000) then
            Error('started');
        WaitForEnd();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    // The asserterror takes back the change of the starter.
    [Test]
    procedure OpenFails_Statement_Asserterror()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        asserterror StartSession(Id, Codeunit::"NB SOC Ran");
        Check(true, 'nothing', 'old none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure OpenFails_Statement_TryFunction_Commit()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        if TryStatement() then
            Error('the statement raised no error');
        WaitForEnd();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure OpenFails_Statement_TryFunction_Rollback()
    begin
        Arm('OPENERROR', true);
        Tool.SetRow('A', 'new');
        if TryStatement() then
            Error('the statement raised no error');
        WaitForEnd();
        Check(false, 'nothing', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [TryFunction]
    local procedure TryStatement()
    begin
        StartSession(Id, Codeunit::"NB SOC Ran");
    end;

    [Test]
    procedure SessionFailsBeforeACommit_Function_Commit()
    begin
        Arm('FAILNOW', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure SessionFailsBeforeACommit_Function_Rollback()
    begin
        Arm('FAILNOW', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(false, 'nothing', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure SessionFailsBeforeACommit_Statement()
    begin
        Arm('FAILNOW', true);
        Tool.SetRow('A', 'new');
        StartSession(Id, Codeunit::"NB SOC Ran");
        WaitForEnd();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    [Test]
    procedure SessionFailsBeforeACommit_AfterTheGet()
    begin
        Arm('GETAFAILNOW', true);
        Tool.SetRow('A', 'new');
        Launch();
        Check(true, 'nothing', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC');
    end;

    // More than one write of the row after its one Get: each letter of Steps is an Insert, a Modify or a Delete, which writes
    // the value w1, w2 and so on.
    local procedure Writes(PK: Code[10]; Steps: Text)
    var
        R: Record "NB SOC Row";
        I: Integer;
    begin
        if not R.Get(PK) then
            R.PK := PK;
        for I := 1 to StrLen(Steps) do begin
            R.Val := CopyStr('w' + Format(I), 1, MaxStrLen(R.Val));
            case Steps[I] of
                'I':
                    R.Insert();
                'M':
                    R.Modify();
                'D':
                    R.Delete();
            end;
        end;
    end;

    local procedure WritesOfA(Steps: Text; Commits: Boolean; Own: Text)
    var
        Pers: Text;
        AtEnd: Text;
    begin
        Pers := ' none 1033/1033/UTC';
        AtEnd := 'old';
        if Commits then
            AtEnd := Own;
        Arm('GETA', true);
        Writes('A', Steps);
        Launch();
        Check(Commits, 'old', Own + Pers, AtEnd + Pers);
    end;

    local procedure WritesOfC(Steps: Text; Commits: Boolean; Own: Text)
    var
        AtEnd: Text;
    begin
        AtEnd := 'none';
        if Commits then
            AtEnd := Own;
        Arm('GETC', true);
        Writes('C', Steps);
        Launch();
        Check(Commits, 'none', 'old ' + Own + ' 1033/1033/UTC', 'old ' + AtEnd + ' 1033/1033/UTC');
    end;

    [Test]
    procedure Writes_ModifyModify_Rollback()
    begin
        WritesOfA('MM', false, 'w2');
    end;

    [Test]
    procedure Writes_ModifyDelete_Commit()
    begin
        WritesOfA('MD', true, 'none');
    end;

    [Test]
    procedure Writes_ModifyDelete_Rollback()
    begin
        WritesOfA('MD', false, 'none');
    end;

    [Test]
    procedure Writes_DeleteInsert_Commit()
    begin
        WritesOfA('DI', true, 'w2');
    end;

    [Test]
    procedure Writes_DeleteInsert_Rollback()
    begin
        WritesOfA('DI', false, 'w2');
    end;

    [Test]
    procedure Writes_InsertModify_Commit()
    begin
        WritesOfC('IM', true, 'w2');
    end;

    [Test]
    procedure Writes_InsertModify_Rollback()
    begin
        WritesOfC('IM', false, 'w2');
    end;

    [Test]
    procedure Writes_InsertDelete_Commit()
    begin
        WritesOfC('ID', true, 'none');
    end;

    [Test]
    procedure Writes_InsertDelete_Rollback()
    begin
        WritesOfC('ID', false, 'none');
    end;

    [Test]
    procedure Writes_ModifyModifyModify()
    begin
        WritesOfA('MMM', true, 'w3');
    end;

    [Test]
    procedure Writes_ModifyDeleteInsert()
    begin
        WritesOfA('MDI', true, 'w3');
    end;

    [Test]
    procedure Writes_DeleteInsertModify()
    begin
        WritesOfA('DIM', true, 'w3');
    end;

    [Test]
    procedure Writes_DeleteInsertDelete()
    begin
        WritesOfA('DID', true, 'none');
    end;

    [Test]
    procedure Writes_InsertModifyDelete()
    begin
        WritesOfC('IMD', true, 'none');
    end;

    [Test]
    procedure Writes_InsertDeleteInsert()
    begin
        WritesOfC('IDI', true, 'w3');
    end;

    // The starter reads the changed table through a FlowField of another table.

    // No cell exports the FlowField through an XmlPort, or loads it with another call than the measured one: a report, a
    // RecordRef, or another record method.
    [Test]
    procedure FlowField_ReportSortedByIt_AfterTheModify()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        Report.Run(Report::"NB SOC Sorted", false);
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_RecordRefSortedByIt_AfterTheModify()
    var
        H: Record "NB SOC Holder";
        Ref: RecordRef;
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetCurrentKey(Looked);
        Ref.GetTable(H);
        Ref.FindFirst();
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_RecordRefAutoCalc_AfterTheModify()
    var
        H: Record "NB SOC Holder";
        Ref: RecordRef;
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetAutoCalcFields(Looked);
        Ref.GetTable(H);
        Ref.FindFirst();
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_XmlPortExport_AfterTheModify()
    var
        H: Record "NB SOC Holder";
        Buffer: Record "NB SOC Blob" temporary;
        Target: OutStream;
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        Buffer.Data.CreateOutStream(Target);
        Xmlport.Export(Xmlport::"NB SOC Export", Target, H);
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_AutoCalc_FindFirst_AfterTheModify()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetAutoCalcFields(Looked);
        H.FindFirst();
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_SortByIt_FindSet_AfterTheModify()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetCurrentKey(Looked);
        H.FindSet();
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    local procedure ArmHolder(var H: Record "NB SOC Holder")
    var
        R: Record "NB SOC Row";
    begin
        H.DeleteAll();
        H.PK := 'A';
        H.Insert();
        Arm('GETA', true);
        R.Get('A');
        R.Amt := 2;
        R.Modify();
        Commit();
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('FlowField <%1>, expected <%2>', Actual, Expected);
    end;

    local procedure CheckHolder(Commits: Boolean)
    begin
        if Commits then
            Check(true, 'old', 'new none 1033/1033/UTC', 'new none 1033/1033/UTC')
        else
            Check(false, 'old', 'new none 1033/1033/UTC', 'old none 1033/1033/UTC');
    end;

    [Test]
    procedure FlowField_BeforeTheGet()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        H.CalcFields(Looked);
        Tool.SetRow('A', 'new');
        Launch();
        Same(H.Looked, 'old');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_BetweenGetAndModify()
    var
        H: Record "NB SOC Holder";
        R: Record "NB SOC Row";
    begin
        ArmHolder(H);
        R.Get('A');
        H.CalcFields(Looked);
        R.Val := 'new';
        R.Modify();
        Launch();
        Same(H.Looked, 'old');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_AfterTheModify_Commit()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.CalcFields(Looked);
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_AfterTheModify_Rollback()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.CalcFields(Looked);
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(false);
    end;

    [Test]
    procedure FlowField_EveryMethod_BeforeTheModify()
    var
        H: Record "NB SOC Holder";
        R: Record "NB SOC Row";
    begin
        ArmHolder(H);
        R.Get('A');
        H.CalcFields(Summed, Counted, There, Averaged, Least, Most);
        R.Val := 'new';
        R.Amt := 6;
        R.Modify();
        Launch();
        Same(Methods(H), '2 2 Yes 1 0 2');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_EveryMethod_AfterTheModify()
    var
        H: Record "NB SOC Holder";
        R: Record "NB SOC Row";
    begin
        ArmHolder(H);
        R.Get('A');
        R.Val := 'new';
        R.Amt := 6;
        R.Modify();
        H.CalcFields(Summed, Counted, There, Averaged, Least, Most);
        Launch();
        Same(Methods(H), '6 2 Yes 3 0 6');
        CheckHolder(true);
    end;

    local procedure Methods(H: Record "NB SOC Holder"): Text
    begin
        exit(
            Format(H.Summed) + ' ' + Format(H.Counted) + ' ' + Format(H.There) + ' ' + Format(H.Averaged) + ' ' +
            Format(H.Least) + ' ' + Format(H.Most));
    end;

    [Test]
    procedure FlowField_AutoCalc_BeforeTheModify()
    var
        H: Record "NB SOC Holder";
        R: Record "NB SOC Row";
    begin
        ArmHolder(H);
        R.Get('A');
        H.SetAutoCalcFields(Looked);
        H.Get('A');
        R.Val := 'new';
        R.Modify();
        Launch();
        Same(H.Looked, 'old');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_AutoCalc_AfterTheModify()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetAutoCalcFields(Looked);
        H.Get('A');
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_OfATemporaryRecord()
    var
        H: Record "NB SOC Holder";
        Temp: Record "NB SOC Holder" temporary;
    begin
        ArmHolder(H);
        Temp.PK := 'A';
        Temp.Insert();
        Tool.SetRow('A', 'new');
        Temp.CalcFields(Looked);
        Launch();
        Same(Temp.Looked, 'new');
        CheckHolder(true);
    end;

    // Refused: something is set on the record that holds the FlowField.
    [Test]
    procedure FlowField_OfAFilteredRecord()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetRange(Looked, 'new');
        H.FindFirst();
        Launch();
        CheckHolder(true);
    end;

    // The other routes that calculate the FlowField.

    [Test]
    procedure FlowField_SortByIt_BeforeTheModify()
    var
        H: Record "NB SOC Holder";
        R: Record "NB SOC Row";
    begin
        ArmHolder(H);
        R.Get('A');
        H.SetCurrentKey(Looked);
        H.FindFirst();
        R.Val := 'new';
        R.Modify();
        Launch();
        Same(H.Looked, 'old');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_SortByIt_AfterTheModify()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.SetCurrentKey(Looked);
        H.FindFirst();
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_FieldRef_OfATemporaryRecord()
    var
        H: Record "NB SOC Holder";
        Temp: Record "NB SOC Holder" temporary;
        Ref: RecordRef;
        FRef: FieldRef;
    begin
        ArmHolder(H);
        Temp.PK := 'A';
        Temp.Insert();
        Tool.SetRow('A', 'new');
        Ref.GetTable(Temp);
        FRef := Ref.Field(2);
        FRef.CalcField();
        Launch();
        Same(Format(FRef.Value()), 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_OfAMarkedRecord()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.Mark(true);
        H.CalcFields(Looked);
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_OfAMarkedOnlyRecord()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.Mark(true);
        H.MarkedOnly(true);
        H.CalcFields(Looked);
        Launch();
        Same(H.Looked, 'new');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_BySourceCondition()
    var
        H: Record "NB SOC Holder";
        O: Record "NB SOC Outer";
    begin
        ArmHolder(H);
        O.DeleteAll();
        O.PK := 'A';
        O.Insert();
        Commit();
        Tool.SetRow('A', 'new');
        O.CalcFields(ByNew, ByOld);
        Launch();
        Same(Format(O.ByNew) + ' ' + Format(O.ByOld), '1 0');
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_ByFieldCondition()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        H.CalcFields(Same);
        Launch();
        Same(Format(H.Same), '1');
        CheckHolder(true);
    end;

    // Refused: FieldRef.CalcField of a stored holder, and a page control.
    [Test]
    procedure FlowField_FieldRef_OfAStoredRecord()
    var
        H: Record "NB SOC Holder";
        Ref: RecordRef;
        FRef: FieldRef;
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        Ref.GetTable(H);
        FRef := Ref.Field(2);
        FRef.CalcField();
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_OnATemporaryPage()
    var
        H: Record "NB SOC Holder";
        P: TestPage "NB SOC Temp Page";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        P.OpenView();
        Same(P.Looked.Value(), 'new');
        P.Close();
        Launch();
        CheckHolder(true);
    end;

    [Test]
    procedure FlowField_OnAPage()
    var
        H: Record "NB SOC Holder";
        P: TestPage "NB SOC Holder Page";
    begin
        ArmHolder(H);
        Tool.SetRow('A', 'new');
        P.OpenView();
        P.First();
        Same(P.Looked.Value(), 'new');
        P.Close();
        Launch();
        CheckHolder(true);
    end;

    // Refused: the FlowField is the only read of the table.
    [Test]
    procedure FlowField_WithoutAGet()
    var
        H: Record "NB SOC Holder";
    begin
        ArmHolder(H);
        H.CalcFields(Looked);
        Tool.AddRow('C', 'new');
        Launch();
        Same(H.Looked, 'old');
        Check(true, 'old', 'old new 1033/1033/UTC', 'old new 1033/1033/UTC');
    end;
}

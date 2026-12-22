// Round 6 neighbors (generated shapes; the expected text of each test is the answer of main). A test passes when the head gives the
// same rows, log, return value and last error as main; a test that differs has a row in differences.tsv.
codeunit 52436 "NNL Tests 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NNL Log";
        Setup: Codeunit "NNL Setup";

    local procedure Start(Where: Text; Act: Integer)
    var
        Row: Record "NNL Row";
    begin
        Row.DeleteAll(false);
        Row.K := 'OLD2';
        Row.V := 'stored2';
        Row.Insert(false);
        Row.K := 'OLD3';
        Row.V := 'stored3';
        Row.Insert(false);
        Log.Reset();
        Setup.Arm(Where, Act);
        Commit();
    end;

    local procedure Seed()
    var
        P: Record "NNL Plain";
    begin
        P.DeleteAll(false);
        P.K := 'P1';
        P.V := 'stored';
        P.Insert(false);
        P.K := 'P2';
        P.V := 'second';
        P.Insert(false);
        Commit();
    end;

    local procedure SysSeed()
    var
        S: Record "NNL Sys";
        SysAct: Codeunit "NNL Sys Act";
    begin
        SysAct.Arm('');
        S.DeleteAll(false);
        S.K := 'A';
        S.V := 'stored';
        S.Insert(false);
        Commit();
    end;

    // The error of a duplicate Insert that is pending is raised at the next access of the table; take it here.
    local procedure FlushRow()
    var
        R: Record "NNL Row";
    begin
        asserterror begin
            R.FindFirst();
            Error('flushed');
        end;
    end;

    local procedure FlushPlain()
    var
        P: Record "NNL Plain";
    begin
        asserterror begin
            P.FindFirst();
            Error('flushed');
        end;
    end;

    local procedure FlushSys()
    var
        S: Record "NNL Sys";
    begin
        asserterror begin
            S.FindFirst();
            Error('flushed');
        end;
    end;

    local procedure Error80(): Text
    begin
        exit(GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 80));
    end;

    local procedure ObserveRow(Returned: Text): Text
    var
        R: Record "NNL Row";
        Seen: Text;
    begin
        if R.FindSet() then
            repeat
                Seen += StrSubstNo(' %1=%2', R.K, R.V);
            until R.Next() = 0;
        exit(StrSubstNo('rows%1; log%2; returned %3; last error %4', Seen, Log.Dump(), Returned, Error80()));
    end;

    local procedure ObservePlain(): Text
    var
        P: Record "NNL Plain";
        Seen: Text;
    begin
        if P.FindSet() then
            repeat
                Seen += StrSubstNo(' %1=%2', P.K, P.V);
            until P.Next() = 0;
        exit(StrSubstNo('rows%1; last error %2', Seen, Error80()));
    end;

    local procedure ObserveSys(Returned: Text): Text
    var
        S: Record "NNL Sys";
        Seen: Text;
    begin
        if S.FindSet() then
            repeat
                Seen += StrSubstNo(' %1=%2', S.K, S.V);
            until S.Next() = 0;
        exit(StrSubstNo('rows%1; returned %2; last error %3', Seen, Returned, Error80()));
    end;

    local procedure Verify(TestName: Text; Got: Text)
    var
        Main: Codeunit "NNL Main Answers";
    begin
        if Got <> Main.Answer(TestName) then
            Error('%1 differs from main: got [%2]', TestName, Got);
    end;

    // Shape A: a temporary outer record, the nested Insert(true) on a local record of the table. Main refuses it.
    [Test]
    procedure Keep_Nested_OuterTemporaryModify_InsertTrue()
    var
        Row: Record "NNL Row" temporary;
    begin
        Start('EM', 1);
        Row.K := 'OLD2';
        Row.V := 'tmp';
        Row.Insert(false);
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Verify('Keep_Nested_OuterTemporaryModify_InsertTrue', ObserveRow(''));
    end;

    // Shape A: an outer record with a filter form that no call admits.
    [Test]
    procedure Keep_Nested_OuterFilteredModify_InsertTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 1);
        Row.SetFilter(K, 'OLD2|OLD3');
        Row.FindFirst();
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Verify('Keep_Nested_OuterFilteredModify_InsertTrue', ObserveRow(''));
    end;

    // Shape B: a whole write into the outer record, so no call opens for its Modify(true); the trigger hands Rec by var to a procedure that runs Insert(true) on it.
    [Test]
    procedure Keep_Nested_OuterWholeWriteModify_RecByVarInsert()
    var
        Row: Record "NNL Row";
        Src: Record "NNL Row";
    begin
        Start('EMV', 0);
        Src.Get('OLD2');
        Row := Src;
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Verify('Keep_Nested_OuterWholeWriteModify_RecByVarInsert', ObserveRow(''));
    end;

    // Shape B without the whole write: Rec by var, Insert(true) on it (cells EM_R1V_InsOther).
    [Test]
    procedure Keep_Nested_OuterModify_RecByVarInsert()
    var
        Row: Record "NNL Row";
    begin
        Start('EMV', 0);
        Row.Get('OLD2');
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Verify('Keep_Nested_OuterModify_RecByVarInsert', ObserveRow(''));
    end;

    // The nested write of the row is Modify(false), a ModifyAll or an Insert(false) of the existing key; the outer statement is Modify(true), Modify(false), Delete(true), Rename or a row of a DeleteAll(true).
    [Test]
    procedure Keep_Nested_ModifyFalseSameRow_ModifyTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 19);
        Row.Get('OLD2');
        Row.V := 'x';
        Row.Modify(true);
        Verify('Keep_Nested_ModifyFalseSameRow_ModifyTrue', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_ModifyAllSameRow_ModifyTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 20);
        Row.Get('OLD2');
        Row.V := 'x';
        Row.Modify(true);
        Verify('Keep_Nested_ModifyAllSameRow_ModifyTrue', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_ModifyFalseSameRow_DeleteTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 19);
        Row.Get('OLD2');
        Row.Delete(true);
        Verify('Keep_Nested_ModifyFalseSameRow_DeleteTrue', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_ModifyAllSameRow_DeleteTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 20);
        Row.Get('OLD2');
        Row.Delete(true);
        Verify('Keep_Nested_ModifyAllSameRow_DeleteTrue', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_ModifyTrueSameRow_OuterDeleteAll()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 18);
        Row.SetRange(K, 'OLD2');
        Row.DeleteAll(true);
        Verify('Keep_Nested_ModifyTrueSameRow_OuterDeleteAll', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_ModifyTrueSameRow_ModifyFalse()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 18);
        Row.Get('OLD2');
        Row.V := 'x';
        Row.Modify(false);
        Verify('Keep_Nested_ModifyTrueSameRow_ModifyFalse', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_InsertFalseDup_ModifyTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 21);
        Row.Get('OLD2');
        Row.V := 'x';
        Row.Modify(true);
        FlushRow();
        Verify('Keep_Nested_InsertFalseDup_ModifyTrue', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_InsertTrueDup_OuterDeleteAll()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 17);
        Row.SetRange(K, 'OLD2');
        Row.DeleteAll(true);
        FlushRow();
        Verify('Keep_Nested_InsertTrueDup_OuterDeleteAll', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Nested_InsertTrueDup_ModifyFalse()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 17);
        Row.Get('OLD2');
        Row.V := 'x';
        Row.Modify(false);
        Verify('Keep_Nested_InsertTrueDup_ModifyFalse', ObserveRow(''));
    end;

    // Round 6, HIGH 5: Insert of a record that holds a stored row's key and SystemId. The cells use an extension's OnInsert that hands Rec by var to a codeunit that fetches the row (statement form); the guarded form, the table's own trigger and a subscriber are the neighbors.
    [Test]
    procedure Sys_ExtensionTriggerFetch_InsertStatement()
    var
        Row: Record "NNL Row";
    begin
        Start('EIG', 0);
        Row.Init();
        Row.K := 'NEW';
        Row.V := 'buf';
        asserterror Row.Insert(true);
        Verify('Sys_ExtensionTriggerFetch_InsertStatement', ObserveRow(''));
    end;

    [Test]
    procedure Keep_Sys_ExtensionTriggerFetch_InsertGuarded()
    var
        Row: Record "NNL Row";
        Returned: Text;
    begin
        Start('EIG', 0);
        Row.Init();
        Row.K := 'NEW';
        Row.V := 'buf';
        if Row.Insert(true) then Returned := 'true' else Returned := 'false';
        Verify('Keep_Sys_ExtensionTriggerFetch_InsertGuarded', ObserveRow(Returned));
    end;

    [Test]
    procedure Keep_Sys_TableTrigger_InsertStatement()
    var
        S: Record "NNL Sys";
        SysAct: Codeunit "NNL Sys Act";
        Returned: Text;
    begin
        SysSeed();
        SysAct.Arm('T');
        S.Init();
        S.K := 'A';
        S.V := 'caller';
        asserterror S.Insert(true);
        Verify('Keep_Sys_TableTrigger_InsertStatement', ObserveSys(Returned));
    end;

    [Test]
    procedure Keep_Sys_TableTrigger_InsertGuarded()
    var
        S: Record "NNL Sys";
        SysAct: Codeunit "NNL Sys Act";
        Returned: Text;
    begin
        SysSeed();
        SysAct.Arm('T');
        S.Init();
        S.K := 'A';
        S.V := 'caller';
        if S.Insert(true) then Returned := 'true' else Returned := 'false';
        Verify('Keep_Sys_TableTrigger_InsertGuarded', ObserveSys(Returned));
    end;

    [Test]
    procedure Keep_Sys_Subscriber_InsertStatement()
    var
        S: Record "NNL Sys";
        SysAct: Codeunit "NNL Sys Act";
        Returned: Text;
    begin
        SysSeed();
        SysAct.Arm('S');
        S.Init();
        S.K := 'A';
        S.V := 'caller';
        asserterror S.Insert(true);
        Verify('Keep_Sys_Subscriber_InsertStatement', ObserveSys(Returned));
    end;

    [Test]
    procedure Keep_Sys_Subscriber_InsertGuarded()
    var
        S: Record "NNL Sys";
        SysAct: Codeunit "NNL Sys Act";
        Returned: Text;
    begin
        SysSeed();
        SysAct.Arm('S');
        S.Init();
        S.K := 'A';
        S.V := 'caller';
        if S.Insert(true) then Returned := 'true' else Returned := 'false';
        FlushSys();
        Verify('Keep_Sys_Subscriber_InsertGuarded', ObserveSys(Returned));
    end;

    // Round 6, HIGH 3 and 4: a writer that no cell measures (the table's own trigger, a subscriber of the table's events) writes the row of a plain statement or leaves a duplicate Insert pending, on a table without an extension.
    [Test]
    procedure Plain_TableTrigger_ModifyTrueSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_ModifyTrueSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyTrueSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_TableTrigger_ModifyTrueSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyTrueSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_ModifyTrueSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyTrueSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_TableTrigger_ModifyTrueSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyTrueSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 1);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_TableTrigger_ModifyTrueSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyFalseSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_ModifyFalseSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyFalseSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_TableTrigger_ModifyFalseSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyFalseSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_ModifyFalseSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyFalseSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_TableTrigger_ModifyFalseSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyFalseSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 2);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_TableTrigger_ModifyFalseSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyAllSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_ModifyAllSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyAllSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_TableTrigger_ModifyAllSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyAllSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_ModifyAllSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyAllSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_TableTrigger_ModifyAllSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_ModifyAllSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 3);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_TableTrigger_ModifyAllSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueDup_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_InsertTrueDup_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueDup_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertTrueDup_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueDup_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_InsertTrueDup_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueDup_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertTrueDup_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueDup_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 4);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertTrueDup_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertFalseDup_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_InsertFalseDup_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertFalseDup_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertFalseDup_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertFalseDup_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_InsertFalseDup_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertFalseDup_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertFalseDup_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertFalseDup_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 5);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        FlushPlain();
        Verify('Plain_TableTrigger_InsertFalseDup_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueOtherRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_TableTrigger_InsertTrueOtherRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueOtherRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_TableTrigger_InsertTrueOtherRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueOtherRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_TableTrigger_InsertTrueOtherRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueOtherRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_TableTrigger_InsertTrueOtherRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_TableTrigger_InsertTrueOtherRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('T', 6);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_TableTrigger_InsertTrueOtherRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyTrueSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_Subscriber_ModifyTrueSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyTrueSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_Subscriber_ModifyTrueSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyTrueSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_Subscriber_ModifyTrueSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyTrueSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 1);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_Subscriber_ModifyTrueSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyTrueSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 1);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_Subscriber_ModifyTrueSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyFalseSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_Subscriber_ModifyFalseSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyFalseSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_Subscriber_ModifyFalseSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyFalseSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_Subscriber_ModifyFalseSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyFalseSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 2);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_Subscriber_ModifyFalseSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyFalseSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 2);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_Subscriber_ModifyFalseSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyAllSameRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_Subscriber_ModifyAllSameRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyAllSameRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_Subscriber_ModifyAllSameRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyAllSameRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_Subscriber_ModifyAllSameRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyAllSameRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 3);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_Subscriber_ModifyAllSameRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_ModifyAllSameRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 3);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_Subscriber_ModifyAllSameRow_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueDup_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        FlushPlain();
        Verify('Plain_Subscriber_InsertTrueDup_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueDup_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertTrueDup_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueDup_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        FlushPlain();
        Verify('Plain_Subscriber_InsertTrueDup_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueDup_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 4);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertTrueDup_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueDup_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 4);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertTrueDup_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertFalseDup_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        FlushPlain();
        Verify('Plain_Subscriber_InsertFalseDup_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertFalseDup_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertFalseDup_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertFalseDup_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        FlushPlain();
        Verify('Plain_Subscriber_InsertFalseDup_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertFalseDup_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 5);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertFalseDup_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertFalseDup_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 5);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        FlushPlain();
        Verify('Plain_Subscriber_InsertFalseDup_DelAllT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueOtherRow_ModF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(false);
        Verify('Plain_Subscriber_InsertTrueOtherRow_ModF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueOtherRow_ModT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Modify(true);
        Verify('Plain_Subscriber_InsertTrueOtherRow_ModT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueOtherRow_DelF()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(false);
        Verify('Plain_Subscriber_InsertTrueOtherRow_DelF', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueOtherRow_DelT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 6);
        P.Get('P1');
        P.V := 'caller';
        P.Delete(true);
        Verify('Plain_Subscriber_InsertTrueOtherRow_DelT', ObservePlain());
    end;

    [Test]
    procedure Plain_Subscriber_InsertTrueOtherRow_DelAllT()
    var
        P: Record "NNL Plain";
        PlainAct: Codeunit "NNL Plain Act";
    begin
        Seed();
        PlainAct.Arm('S', 6);
        P.Get('P1');
        P.V := 'caller';
        P.SetRange(K, 'P1');
        P.DeleteAll(true);
        Verify('Plain_Subscriber_InsertTrueOtherRow_DelAllT', ObservePlain());
    end;
}

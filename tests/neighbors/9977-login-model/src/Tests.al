// Setup-ask neighbors. The measured cells (corpus PR 1869): an Insert of a partner table inside another table's ask asks
// nothing (InsertInsideAsk_PartnerTable); a failing ask of the first Insert leaves the table asked for a later plain
// Insert (FailingAsk_ThenInsert, FailingAsk_Twice). The other tests are shapes that keep main's answer; each asserts it.
codeunit 52740 "NM Ask Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure InsertInsideAsk_PartnerTable()
    var
        Target: Record "NM Target";
        Log: Record "NM Log";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('0', Format(Asks.Count(Database::"NM Log")), 'log asks inside the ask');
        Log."No." := 2;
        Log.Insert();
        // Main: the table counts as asked once the ask ran, so a later write asks nothing.
        Assert.Equal('0', Format(Asks.Count(Database::"NM Log")), 'log asks after a write outside the ask');
    end;

    [Test]
    procedure ModifyInsideAsk()
    var
        Target: Record "NM ModTarget";
        ModLog: Record "NM ModLog";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        ModLog."No." := 1;
        ModLog.Insert();
        Target."No." := 1;
        Target.Insert();
        ModLog.Get(1);
        Assert.Equal('1', Format(ModLog.Hits), 'modified inside the ask');
        Assert.Equal('1', Format(Asks.Count(Database::"NM ModLog")), 'modlog asks');
    end;

    [Test]
    procedure DeleteInsideAsk()
    var
        Target: Record "NM DelTarget";
        DelLog: Record "NM DelLog";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        DelLog."No." := 1;
        DelLog.Insert();
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('0', Format(DelLog.Count()), 'deleted inside the ask');
        Assert.Equal('1', Format(Asks.Count(Database::"NM DelLog")), 'dellog asks');
    end;

    [Test]
    procedure TemporaryInsertInsideAsk()
    var
        Target: Record "NM TempTarget";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM TempTarget")), 'target asks');
        Assert.Equal('0', Format(Asks.Count(Database::"NM TmpLog")), 'temporary log asks');
    end;

    [Test]
    procedure InsertInsideAsk_MicrosoftTable()
    var
        Target: Record "NM MsTarget";
        MsLog: Record "NM MS Log";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('1', Format(MsLog.Count()), 'ms log rows');
        Assert.Equal('1', Format(Asks.Count(Database::"NM MS Log")), 'ms log asks inside the ask');
    end;

    [Test]
    procedure FailingAsk_ThenInsert()
    var
        Boom: Record "NM Boom";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM Boom"), GetLastErrorText(), 'first insert');
        Boom."No." := 2;
        Boom.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM Boom")), 'boom asks');
        Assert.Equal('1', Format(Boom.Count()), 'boom rows');
    end;

    [Test]
    procedure FailingAsk_ThenModify()
    var
        Boom: Record "NM Boom2";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom.Insert();
        Boom.Txt := 'changed';
        // Main: a Modify after the failed ask asks again, and the ask fails again.
        asserterror Boom.Modify();
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM Boom2"), GetLastErrorText(), 'modify');
        Assert.Equal('2', Format(Asks.Count(Database::"NM Boom2")), 'boom2 asks');
    end;

    [Test]
    procedure FailingAsk_ThenDelete()
    var
        Boom: Record "NM BoomDel";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom.Insert();
        asserterror Boom.Delete();
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM BoomDel"), GetLastErrorText(), 'delete');
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomDel")), 'boomdel asks');
    end;

    [Test]
    procedure FailingAsk_RecordRef()
    var
        RR: RecordRef;
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        RR.Open(Database::"NM BoomRR");
        RR.Field(1).Value := 1;
        asserterror RR.Insert();
        RR.Field(1).Value := 2;
        asserterror RR.Insert();
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomRR")), 'boomrr asks');
    end;

    [Test]
    procedure FailingAsk_RunTrigger()
    var
        Boom: Record "NM BoomRT";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert(true);
        Boom."No." := 2;
        asserterror Boom.Insert();
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomRT")), 'boomrt asks');
    end;

    [Test]
    procedure FailingAsk_CodeunitRun()
    var
        Boom: Record "NM BoomRun";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Assert.Equal('No', Format(Codeunit.Run(Codeunit::"NM Boom Runner")), 'run');
        Boom."No." := 2;
        asserterror Boom.Insert();
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomRun")), 'boomrun asks');
    end;

    [Test]
    procedure FailingAskRuntimeError_ThenInsert()
    var
        Boom: Record "NM BoomGet";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom."No." := 2;
        asserterror Boom.Insert();
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomGet")), 'boomget asks');
    end;

    [Test]
    procedure InsertInsideAsk_RecordRef()
    var
        Target: Record "NM RRTarget";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM RRLog")), 'rrlog asks inside the ask');
    end;

    [Test]
    procedure InsertInsideAsk_RunTrigger()
    var
        Target: Record "NM RTTarget";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM RTLog")), 'rtlog asks inside the ask');
    end;

    [Test]
    procedure FailingAsk_Twice()
    var
        Boom: Record "NM Boom3";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom."No." := 2;
        Boom.Insert();
        Boom."No." := 3;
        Boom.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM Boom3")), 'boom3 asks');
        Assert.Equal('2', Format(Boom.Count()), 'boom3 rows');
    end;

    [Test]
    procedure FailingAsk_ReturnValue()
    var
        Boom: Record "NM BoomRV";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror if Boom.Insert() then;
        Boom."No." := 2;
        // Main: the Insert after a failed ask of the return-value form asks again, and the ask fails again.
        asserterror Boom.Insert();
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM BoomRV"), GetLastErrorText(), 'second insert');
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomRV")), 'boomrv asks');
    end;

    [Test]
    procedure InsertInsideAsk_ReturnValue()
    var
        Target: Record "NM RVTarget";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Target."No." := 1;
        Target.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NM RVLog")), 'rvlog asks inside the ask');
    end;

    [Test]
    procedure FailingAsk_BeforeNextTest()
    var
        Boom: Record "NM BoomNext";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
    end;

    [Test]
    procedure FailingAsk_ThenInsertNextTest()
    var
        Boom: Record "NM BoomNext";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 2;
        // Main: an Insert in the next test method asks again, and the ask fails again.
        asserterror Boom.Insert();
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM BoomNext"), GetLastErrorText(), 'next test insert');
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomNext")), 'boomnext asks');
    end;

    [Test]
    procedure FailingAsk_ThenInsertInHelper()
    var
        Boom: Record "NM BoomHelp";
        Asks: Codeunit "NM Asks";
        Assert: Codeunit "NM Assert";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        // Main: an Insert in a called procedure asks again, and the ask fails again.
        asserterror InsertBoom(Boom, 2);
        Assert.Equal(StrSubstNo('NM ask failed for %1', Database::"NM BoomHelp"), GetLastErrorText(), 'helper insert');
        Assert.Equal('2', Format(Asks.Count(Database::"NM BoomHelp")), 'boomhelp asks');
    end;

    local procedure InsertBoom(var Boom: Record "NM BoomHelp"; No: Integer)
    begin
        Boom."No." := No;
        Boom.Insert();
    end;

    [Test]
    procedure InstallSession_InsertInsideAsk()
    var
        Res: Record "NM Result";
        Assert: Codeunit "NM Assert";
    begin
        Res.Get('INSTLOG');
        Assert.Equal('1', Res.Val, 'instlog asks in the install session');
    end;
}

// Login image neighbors: the hub's one login (held by the Disabled codeunits) left a JSON tree and an IsolatedStorage
// key; later codeunits start from that login.
codeunit 52750 "NM L1 Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure L1_JsonAndKeyOfTheLogin()
    var
        Holder: Codeunit "NM Login Holder";
        Assert: Codeunit "NM Assert";
        V: Text;
    begin
        Assert.Equal('{"a":1,"arr":["x"]}', Holder.Text(), 'json at login');
        Assert.Equal('1', Format(Holder.Int()), 'int at login');
        Holder.SetInt(2);
        IsolatedStorage.Get('nmKey', DataScope::Module, V);
        Assert.Equal('v1', V, 'key the login set');
        Holder.AddThroughToken('y');
        Assert.Equal('{"a":1,"arr":["x","y"]}', Holder.Text(), 'json after an add through the token');
        Commit();
    end;
}

codeunit 52751 "NM L2 Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    // SingleInstance state lasts for the session (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft):
    // L2 sees what L1 left.
    [Test]
    procedure L2_JsonKeptFromL1()
    var
        Holder: Codeunit "NM Login Holder";
        Assert: Codeunit "NM Assert";
    begin
        Assert.Equal('{"a":1,"arr":["x","y"]}', Holder.Text(), 'json L1 left');
    end;

    [Test]
    procedure L2_IntKeptFromL1()
    var
        Holder: Codeunit "NM Login Holder";
        Assert: Codeunit "NM Assert";
    begin
        Assert.Equal('2', Format(Holder.Int()), 'int L1 left');
    end;
}

codeunit 52752 "NM L3 Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure L3_TokenStillInTree()
    var
        Holder: Codeunit "NM Login Holder";
        Assert: Codeunit "NM Assert";
        V: Text;
        Before: Text;
    begin
        Before := Holder.Text();
        Holder.AddThroughToken('z');
        Assert.Equal(CopyStr(Before, 1, StrLen(Before) - 2) + ',"z"]}', Holder.Text(), 'token adds to the tree it came from');
        IsolatedStorage.Get('nmKey', DataScope::Module, V);
        Assert.Equal('v1', V, 'key the login set');
    end;
}

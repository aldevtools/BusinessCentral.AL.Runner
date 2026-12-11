// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): page kind NoType (HIGH 3)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: NoType.

codeunit 50262 "BgCache P NoType"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cell: Codeunit "BgCache Cell";
        Assert: Codeunit Assert;
        Refused: Codeunit "BgCache Refused";

    // Not in the probe: a test that main and the head refuse alike runs first, so a refused step flags every later test of the
    // codeunit on both sides (ran-after-refused-step, ADR-083) and the table shows only what the change does.
    [Test]
    procedure A0_RefusedOnMainAndHead()
    begin
        Refused.Attempt();
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insL_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('NoType', 'N', 'M', 'insL', 'Get', 'KS121'), 'NoRead_KMissing_RunNoType_insL_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('NoType', 'N', 'M', 'insL', 'First', 'KS122'), 'NoRead_KMissing_RunNoType_insL_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('NoType', 'N', 'M', 'insL_insK', 'Get', 'KS123'), 'NoRead_KMissing_RunNoType_insL_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('NoType', 'N', 'M', 'insL_insK', 'First', 'KS124'), 'NoRead_KMissing_RunNoType_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('NoType', 'N', 'M', 'insK_nc', 'Get', 'KS125'), 'NoRead_KMissing_RunNoType_insK_nc_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunNoType_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('NoType', 'N', 'M', 'insK_nc', 'First', 'KS126'), 'NoRead_KMissing_RunNoType_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insL', 'Get', 'KS127'), 'TestGet_KMissing_RunNoType_insL_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insL', 'First', 'KS128'), 'TestGet_KMissing_RunNoType_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insL_insK', 'Get', 'KS129'), 'TestGet_KMissing_RunNoType_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insL_insK', 'First', 'KS130'), 'TestGet_KMissing_RunNoType_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insK_nc', 'Get', 'KS131'), 'TestGet_KMissing_RunNoType_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunNoType_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TG', 'M', 'insK_nc', 'First', 'KS132'), 'TestGet_KMissing_RunNoType_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insL', 'Get', 'KS133'), 'TestFindFirst_KMissing_RunNoType_insL_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insL', 'First', 'KS134'), 'TestFindFirst_KMissing_RunNoType_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insL_insK', 'Get', 'KS135'), 'TestFindFirst_KMissing_RunNoType_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insL_insK', 'First', 'KS136'), 'TestFindFirst_KMissing_RunNoType_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insK_nc', 'Get', 'KS137'), 'TestFindFirst_KMissing_RunNoType_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunNoType_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'TF', 'M', 'insK_nc', 'First', 'KS138'), 'TestFindFirst_KMissing_RunNoType_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insL', 'Get', 'KS139'), 'WorkerRead_KMissing_RunNoType_insL_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insL', 'First', 'KS140'), 'WorkerRead_KMissing_RunNoType_insL_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insL_insK', 'Get', 'KS141'), 'WorkerRead_KMissing_RunNoType_insL_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insL_insK', 'First', 'KS142'), 'WorkerRead_KMissing_RunNoType_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insK_nc', 'Get', 'KS143'), 'WorkerRead_KMissing_RunNoType_insK_nc_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunNoType_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('NoType', 'W', 'M', 'insK_nc', 'First', 'KS144'), 'WorkerRead_KMissing_RunNoType_insK_nc_WorkerFindFirst');
    end;
}

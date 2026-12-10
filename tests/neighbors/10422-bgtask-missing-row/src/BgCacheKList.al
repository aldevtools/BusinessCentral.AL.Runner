// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): page kind List (HIGH 3)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: List.

codeunit 50261 "BgCache P List"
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
    procedure NoRead_KMissing_RunList_insL_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('List', 'N', 'M', 'insL', 'Get', 'KS097'), 'NoRead_KMissing_RunList_insL_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('List', 'N', 'M', 'insL', 'First', 'KS098'), 'NoRead_KMissing_RunList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_RunList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('List', 'N', 'M', 'insL_insK', 'Get', 'KS099'), 'NoRead_KMissing_RunList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('List', 'N', 'M', 'insL_insK', 'First', 'KS100'), 'NoRead_KMissing_RunList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_RunList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('List', 'N', 'M', 'insK_nc', 'Get', 'KS101'), 'NoRead_KMissing_RunList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_RunList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('List', 'N', 'M', 'insK_nc', 'First', 'KS102'), 'NoRead_KMissing_RunList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insL', 'Get', 'KS103'), 'TestGet_KMissing_RunList_insL_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insL', 'First', 'KS104'), 'TestGet_KMissing_RunList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insL_insK', 'Get', 'KS105'), 'TestGet_KMissing_RunList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insL_insK', 'First', 'KS106'), 'TestGet_KMissing_RunList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insK_nc', 'Get', 'KS107'), 'TestGet_KMissing_RunList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_RunList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TG', 'M', 'insK_nc', 'First', 'KS108'), 'TestGet_KMissing_RunList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insL', 'Get', 'KS109'), 'TestFindFirst_KMissing_RunList_insL_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insL', 'First', 'KS110'), 'TestFindFirst_KMissing_RunList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insL_insK', 'Get', 'KS111'), 'TestFindFirst_KMissing_RunList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insL_insK', 'First', 'KS112'), 'TestFindFirst_KMissing_RunList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insK_nc', 'Get', 'KS113'), 'TestFindFirst_KMissing_RunList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_RunList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'TF', 'M', 'insK_nc', 'First', 'KS114'), 'TestFindFirst_KMissing_RunList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insL', 'Get', 'KS115'), 'WorkerRead_KMissing_RunList_insL_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insL', 'First', 'KS116'), 'WorkerRead_KMissing_RunList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insL_insK', 'Get', 'KS117'), 'WorkerRead_KMissing_RunList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insL_insK', 'First', 'KS118'), 'WorkerRead_KMissing_RunList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insK_nc', 'Get', 'KS119'), 'WorkerRead_KMissing_RunList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_RunList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('List', 'W', 'M', 'insK_nc', 'First', 'KS120'), 'WorkerRead_KMissing_RunList_insK_nc_WorkerFindFirst');
    end;
}

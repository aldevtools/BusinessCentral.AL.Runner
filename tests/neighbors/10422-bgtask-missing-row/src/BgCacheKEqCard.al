// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): page kind EqCard (HIGH 3)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: EqCard.

codeunit 50263 "BgCache P EqCard"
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
    procedure NoRead_KMissing_EqCard_insL_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqCard', 'N', 'M', 'insL', 'Get', 'KS145'), 'NoRead_KMissing_EqCard_insL_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqCard_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqCard', 'N', 'M', 'insL', 'First', 'KS146'), 'NoRead_KMissing_EqCard_insL_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqCard_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqCard', 'N', 'M', 'insL_insK', 'Get', 'KS147'), 'NoRead_KMissing_EqCard_insL_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqCard_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqCard', 'N', 'M', 'insL_insK', 'First', 'KS148'), 'NoRead_KMissing_EqCard_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqCard_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqCard', 'N', 'M', 'insK_nc', 'Get', 'KS149'), 'NoRead_KMissing_EqCard_insK_nc_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqCard_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqCard', 'N', 'M', 'insK_nc', 'First', 'KS150'), 'NoRead_KMissing_EqCard_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insL', 'Get', 'KS151'), 'TestGet_KMissing_EqCard_insL_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insL', 'First', 'KS152'), 'TestGet_KMissing_EqCard_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insL_insK', 'Get', 'KS153'), 'TestGet_KMissing_EqCard_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insL_insK', 'First', 'KS154'), 'TestGet_KMissing_EqCard_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insK_nc', 'Get', 'KS155'), 'TestGet_KMissing_EqCard_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqCard_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TG', 'M', 'insK_nc', 'First', 'KS156'), 'TestGet_KMissing_EqCard_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insL', 'Get', 'KS157'), 'TestFindFirst_KMissing_EqCard_insL_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insL', 'First', 'KS158'), 'TestFindFirst_KMissing_EqCard_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insL_insK', 'Get', 'KS159'), 'TestFindFirst_KMissing_EqCard_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insL_insK', 'First', 'KS160'), 'TestFindFirst_KMissing_EqCard_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insK_nc', 'Get', 'KS161'), 'TestFindFirst_KMissing_EqCard_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqCard_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'TF', 'M', 'insK_nc', 'First', 'KS162'), 'TestFindFirst_KMissing_EqCard_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insL', 'Get', 'KS163'), 'WorkerRead_KMissing_EqCard_insL_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insL', 'First', 'KS164'), 'WorkerRead_KMissing_EqCard_insL_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insL_insK', 'Get', 'KS165'), 'WorkerRead_KMissing_EqCard_insL_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insL_insK', 'First', 'KS166'), 'WorkerRead_KMissing_EqCard_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insK_nc', 'Get', 'KS167'), 'WorkerRead_KMissing_EqCard_insK_nc_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqCard_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqCard', 'W', 'M', 'insK_nc', 'First', 'KS168'), 'WorkerRead_KMissing_EqCard_insK_nc_WorkerFindFirst');
    end;
}

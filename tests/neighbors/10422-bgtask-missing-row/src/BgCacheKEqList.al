// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): page kind EqList (HIGH 3)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: EqList.

codeunit 50264 "BgCache P EqList"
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
    procedure NoRead_KMissing_EqList_insL_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqList', 'N', 'M', 'insL', 'Get', 'KS169'), 'NoRead_KMissing_EqList_insL_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqList', 'N', 'M', 'insL', 'First', 'KS170'), 'NoRead_KMissing_EqList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqList', 'N', 'M', 'insL_insK', 'Get', 'KS171'), 'NoRead_KMissing_EqList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqList', 'N', 'M', 'insL_insK', 'First', 'KS172'), 'NoRead_KMissing_EqList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqList', 'N', 'M', 'insK_nc', 'Get', 'KS173'), 'NoRead_KMissing_EqList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqList', 'N', 'M', 'insK_nc', 'First', 'KS174'), 'NoRead_KMissing_EqList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insL', 'Get', 'KS175'), 'TestGet_KMissing_EqList_insL_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insL', 'First', 'KS176'), 'TestGet_KMissing_EqList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insL_insK', 'Get', 'KS177'), 'TestGet_KMissing_EqList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insL_insK', 'First', 'KS178'), 'TestGet_KMissing_EqList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insK_nc', 'Get', 'KS179'), 'TestGet_KMissing_EqList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TG', 'M', 'insK_nc', 'First', 'KS180'), 'TestGet_KMissing_EqList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insL', 'Get', 'KS181'), 'TestFindFirst_KMissing_EqList_insL_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insL', 'First', 'KS182'), 'TestFindFirst_KMissing_EqList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insL_insK', 'Get', 'KS183'), 'TestFindFirst_KMissing_EqList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insL_insK', 'First', 'KS184'), 'TestFindFirst_KMissing_EqList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insK_nc', 'Get', 'KS185'), 'TestFindFirst_KMissing_EqList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'TF', 'M', 'insK_nc', 'First', 'KS186'), 'TestFindFirst_KMissing_EqList_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insL', 'Get', 'KS187'), 'WorkerRead_KMissing_EqList_insL_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insL', 'First', 'KS188'), 'WorkerRead_KMissing_EqList_insL_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insL_insK', 'Get', 'KS189'), 'WorkerRead_KMissing_EqList_insL_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insL_insK', 'First', 'KS190'), 'WorkerRead_KMissing_EqList_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insK_nc', 'Get', 'KS191'), 'WorkerRead_KMissing_EqList_insK_nc_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqList_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqList', 'W', 'M', 'insK_nc', 'First', 'KS192'), 'WorkerRead_KMissing_EqList_insK_nc_WorkerFindFirst');
    end;
}

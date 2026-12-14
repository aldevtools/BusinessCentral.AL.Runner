// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): page kind EqPart (HIGH 3)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: EqPart.

codeunit 50265 "BgCache P EqPart"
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
    procedure NoRead_KMissing_EqPart_insL_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqPart', 'N', 'M', 'insL', 'Get', 'KS193'), 'NoRead_KMissing_EqPart_insL_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqPart_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('EqPart', 'N', 'M', 'insL', 'First', 'KS194'), 'NoRead_KMissing_EqPart_insL_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqPart_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqPart', 'N', 'M', 'insL_insK', 'Get', 'KS195'), 'NoRead_KMissing_EqPart_insL_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqPart_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqPart', 'N', 'M', 'insL_insK', 'First', 'KS196'), 'NoRead_KMissing_EqPart_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_EqPart_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqPart', 'N', 'M', 'insK_nc', 'Get', 'KS197'), 'NoRead_KMissing_EqPart_insK_nc_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_EqPart_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('EqPart', 'N', 'M', 'insK_nc', 'First', 'KS198'), 'NoRead_KMissing_EqPart_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insL', 'Get', 'KS199'), 'TestGet_KMissing_EqPart_insL_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insL', 'First', 'KS200'), 'TestGet_KMissing_EqPart_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insL_insK', 'Get', 'KS201'), 'TestGet_KMissing_EqPart_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insL_insK', 'First', 'KS202'), 'TestGet_KMissing_EqPart_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insK_nc', 'Get', 'KS203'), 'TestGet_KMissing_EqPart_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_EqPart_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TG', 'M', 'insK_nc', 'First', 'KS204'), 'TestGet_KMissing_EqPart_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insL', 'Get', 'KS205'), 'TestFindFirst_KMissing_EqPart_insL_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insL', 'First', 'KS206'), 'TestFindFirst_KMissing_EqPart_insL_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insL_insK', 'Get', 'KS207'), 'TestFindFirst_KMissing_EqPart_insL_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insL_insK', 'First', 'KS208'), 'TestFindFirst_KMissing_EqPart_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insK_nc', 'Get', 'KS209'), 'TestFindFirst_KMissing_EqPart_insK_nc_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_EqPart_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'TF', 'M', 'insK_nc', 'First', 'KS210'), 'TestFindFirst_KMissing_EqPart_insK_nc_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insL_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insL', 'Get', 'KS211'), 'WorkerRead_KMissing_EqPart_insL_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insL_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insL', 'First', 'KS212'), 'WorkerRead_KMissing_EqPart_insL_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insL_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insL_insK', 'Get', 'KS213'), 'WorkerRead_KMissing_EqPart_insL_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insL_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insL_insK', 'First', 'KS214'), 'WorkerRead_KMissing_EqPart_insL_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insK_nc_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insK_nc', 'Get', 'KS215'), 'WorkerRead_KMissing_EqPart_insK_nc_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_EqPart_insK_nc_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('EqPart', 'W', 'M', 'insK_nc', 'First', 'KS216'), 'WorkerRead_KMissing_EqPart_insK_nc_WorkerFindFirst');
    end;
}

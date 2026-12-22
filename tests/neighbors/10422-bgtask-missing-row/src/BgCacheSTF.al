// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): steps between the first read of a missing row and the worker read (HIGH 1, HIGH 2)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: Card (TestPage.RunPageBackgroundTask).

codeunit 50247 "BgCache S TF"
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
    procedure TestFindFirst_KMissing_modAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'modAll_insK', 'Get', 'KS049'), 'TestFindFirst_KMissing_modAll_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_modAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'modAll_insK', 'First', 'KS050'), 'TestFindFirst_KMissing_modAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'delAll_insK', 'Get', 'KS051'), 'TestFindFirst_KMissing_delAll_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'delAll_insK', 'First', 'KS052'), 'TestFindFirst_KMissing_delAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'delM', 'Get', 'KS053'), 'TestFindFirst_KMissing_delM_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'delM', 'First', 'KS054'), 'TestFindFirst_KMissing_delM_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'delM_insK', 'Get', 'KS055'), 'TestFindFirst_KMissing_delM_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_delM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'delM_insK', 'First', 'KS056'), 'TestFindFirst_KMissing_delM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renM', 'Get', 'KS057'), 'TestFindFirst_KMissing_renM_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renM', 'First', 'KS058'), 'TestFindFirst_KMissing_renM_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renM_insK', 'Get', 'KS059'), 'TestFindFirst_KMissing_renM_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renM_insK', 'First', 'KS060'), 'TestFindFirst_KMissing_renM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_modM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'modM_insK', 'Get', 'KS061'), 'TestFindFirst_KMissing_modM_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_modM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'modM_insK', 'First', 'KS062'), 'TestFindFirst_KMissing_modM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_WorkerGet()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'TF', 'M', 'renLtoK', 'Get', 'KS063'), 'TestFindFirst_KMissing_renLtoK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'TF', 'M', 'renLtoK', 'First', 'KS064'), 'TestFindFirst_KMissing_renLtoK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_renKtoL2_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_renKtoL2', 'Get', 'KS065'), 'TestFindFirst_KMissing_renLtoK_renKtoL2_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_renKtoL2_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_renKtoL2', 'First', 'KS066'), 'TestFindFirst_KMissing_renLtoK_renKtoL2_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_renKtoL2_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_renKtoL2_insK', 'Get', 'KS067'), 'TestFindFirst_KMissing_renLtoK_renKtoL2_insK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_renKtoL2_insK', 'First', 'KS068'), 'TestFindFirst_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_delK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_delK', 'Get', 'KS069'), 'TestFindFirst_KMissing_renLtoK_delK_WorkerGet');
    end;

    [Test]
    procedure TestFindFirst_KMissing_renLtoK_delK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TF', 'M', 'renLtoK_delK', 'First', 'KS070'), 'TestFindFirst_KMissing_renLtoK_delK_WorkerFindFirst');
    end;

}

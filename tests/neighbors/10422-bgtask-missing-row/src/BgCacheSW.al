// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): steps between the first read of a missing row and the worker read (HIGH 1, HIGH 2)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: Card (TestPage.RunPageBackgroundTask).

codeunit 50248 "BgCache S W"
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
    procedure WorkerRead_KMissing_modAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'modAll_insK', 'Get', 'KS073'), 'WorkerRead_KMissing_modAll_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_modAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'modAll_insK', 'First', 'KS074'), 'WorkerRead_KMissing_modAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_delAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'delAll_insK', 'Get', 'KS075'), 'WorkerRead_KMissing_delAll_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_delAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'delAll_insK', 'First', 'KS076'), 'WorkerRead_KMissing_delAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_delM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'delM', 'Get', 'KS077'), 'WorkerRead_KMissing_delM_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_delM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'delM', 'First', 'KS078'), 'WorkerRead_KMissing_delM_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_delM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'delM_insK', 'Get', 'KS079'), 'WorkerRead_KMissing_delM_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_delM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'delM_insK', 'First', 'KS080'), 'WorkerRead_KMissing_delM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renM', 'Get', 'KS081'), 'WorkerRead_KMissing_renM_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renM', 'First', 'KS082'), 'WorkerRead_KMissing_renM_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renM_insK', 'Get', 'KS083'), 'WorkerRead_KMissing_renM_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renM_insK', 'First', 'KS084'), 'WorkerRead_KMissing_renM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_modM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'modM_insK', 'Get', 'KS085'), 'WorkerRead_KMissing_modM_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_modM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'modM_insK', 'First', 'KS086'), 'WorkerRead_KMissing_modM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_WorkerGet()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'W', 'M', 'renLtoK', 'Get', 'KS087'), 'WorkerRead_KMissing_renLtoK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'W', 'M', 'renLtoK', 'First', 'KS088'), 'WorkerRead_KMissing_renLtoK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_renKtoL2_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renLtoK_renKtoL2', 'Get', 'KS089'), 'WorkerRead_KMissing_renLtoK_renKtoL2_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_renKtoL2_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renLtoK_renKtoL2', 'First', 'KS090'), 'WorkerRead_KMissing_renLtoK_renKtoL2_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_renKtoL2_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'renLtoK_renKtoL2_insK', 'Get', 'KS091'), 'WorkerRead_KMissing_renLtoK_renKtoL2_insK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'W', 'M', 'renLtoK_renKtoL2_insK', 'First', 'KS092'), 'WorkerRead_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_delK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renLtoK_delK', 'Get', 'KS093'), 'WorkerRead_KMissing_renLtoK_delK_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KMissing_renLtoK_delK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'W', 'M', 'renLtoK_delK', 'First', 'KS094'), 'WorkerRead_KMissing_renLtoK_delK_WorkerFindFirst');
    end;

}

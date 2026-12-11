// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): steps between the first read of a missing row and the worker read (HIGH 1, HIGH 2)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: Card (TestPage.RunPageBackgroundTask).

codeunit 50246 "BgCache S TG"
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
    procedure TestGet_KMissing_modAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'modAll_insK', 'Get', 'KS025'), 'TestGet_KMissing_modAll_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_modAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'modAll_insK', 'First', 'KS026'), 'TestGet_KMissing_modAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_delAll_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'delAll_insK', 'Get', 'KS027'), 'TestGet_KMissing_delAll_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_delAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'delAll_insK', 'First', 'KS028'), 'TestGet_KMissing_delAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_delM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'delM', 'Get', 'KS029'), 'TestGet_KMissing_delM_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_delM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'delM', 'First', 'KS030'), 'TestGet_KMissing_delM_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_delM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'delM_insK', 'Get', 'KS031'), 'TestGet_KMissing_delM_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_delM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'delM_insK', 'First', 'KS032'), 'TestGet_KMissing_delM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renM_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renM', 'Get', 'KS033'), 'TestGet_KMissing_renM_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renM_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renM', 'First', 'KS034'), 'TestGet_KMissing_renM_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renM_insK', 'Get', 'KS035'), 'TestGet_KMissing_renM_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renM_insK', 'First', 'KS036'), 'TestGet_KMissing_renM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_modM_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'modM_insK', 'Get', 'KS037'), 'TestGet_KMissing_modM_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_modM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'modM_insK', 'First', 'KS038'), 'TestGet_KMissing_modM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_WorkerGet()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'TG', 'M', 'renLtoK', 'Get', 'KS039'), 'TestGet_KMissing_renLtoK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|5', Cell.RunOn('Card', 'TG', 'M', 'renLtoK', 'First', 'KS040'), 'TestGet_KMissing_renLtoK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_renKtoL2_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_renKtoL2', 'Get', 'KS041'), 'TestGet_KMissing_renLtoK_renKtoL2_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_renKtoL2_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_renKtoL2', 'First', 'KS042'), 'TestGet_KMissing_renLtoK_renKtoL2_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_renKtoL2_insK_WorkerGet()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_renKtoL2_insK', 'Get', 'KS043'), 'TestGet_KMissing_renLtoK_renKtoL2_insK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|2', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_renKtoL2_insK', 'First', 'KS044'), 'TestGet_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_delK_WorkerGet()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_delK', 'Get', 'KS045'), 'TestGet_KMissing_renLtoK_delK_WorkerGet');
    end;

    [Test]
    procedure TestGet_KMissing_renLtoK_delK_WorkerFindFirst()
    begin
        Assert.AreEqual('missing|missing', Cell.RunOn('Card', 'TG', 'M', 'renLtoK_delK', 'First', 'KS046'), 'TestGet_KMissing_renLtoK_delK_WorkerFindFirst');
    end;

}

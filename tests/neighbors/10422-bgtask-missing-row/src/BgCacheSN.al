// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), BgCache Params (50259), Assert (130000)
//
// Probe, round 2 of corpus PR 2017 (reviewer's cells for runner PR 10427): steps between the first read of a missing row and the worker read (HIGH 1, HIGH 2)
// The value of each cell is "<first read>|<worker read after the step>" ('-' = no first read); the N cells (NoRead) are the controls.
// Names: <first read>_KMissing_<step>_<worker read>. Page kind of the worker: Card (TestPage.RunPageBackgroundTask).

codeunit 50245 "BgCache S N"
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
    procedure NoRead_KMissing_modAll_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'modAll_insK', 'Get', 'KS001'), 'NoRead_KMissing_modAll_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_modAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'modAll_insK', 'First', 'KS002'), 'NoRead_KMissing_modAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_delAll_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'delAll_insK', 'Get', 'KS003'), 'NoRead_KMissing_delAll_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_delAll_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'delAll_insK', 'First', 'KS004'), 'NoRead_KMissing_delAll_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_delM_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'delM', 'Get', 'KS005'), 'NoRead_KMissing_delM_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_delM_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'delM', 'First', 'KS006'), 'NoRead_KMissing_delM_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_delM_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'delM_insK', 'Get', 'KS007'), 'NoRead_KMissing_delM_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_delM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'delM_insK', 'First', 'KS008'), 'NoRead_KMissing_delM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renM_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renM', 'Get', 'KS009'), 'NoRead_KMissing_renM_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renM_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renM', 'First', 'KS010'), 'NoRead_KMissing_renM_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renM_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'renM_insK', 'Get', 'KS011'), 'NoRead_KMissing_renM_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'renM_insK', 'First', 'KS012'), 'NoRead_KMissing_renM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_modM_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'modM_insK', 'Get', 'KS013'), 'NoRead_KMissing_modM_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_modM_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'modM_insK', 'First', 'KS014'), 'NoRead_KMissing_modM_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_WorkerGet()
    begin
        Assert.AreEqual('-|5', Cell.RunOn('Card', 'N', 'M', 'renLtoK', 'Get', 'KS015'), 'NoRead_KMissing_renLtoK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|5', Cell.RunOn('Card', 'N', 'M', 'renLtoK', 'First', 'KS016'), 'NoRead_KMissing_renLtoK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_renKtoL2_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renLtoK_renKtoL2', 'Get', 'KS017'), 'NoRead_KMissing_renLtoK_renKtoL2_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_renKtoL2_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renLtoK_renKtoL2', 'First', 'KS018'), 'NoRead_KMissing_renLtoK_renKtoL2_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_renKtoL2_insK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'renLtoK_renKtoL2_insK', 'Get', 'KS019'), 'NoRead_KMissing_renLtoK_renKtoL2_insK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.RunOn('Card', 'N', 'M', 'renLtoK_renKtoL2_insK', 'First', 'KS020'), 'NoRead_KMissing_renLtoK_renKtoL2_insK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_delK_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renLtoK_delK', 'Get', 'KS021'), 'NoRead_KMissing_renLtoK_delK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_renLtoK_delK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.RunOn('Card', 'N', 'M', 'renLtoK_delK', 'First', 'KS022'), 'NoRead_KMissing_renLtoK_delK_WorkerFindFirst');
    end;

}

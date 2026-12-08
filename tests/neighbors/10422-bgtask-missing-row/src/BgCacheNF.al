// BC Documentation:
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpagetestpage-runpagebackgroundtask-method
// Scope: in-scope
// Fixtures used: BgCache Row (50215), BgCache Card (50216), BgCache Worker (50217), BgCache Cell (50218), Assert (130000)
//
// Probe: written against BC 27.5, 28.5 and 29.0 (same result on all three); reported in BusinessCentral.AL.Runner#10422.
// A page background task worker reads row K of a table by Get or FindFirst. Before it, the test session (or the worker itself)
// may have read K (found or missing), and a transaction step may have written the table. Each test has its own key, so no read is
// answered from an earlier test's read; the value is "<first read>|<worker read after the step>" ('-' = no first read).
// Facts in plain words:
//   - After a first read of a MISSING K (test Get, test FindFirst or an earlier worker read) the worker's next read still sees
//     every COMMITTED change: a commit of an insert of K, of another row, of a modify of another row, ModifyAll or DeleteAll.
//     A commit of an insert of another row does not hide anything (the reported shape: 'missing').
//   - After a first read of a missing K, an UNCOMMITTED insert of K stays invisible to the worker ('missing'); with no first
//     read the worker sees it (control tests NoRead_*).
//   - Every other cell gives the same value as its NoRead control: uncommitted modify and delete of a committed K are not seen;
//     committed modify, delete, ModifyAll and DeleteAll of K are seen.
//   - KUncommitted: the worker sees the caller's own uncommitted insert of K before and after the commit.
// Get and FindFirst give the same value in every cell. Names: <first read>_<state of K>_<step>_<worker read>.

codeunit 50226 "BgCache N F"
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
    procedure NoRead_KCommitted_CommitOnly_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'commit', 'Get', 'K147'), 'NoRead_KCommitted_CommitOnly_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_CommitOnly_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'commit', 'First', 'K148'), 'NoRead_KCommitted_CommitOnly_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_NoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'nothing', 'Get', 'K149'), 'NoRead_KCommitted_NoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_NoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'nothing', 'First', 'K150'), 'NoRead_KCommitted_NoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_InsertOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'insL', 'Get', 'K151'), 'NoRead_KCommitted_InsertOtherCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_InsertOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'insL', 'First', 'K152'), 'NoRead_KCommitted_InsertOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_InsertOtherNoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'insL_nc', 'Get', 'K153'), 'NoRead_KCommitted_InsertOtherNoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_InsertOtherNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'insL_nc', 'First', 'K154'), 'NoRead_KCommitted_InsertOtherNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'modM', 'Get', 'K155'), 'NoRead_KCommitted_ModifyOtherCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'modM', 'First', 'K156'), 'NoRead_KCommitted_ModifyOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyKCommit_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'F', 'modK', 'Get', 'K157'), 'NoRead_KCommitted_ModifyKCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'F', 'modK', 'First', 'K158'), 'NoRead_KCommitted_ModifyKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyKNoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'modK_nc', 'Get', 'K159'), 'NoRead_KCommitted_ModifyKNoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyKNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'modK_nc', 'First', 'K160'), 'NoRead_KCommitted_ModifyKNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteKCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'F', 'delK', 'Get', 'K161'), 'NoRead_KCommitted_DeleteKCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'F', 'delK', 'First', 'K162'), 'NoRead_KCommitted_DeleteKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteKNoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'delK_nc', 'Get', 'K163'), 'NoRead_KCommitted_DeleteKNoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteKNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|1', Cell.Run('N', 'F', 'delK_nc', 'First', 'K164'), 'NoRead_KCommitted_DeleteKNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyAllCommit_WorkerGet()
    begin
        Assert.AreEqual('-|99', Cell.Run('N', 'F', 'modAll', 'Get', 'K165'), 'NoRead_KCommitted_ModifyAllCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_ModifyAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|99', Cell.Run('N', 'F', 'modAll', 'First', 'K166'), 'NoRead_KCommitted_ModifyAllCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteAllCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'F', 'delAll', 'Get', 'K167'), 'NoRead_KCommitted_DeleteAllCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KCommitted_DeleteAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'F', 'delAll', 'First', 'K168'), 'NoRead_KCommitted_DeleteAllCommit_WorkerFindFirst');
    end;
}

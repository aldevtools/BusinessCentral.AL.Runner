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

codeunit 50222 "BgCache N M"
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
    procedure NoRead_KMissing_CommitOnly_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'commit', 'Get', 'K061'), 'NoRead_KMissing_CommitOnly_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_CommitOnly_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'commit', 'First', 'K062'), 'NoRead_KMissing_CommitOnly_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_NoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'nothing', 'Get', 'K063'), 'NoRead_KMissing_NoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_NoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'nothing', 'First', 'K064'), 'NoRead_KMissing_NoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'insL', 'Get', 'K065'), 'NoRead_KMissing_InsertOtherCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'insL', 'First', 'K066'), 'NoRead_KMissing_InsertOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherNoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'insL_nc', 'Get', 'K067'), 'NoRead_KMissing_InsertOtherNoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'insL_nc', 'First', 'K068'), 'NoRead_KMissing_InsertOtherNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_ModifyOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'modM', 'Get', 'K069'), 'NoRead_KMissing_ModifyOtherCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_ModifyOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'modM', 'First', 'K070'), 'NoRead_KMissing_ModifyOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_InsertKCommit_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insK', 'Get', 'K071'), 'NoRead_KMissing_InsertKCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_InsertKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insK', 'First', 'K072'), 'NoRead_KMissing_InsertKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_InsertKNoCommit_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insK_nc', 'Get', 'K073'), 'NoRead_KMissing_InsertKNoCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_InsertKNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insK_nc', 'First', 'K074'), 'NoRead_KMissing_InsertKNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherCommitThenInsertK_WorkerGet()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insL_insK', 'Get', 'K075'), 'NoRead_KMissing_InsertOtherCommitThenInsertK_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_InsertOtherCommitThenInsertK_WorkerFindFirst()
    begin
        Assert.AreEqual('-|2', Cell.Run('N', 'M', 'insL_insK', 'First', 'K076'), 'NoRead_KMissing_InsertOtherCommitThenInsertK_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_ModifyAllCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'modAll', 'Get', 'K077'), 'NoRead_KMissing_ModifyAllCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_ModifyAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'modAll', 'First', 'K078'), 'NoRead_KMissing_ModifyAllCommit_WorkerFindFirst');
    end;

    [Test]
    procedure NoRead_KMissing_DeleteAllCommit_WorkerGet()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'delAll', 'Get', 'K079'), 'NoRead_KMissing_DeleteAllCommit_WorkerGet');
    end;

    [Test]
    procedure NoRead_KMissing_DeleteAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('-|missing', Cell.Run('N', 'M', 'delAll', 'First', 'K080'), 'NoRead_KMissing_DeleteAllCommit_WorkerFindFirst');
    end;
}

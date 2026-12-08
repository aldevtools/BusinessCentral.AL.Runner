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

codeunit 50228 "BgCache W U"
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
    procedure Reporter51414_WorkerRead_KUncommitted_CommitOnly_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'commit', 'Get', 'K183'), 'Reporter51414_WorkerRead_KUncommitted_CommitOnly_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_CommitOnly_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'commit', 'First', 'K184'), 'WorkerRead_KUncommitted_CommitOnly_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_NoCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'nothing', 'Get', 'K185'), 'WorkerRead_KUncommitted_NoCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_NoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'nothing', 'First', 'K186'), 'WorkerRead_KUncommitted_NoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_InsertOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'insL', 'Get', 'K187'), 'WorkerRead_KUncommitted_InsertOtherCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_InsertOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'U', 'insL', 'First', 'K188'), 'WorkerRead_KUncommitted_InsertOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_ModifyKCommit_WorkerGet()
    begin
        Assert.AreEqual('1|2', Cell.Run('W', 'U', 'modK', 'Get', 'K189'), 'WorkerRead_KUncommitted_ModifyKCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_ModifyKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|2', Cell.Run('W', 'U', 'modK', 'First', 'K190'), 'WorkerRead_KUncommitted_ModifyKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_DeleteKCommit_WorkerGet()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'U', 'delK', 'Get', 'K191'), 'WorkerRead_KUncommitted_DeleteKCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_DeleteKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'U', 'delK', 'First', 'K192'), 'WorkerRead_KUncommitted_DeleteKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_ModifyAllCommit_WorkerGet()
    begin
        Assert.AreEqual('1|99', Cell.Run('W', 'U', 'modAll', 'Get', 'K193'), 'WorkerRead_KUncommitted_ModifyAllCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_ModifyAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|99', Cell.Run('W', 'U', 'modAll', 'First', 'K194'), 'WorkerRead_KUncommitted_ModifyAllCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_DeleteAllCommit_WorkerGet()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'U', 'delAll', 'Get', 'K195'), 'WorkerRead_KUncommitted_DeleteAllCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KUncommitted_DeleteAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'U', 'delAll', 'First', 'K196'), 'WorkerRead_KUncommitted_DeleteAllCommit_WorkerFindFirst');
    end;
}

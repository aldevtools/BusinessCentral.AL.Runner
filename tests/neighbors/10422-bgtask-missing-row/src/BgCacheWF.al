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

codeunit 50225 "BgCache W F"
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
    procedure WorkerRead_KCommitted_CommitOnly_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'commit', 'Get', 'K125'), 'WorkerRead_KCommitted_CommitOnly_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_CommitOnly_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'commit', 'First', 'K126'), 'WorkerRead_KCommitted_CommitOnly_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_NoCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'nothing', 'Get', 'K127'), 'WorkerRead_KCommitted_NoCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_NoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'nothing', 'First', 'K128'), 'WorkerRead_KCommitted_NoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_InsertOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'insL', 'Get', 'K129'), 'WorkerRead_KCommitted_InsertOtherCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_InsertOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'insL', 'First', 'K130'), 'WorkerRead_KCommitted_InsertOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_InsertOtherNoCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'insL_nc', 'Get', 'K131'), 'WorkerRead_KCommitted_InsertOtherNoCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_InsertOtherNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'insL_nc', 'First', 'K132'), 'WorkerRead_KCommitted_InsertOtherNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyOtherCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'modM', 'Get', 'K133'), 'WorkerRead_KCommitted_ModifyOtherCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyOtherCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'modM', 'First', 'K134'), 'WorkerRead_KCommitted_ModifyOtherCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyKCommit_WorkerGet()
    begin
        Assert.AreEqual('1|2', Cell.Run('W', 'F', 'modK', 'Get', 'K135'), 'WorkerRead_KCommitted_ModifyKCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|2', Cell.Run('W', 'F', 'modK', 'First', 'K136'), 'WorkerRead_KCommitted_ModifyKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyKNoCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'modK_nc', 'Get', 'K137'), 'WorkerRead_KCommitted_ModifyKNoCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyKNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'modK_nc', 'First', 'K138'), 'WorkerRead_KCommitted_ModifyKNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteKCommit_WorkerGet()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'F', 'delK', 'Get', 'K139'), 'WorkerRead_KCommitted_DeleteKCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteKCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'F', 'delK', 'First', 'K140'), 'WorkerRead_KCommitted_DeleteKCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteKNoCommit_WorkerGet()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'delK_nc', 'Get', 'K141'), 'WorkerRead_KCommitted_DeleteKNoCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteKNoCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|1', Cell.Run('W', 'F', 'delK_nc', 'First', 'K142'), 'WorkerRead_KCommitted_DeleteKNoCommit_WorkerFindFirst');
    end;

    [Test]
    procedure Reporter51415_WorkerRead_KCommitted_ModifyAllCommit_WorkerGet()
    begin
        Assert.AreEqual('1|99', Cell.Run('W', 'F', 'modAll', 'Get', 'K143'), 'Reporter51415_WorkerRead_KCommitted_ModifyAllCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_ModifyAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|99', Cell.Run('W', 'F', 'modAll', 'First', 'K144'), 'WorkerRead_KCommitted_ModifyAllCommit_WorkerFindFirst');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteAllCommit_WorkerGet()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'F', 'delAll', 'Get', 'K145'), 'WorkerRead_KCommitted_DeleteAllCommit_WorkerGet');
    end;

    [Test]
    procedure WorkerRead_KCommitted_DeleteAllCommit_WorkerFindFirst()
    begin
        Assert.AreEqual('1|missing', Cell.Run('W', 'F', 'delAll', 'First', 'K146'), 'WorkerRead_KCommitted_DeleteAllCommit_WorkerFindFirst');
    end;
}

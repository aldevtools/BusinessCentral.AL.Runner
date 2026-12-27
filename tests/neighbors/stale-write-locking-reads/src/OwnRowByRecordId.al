// An UpdLock Get of the buffer's own row by RecordId: a measured read of the own table, no pinned cell for a Modify()
// two Commits after the buffer's write, so the same answer is flagged.
codeunit 60208 "NB UpdLock RecordId"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UpdLockGetOwnRowByRecordId()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.Get(Row.RecordId);
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

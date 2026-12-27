// An UpdLock Get of the buffer's own row by RecordId answers clean, as on main; BC shows the same error (corpus PR 2938).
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

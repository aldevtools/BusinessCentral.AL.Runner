// Issue 7854: a read that matches no row, in a session without Read on the table, under ReadUncommitted, and the reads next to it.
// Order: first the tests that answer the same on main, then the ones this change serves, last the ones that stay refused.
codeunit 54520 "NB78 Tests"
{
    Subtype = Test;

    var
        Update: Codeunit "NB78 Update";
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure IsEmpty_Default()
    begin
        Lower('NB78 None', 2);
        if not Update.IsEmptyAt(true, IsolationLevel::Default) then
            Error('a row matched');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_Match()
    begin
        Lower('NB78 None', 2);
        asserterror Update.IsEmptyAt(false, IsolationLevel::ReadUncommitted);
        Denied('IndirectRead');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_NoRows()
    begin
        Lower('NB78 None', 0);
        if not Update.IsEmptyAt(true, IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_WithRead()
    begin
        Lower('NB78 Read', 2);
        if not Update.IsEmptyAt(true, IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_Temporary()
    begin
        Lower('NB78 None', 2);
        if not Update.IsEmptyTemporary(IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted()
    begin
        Lower('NB78 None', 2);
        if not Update.IsEmptyAt(true, IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_ThreeRows()
    begin
        Lower('NB78 None', 3);
        if not Update.IsEmptyAt(true, IsolationLevel::ReadUncommitted) then
            Error('a row matched');
    end;

    // The test codeunit reads the table itself, without a grant.
    [Test]
    procedure IsEmpty_ReadUncommitted_TestCodeReads()
    var
        View: Record "NB78 View";
    begin
        Lower('NB78 None', 2);
        View.ReadIsolation := IsolationLevel::ReadUncommitted;
        View.SetRange("On Posting", true);
        if not View.IsEmpty() then
            Error('a row matched');
    end;

    [Test]
    procedure FindSet_ReadUncommitted()
    begin
        Lower('NB78 None', 2);
        asserterror Update.FindSetAt(IsolationLevel::ReadUncommitted);
        Denied('IndirectRead');
    end;

    [Test]
    procedure FindLast_ReadUncommitted()
    begin
        Lower('NB78 None', 2);
        asserterror Update.FindLastAt(IsolationLevel::ReadUncommitted);
        Denied('IndirectRead');
    end;

    [Test]
    procedure Count_ReadUncommitted()
    begin
        Lower('NB78 None', 2);
        asserterror Update.CountAt(IsolationLevel::ReadUncommitted);
        Denied('IndirectRead');
    end;

    [Test]
    procedure FindSet_ReadUncommitted_TestCodeReads()
    var
        View: Record "NB78 View";
    begin
        Lower('NB78 None', 2);
        View.ReadIsolation := IsolationLevel::ReadUncommitted;
        View.SetRange("On Posting", true);
        asserterror View.FindSet();
        Denied('Read');
    end;

    [Test]
    procedure IsEmpty_ReadCommitted()
    begin
        Lower('NB78 None', 2);
        if Update.IsEmptyAt(true, IsolationLevel::ReadCommitted) then;
    end;

    [Test]
    procedure IsEmpty_UpdLock()
    begin
        Lower('NB78 None', 2);
        if Update.IsEmptyAt(true, IsolationLevel::UpdLock) then;
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_Descending()
    begin
        Lower('NB78 None', 2);
        if Update.IsEmptyDescending(IsolationLevel::ReadUncommitted) then;
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_OtherKey()
    begin
        Lower('NB78 None', 2);
        if Update.IsEmptyOtherKey(IsolationLevel::ReadUncommitted) then;
    end;

    [Test]
    procedure IsEmpty_ReadUncommitted_RecordRef()
    begin
        Lower('NB78 None', 2);
        if Update.IsEmptyRecordRef(IsolationLevel::ReadUncommitted) then;
    end;

    [Test]
    procedure Next_ReadUncommitted()
    begin
        Lower('NB78 None', 2);
        if Update.NextAt(IsolationLevel::ReadUncommitted) = 0 then;
    end;

    local procedure Lower(Role: Code[20]; Rows: Integer)
    var
        View: Record "NB78 View";
        i: Integer;
    begin
        View.DeleteAll();
        Mock.Start();
        for i := 1 to Rows do begin
            View.Id := i;
            View.Insert();
        end;
        Mock.Set(Role);
    end;

    local procedure Denied(Right: Text)
    begin
        Mock.Stop();
        if GetLastErrorCode() <> 'DB:ClientReadDenied' then
            Error('code %1, text %2', GetLastErrorCode(), GetLastErrorText());
        if StrPos(GetLastErrorText(), '(TableData 54510 NB78 View ' + Right + ': ') = 0 then
            Error('text %1', GetLastErrorText());
    end;
}

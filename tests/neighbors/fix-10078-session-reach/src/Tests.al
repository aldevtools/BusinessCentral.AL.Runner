// Hub, Disabled: holds the run's one login. Every test of it stays flagged (the Disabled carry, run.rs `carried_company_open`).
codeunit 52710 "SR A Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Commits()
    var
        Other: Record "SR Other";
    begin
        Other.Code := 'A';
        Other.Insert();
        Commit();
    end;

    [Test]
    procedure A_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;
}

// Hub, Codeunit isolation (no property): takes the held login.
codeunit 52711 "SR H Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure H_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;

    // The row A committed: the Disabled carry, not the login.
    [Test]
    procedure H_ReadsOtherTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.OtherRows(), 'rows A left');
    end;

    // The session's id on the hub is the hub session's, as on main.
    [Test]
    procedure H_SessionId()
    begin
        if SessionId() = 0 then
            Error('no session id');
    end;

    [Test]
    procedure H_ReadsLoginTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.LoginRows(), 'login rows');
    end;

    [Test]
    procedure H_RecordRef()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.RefRows(Database::"SR Other"), 'rows by RecordRef');
    end;

    [Test]
    procedure H_RunByRuntimeId()
    var
        Id: Integer;
    begin
        Id := Codeunit::"SR Noop";
        Codeunit.Run(Id);
    end;

    [Test]
    procedure H_ReadsMemo()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.Memo(), 'logins');
    end;

    // Held only, as a new instance: no difference.
    [Test]
    procedure H_ReadsPlain()
    var
        Lib: Codeunit "SR Lib";
        Plain: Codeunit "SR Plain Memo";
    begin
        Lib.Equal(0, Plain.Value(), 'plain');
    end;

    // Held only, set by the held login: differs from a new instance.
    [Test]
    procedure H_ReadsKept()
    var
        Lib: Codeunit "SR Lib";
        Kept: Codeunit "SR Kept Memo";
    begin
        Lib.Equal(5, Kept.Value(), 'kept');
    end;

    [Test]
    procedure H_MemoNotRead()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(0, Lib.MemoIf(false), 'not read');
    end;

    // The setup ask of "SR Other" reads nothing of the login.
    [Test]
    procedure H_WritesOther()
    var
        Other: Record "SR Other";
    begin
        Other.Code := 'H';
        Other.Insert();
    end;

    // The setup ask of "SR Asked" reads the login's count; the second write takes the setup that ask gave.
    [Test]
    procedure H_WritesAsked()
    var
        Asked: Record "SR Asked";
    begin
        Asked.No := 1;
        Asked.Insert();
    end;

    [Test]
    procedure H_WritesAskedAgain()
    var
        Asked: Record "SR Asked";
    begin
        Asked.No := 2;
        Asked.Insert();
    end;

    [Test]
    procedure H_ReadsSeen()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Seen() = 0 then
            Error('no login rows seen');
    end;

    [Test]
    procedure H_AddsToList()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Note(9);
    end;

    [Test]
    procedure H_AddsThenCounts()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Note(9);
        if Listed.Count() = 0 then
            Error('no entries');
    end;

    [Test]
    procedure H_AddsKey()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Key(1000);
    end;

    [Test]
    procedure H_WritesListed()
    var
        Listed: Record "SR Listed";
    begin
        Listed.No := 1;
        Listed.Insert();
    end;

    // The held login set the list to the read-only list of Enum.Ordinals: List.Add reads which list it is.
    [Test]
    procedure H_AddsToReadOnlyList()
    var
        ReadOnly: Codeunit "SR Login Read Only";
    begin
        if ReadOnly.TryNote(9) then;
    end;

    // The setup ask of "SR Asked Rows" reads the held login's table; the second write takes the answer it gave.
    [Test]
    procedure H_SetupAskReadsLoginTable()
    var
        Asked: Record "SR Asked Rows";
    begin
        Asked.No := 1;
        Asked.Insert();
    end;

    [Test]
    procedure H_SetupAskReadsLoginTableAgain()
    var
        Asked: Record "SR Asked Rows";
    begin
        Asked.No := 2;
        Asked.Insert();
    end;
}

// Hub, Function isolation: takes the held login (`hub-login-later-runners`).
codeunit 52712 "SR F Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure F_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;

    [Test]
    procedure F_ReadsLoginTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.LoginRows(), 'login rows');
    end;
}

// Hub, Disabled after A: carries the held login (`carried_mark`); only a test that can see it keeps the mark.
codeunit 52713 "SR D Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure D_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;

    [Test]
    procedure D_ReadsLoginTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.LoginRows(), 'login rows');
    end;

    [Test]
    procedure D_ReadsMemo()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Memo() = 0 then
            Error('no login counted');
    end;

    [Test]
    procedure D_ReadsSeen()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Seen() = 0 then
            Error('no login rows seen');
    end;
}

// Runner 130450 (NonRestrictive): its own session after the hub codeunits.
codeunit 52720 "SR R Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;

    [Test]
    procedure R_ReadsOtherTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.OtherRows(), 'rows A left');
    end;

    [Test]
    procedure R_SessionId()
    begin
        if SessionId() = 0 then
            Error('no session id');
    end;

    [Test]
    procedure R_IsSessionActive()
    begin
        if not Session.IsSessionActive(SessionId()) then
            Error('own session not active');
    end;

    [Test]
    procedure R_ActiveSessionTable()
    var
        ActiveSession: Record "Active Session";
    begin
        ActiveSession.SetRange("Session ID", SessionId());
        if ActiveSession.IsEmpty() then
            Error('no Active Session row');
    end;

    [Test]
    procedure R_SessionTable()
    var
        Sessions: Record Session;
    begin
        if Sessions.IsEmpty() then
            Error('no Session row');
    end;

    [Test]
    procedure R_ReadsLoginTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.LoginRows() = 0 then
            Error('no login rows');
    end;

    [Test]
    procedure R_RecordRef()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(1, Lib.RefRows(Database::"SR Other"), 'rows by RecordRef');
    end;

    [Test]
    procedure R_SessionByRecordRef()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.RefRows(Database::"Active Session") = 0 then
            Error('no Active Session row by RecordRef');
    end;

    [Test]
    procedure R_StopOtherSession()
    begin
        if Session.StopSession(99999) then
            Error('stopped a session no one had');
    end;

    [Test]
    procedure R_RunByRuntimeId()
    var
        Id: Integer;
    begin
        Id := Codeunit::"SR Noop";
        Codeunit.Run(Id);
    end;

    [Test]
    procedure R_RunByRuntimeIdReadsSession()
    var
        Id: Integer;
    begin
        Id := Codeunit::"SR Session Reader";
        Codeunit.Run(Id);
    end;

    [Test]
    procedure R_ReadsMemo()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Memo() = 0 then
            Error('no login counted');
    end;

    [Test]
    procedure R_MemoNotRead()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(0, Lib.MemoIf(false), 'not read');
    end;

    [Test]
    procedure R_ReadsSeen()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Seen() = 0 then
            Error('no login rows seen');
    end;

    [Test]
    procedure R_AddsToList()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Note(9);
    end;

    [Test]
    procedure R_AddsThenCounts()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Note(9);
        if Listed.Count() = 0 then
            Error('no entries');
    end;

    [Test]
    procedure R_AddsKey()
    var
        Listed: Codeunit "SR Login List";
    begin
        Listed.Key(2000);
    end;

    [Test]
    procedure R_WritesListed()
    var
        Listed: Record "SR Listed";
    begin
        Listed.No := 1;
        Listed.Insert();
    end;

    [Test]
    procedure R_AddsToReadOnlyList()
    var
        ReadOnly: Codeunit "SR Login Read Only";
    begin
        if ReadOnly.TryNote(9) then;
    end;

    // The setup ask of "SR Asked Id" reads the session's id; the second write takes the answer it gave.
    [Test]
    procedure R_SetupAskReadsSessionId()
    var
        Asked: Record "SR Asked Id";
    begin
        Asked.No := 1;
        Asked.Insert();
    end;

    [Test]
    procedure R_SetupAskReadsSessionIdAgain()
    var
        Asked: Record "SR Asked Id";
    begin
        Asked.No := 2;
        Asked.Insert();
    end;
}

// Runner 130450, after "SR R Runner": takes that session's login from its image.
codeunit 52721 "SR R2 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R2_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;

    [Test]
    procedure R2_ReadsMemo()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Memo() = 0 then
            Error('no login counted');
    end;

    [Test]
    procedure R2_ReadsSeen()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.Seen() = 0 then
            Error('no login rows seen');
    end;

    [Test]
    procedure R2_ReadsLoginTable()
    var
        Lib: Codeunit "SR Lib";
    begin
        if Lib.LoginRows() = 0 then
            Error('no login rows');
    end;
}

// Runner 130450, after "SR R2 Runner": its OnRun reads the session's id, so every test of it does.
codeunit 52722 "SR R3 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    begin
        if SessionId() = 0 then
            Error('no session id');
    end;

    [Test]
    procedure R3_ReadsNothing()
    var
        Lib: Codeunit "SR Lib";
    begin
        Lib.Equal(3, Lib.Sum(1, 2), 'sum');
    end;
}

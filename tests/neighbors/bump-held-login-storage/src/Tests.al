// A runner 130450 codeunit after the held hub login whose OnRun only writes isolated storage: no row of a table changes.
// An app of its own, so that no earlier OnRun has left rows.

table 52800 "NB Login Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 52801 "NB Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "NB Login Row";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Insert();
    end;
}

// The hub runs the codeunits in id order in one session. The first one holds the login.
codeunit 52810 "NB A Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Holder_Runs()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Row.Count()), 'rows the login wrote');
    end;
}

// OnRun changes no table. Whether BC keeps the value of the discovery session or of this one is not measured (issue 11837):
// in the later codeunits every read of the session's id carries the assumption.
codeunit 52842 "NB ZD Storage Kept"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    begin
        IsolatedStorage.Set('NBKEPTID', Format(SessionId()), DataScope::Module);
    end;

    [Test]
    procedure Storage_Writer()
    begin
    end;
}

codeunit 52843 "NB ZE Storage After Kept"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure Storage_IdOfThisSession()
    var
        Assert: Codeunit "NB Assert";
        Kept: Text;
    begin
        IsolatedStorage.Get('NBKEPTID', DataScope::Module, Kept);
        Assert.Equal(Format(SessionId()), Kept, 'the id OnRun stored');
    end;
}

codeunit 52803 "NB Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

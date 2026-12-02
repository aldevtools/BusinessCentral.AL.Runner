// The login writes one row per OnAfterLogin into "SR Login Row", with the session's id, and reads table User Login,
// which the login code of System Application writes, so the runner raises the login through System Application's code.
// The hub Disabled codeunit A holds the run's one login (runner issue 10078). The later codeunits each have tests that
// can see nothing of that login (no flag on the head) and tests that can see it: a read of the login's table, a RecordRef,
// a run by an id known only at run time, and in the session runner 130450 runs its codeunits in the session's identity
// (SessionId, IsSessionActive, the Session and Active Session tables). The login also counts itself in the SingleInstance
// codeunit "SR Login Memo"; the Global Triggers setup of table "SR Asked" reads that count. Only a test that reads the
// login's table or that count while it runs carries the marks: one whose code could read it on a branch it does not
// take, or whose write asks the setup of a table whose ask reads nothing of it, does not.
table 52700 "SR Login Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Session Id"; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 52701 "SR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 52700 "SR Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "SR Login Row";
        UserLogin: Record "User Login";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        if UserLogin.IsEmpty() then;
        Row.Init();
        Row."Session Id" := SessionId();
        Row.Insert();
        Memo.Add();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"SR Asked" then
            if Memo.Logins() > 0 then;
    end;

    var
        Memo: Codeunit "SR Login Memo";
}

codeunit 52703 "SR Login Memo"
{
    SingleInstance = true;

    var
        Count: Integer;

    procedure Add()
    begin
        Count += 1;
    end;

    procedure Logins(): Integer
    begin
        exit(Count);
    end;
}

table 52702 "SR Asked"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; No; Integer) { }
    }

    keys
    {
        key(PK; No) { Clustered = true; }
    }
}

codeunit 52701 "SR Lib"
{
    procedure LoginRows(): Integer
    var
        Row: Record "SR Login Row";
    begin
        exit(Row.Count());
    end;

    procedure Sum(A: Integer; B: Integer): Integer
    begin
        exit(A + B);
    end;

    procedure OtherRows(): Integer
    var
        Other: Record "SR Other";
    begin
        exit(Other.Count());
    end;

    procedure RefRows(Id: Integer): Integer
    var
        Ref: RecordRef;
    begin
        Ref.Open(Id);
        exit(Ref.Count());
    end;

    procedure Memo(): Integer
    var
        LoginMemo: Codeunit "SR Login Memo";
    begin
        exit(LoginMemo.Logins());
    end;

    // Reads the login's count only when `Read`: a reach that can read it, a run that does not.
    procedure MemoIf(Read: Boolean): Integer
    var
        LoginMemo: Codeunit "SR Login Memo";
    begin
        if Read then
            exit(LoginMemo.Logins());
    end;

    procedure Equal(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

codeunit 52702 "SR Noop"
{
    trigger OnRun()
    begin
    end;
}

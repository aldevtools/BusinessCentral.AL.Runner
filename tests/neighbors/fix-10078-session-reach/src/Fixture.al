// The login writes one row per OnAfterLogin into "SR Login Row", with the session's id, and reads table User Login,
// which the login code of System Application writes, so the runner raises the login through System Application's code.
// The hub Disabled codeunit A holds the run's one login (runner issue 10078). The later codeunits each have tests that
// can see nothing of that login (no flag on the head) and tests that can see it: a read of the login's table, a RecordRef,
// a run by an id known only at run time, and in the session runner 130450 runs its codeunits in the session's identity
// (SessionId, IsSessionActive, the Session and Active Session tables, also by RecordRef,
// also in a codeunit run by an id known only at run time or in OnRun). There a RecordRef of another table, a run by an id
// known only at run time of code that reads no identity, and StopSession of an id no session has carry no mark. The login also counts itself in the SingleInstance
// codeunit "SR Login Memo"; the Global Triggers setup of table "SR Asked" reads that count. It notes the rows it saw in
// "SR Login Seen". Only a test that reads, while it runs, what the held login left where a login of the codeunit's own
// would leave something else carries the marks: the login's table, the rows seen. The count, which a login of its own
// sets to the same value, carries none; nor does code that could read it on a branch it does not take, or a write that
// asks the setup of a table whose ask reads nothing of it.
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
        Seen.Set(Row.Count());
        Listed.Note(Row.Count());
        Listed.Key(Row.Count());
        if Row.Count() = 1 then begin
            if Plain.Value() = 0 then;
            Kept.Set(5);
            ReadOnly.SetOrdinals();
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        LoginRow: Record "SR Login Row";
    begin
        if TableId = Database::"SR Asked" then
            if Memo.Logins() > 0 then;
        if TableId = Database::"SR Listed" then
            Listed.Note(TableId);
        if TableId = Database::"SR Asked Rows" then
            OnDatabaseInsert := not LoginRow.IsEmpty();
        if TableId = Database::"SR Asked Id" then
            OnDatabaseInsert := SessionId() <> 0;
    end;

    var
        Memo: Codeunit "SR Login Memo";
        Seen: Codeunit "SR Login Seen";
        Plain: Codeunit "SR Plain Memo";
        Kept: Codeunit "SR Kept Memo";
        Listed: Codeunit "SR Login List";
        ReadOnly: Codeunit "SR Login Read Only";
}

// The first login (no row of "SR Login Row" before it) sets the list to the read-only list of Enum.Ordinals; a fresh
// login on the rows the held login left keeps a list it may change. List.Add raises on the first and adds to the second,
// so it reads which list the global holds (review of runner PR 10105, round 1, H1).
codeunit 52709 "SR Login Read Only"
{
    SingleInstance = true;

    var
        Entries: List of [Integer];

    procedure SetOrdinals()
    begin
        Entries := Enum::"SR Shade".Ordinals();
    end;

    // Raises on the read-only list, adds to any other.
    [TryFunction]
    procedure TryNote(N: Integer)
    begin
        Entries.Add(N);
    end;
}

enum 52700 "SR Shade"
{
    value(0; Light) { }
    value(1; Dark) { }
}

// Tables whose Global Triggers setup ask reads the held login's table ("SR Asked Rows") or the session's id ("SR Asked
// Id"): a later write takes the answer that ask gave, made from what it read (review of runner PR 10105, round 1, M2).
table 52704 "SR Asked Rows"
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

table 52705 "SR Asked Id"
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

// What the login saw of "SR Login Row", as a List entry and a Dictionary key: they differ from a fresh login's as "SR
// Login Seen" does (runner issue 10078). List.Add writes the list and reads nothing it held; Dictionary.Add reads the
// keys (it raises on one the dictionary holds); Count reads the list.
codeunit 52708 "SR Login List"
{
    SingleInstance = true;

    var
        Entries: List of [Integer];
        Keys: Dictionary of [Integer, Integer];

    procedure Note(N: Integer)
    begin
        Entries.Add(N);
    end;

    procedure Key(N: Integer)
    begin
        Keys.Add(N, N);
    end;

    procedure Count(): Integer
    begin
        exit(Entries.Count());
    end;
}

// A table whose Global Triggers setup ask only adds to "SR Login List".
table 52703 "SR Listed"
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

// What the login saw of "SR Login Row": a login of its own on the rows the held login left would see one more row, so
// the value the session holds differs from a fresh login's, where "SR Login Memo" does not.
codeunit 52704 "SR Login Seen"
{
    SingleInstance = true;

    var
        Rows: Integer;

    procedure Set(N: Integer)
    begin
        Rows := N;
    end;

    procedure Rows(): Integer
    begin
        exit(Rows);
    end;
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

    procedure Seen(): Integer
    var
        LoginSeen: Codeunit "SR Login Seen";
    begin
        exit(LoginSeen.Rows());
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

codeunit 52707 "SR Session Reader"
{
    trigger OnRun()
    begin
        if SessionId() = 0 then
            Error('no session id');
    end;
}

// Two SingleInstance codeunits only the first login (no row of "SR Login Row" before it) makes an instance of: "SR Plain
// Memo" keeps its default, "SR Kept Memo" gets 5. A fresh login on the rows the held login left makes neither, so the held
// session holds instances the fresh one does not: only the one whose value differs from a new instance's is a
// difference (runner issue 10078).
codeunit 52705 "SR Plain Memo"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Value(): Integer
    begin
        exit(N);
    end;
}

codeunit 52706 "SR Kept Memo"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Set(V: Integer)
    begin
        N := V;
    end;

    procedure Value(): Integer
    begin
        exit(N);
    end;
}

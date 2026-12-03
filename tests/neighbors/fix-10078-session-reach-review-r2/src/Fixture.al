// Review of runner PR 10105, round 2. The login reads "SR2 Setup", which the hub Disabled codeunits fill after the held
// login ran (it ran on an empty "SR2 Setup"), and in the session runner 130450 runs its codeunits in, which the OnRun of
// the first runner codeunit fills after that session's login ran:
// - M1': with the 'AREA' row the login sets ApplicationArea('#Basic'). A later codeunit that takes the held login holds
//   the areas the held login set (none); a login of its own would set them. A test that reads ApplicationArea() sees
//   which login ran.
// - The login inserts into "SR2 Counted" and deletes the row: a test that inserts there takes another AutoIncrement value
//   than after a login of its own.
// - M2': the login writes table "SR2 Asked" (a row it deletes again, so its rows are the same after either login), and
//   the Global Triggers setup of that table answers OnDatabaseInsert from the 'TRIG' row. The login image carries the
//   setup the held login asked (no database trigger); a login of its own would ask it with the 'TRIG' row there. A test
//   that writes "SR2 Asked" takes that setup and sees which login ran.
table 52760 "SR2 Setup"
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

// The login writes one row, so the hub's Disabled codeunit holds it (runner issue 10078).
table 52761 "SR2 Login Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 52762 "SR2 Asked"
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

// The login inserts a row here and deletes it again: its rows are the same after either login, its AutoIncrement counter
// is not (a login of its own on the rows the held login left takes the next value).
table 52763 "SR2 Counted"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 52760 "SR2 Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Setup: Record "SR2 Setup";
        UserLogin: Record "User Login";
        Row: Record "SR2 Login Row";
        Asked: Record "SR2 Asked";
        Counted: Record "SR2 Counted";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        if UserLogin.IsEmpty() then;
        Row.Insert();
        Asked.Code := 'LOGIN';
        Asked.Insert();
        Asked.Delete();
        Counted.Insert();
        Counted.Delete();
        if Setup.Get('AREA') then
            ApplicationArea('#Basic');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure TriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "SR2 Setup";
    begin
        if TableId = Database::"SR2 Asked" then
            OnDatabaseInsert := Setup.Get('TRIG');
    end;

    // Raised only where the setup of "SR2 Asked" enables it: the login's own row passes, any other fails.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DatabaseInsert(RecRef: RecordRef)
    begin
        if RecRef.Number() <> Database::"SR2 Asked" then
            exit;
        if Format(RecRef.Field(1).Value()) <> 'LOGIN' then
            Error('database trigger of a later login');
    end;
}

// The setup rows a Disabled codeunit or a runner codeunit's OnRun leaves: only `Code`.
codeunit 52761 "SR2 Lib"
{
    procedure Leave(Code: Code[10])
    var
        Setup: Record "SR2 Setup";
    begin
        Setup.DeleteAll();
        Setup.Code := Code;
        Setup.Insert();
        Commit();
    end;

    procedure Left(Code: Code[10])
    var
        Setup: Record "SR2 Setup";
    begin
        if not Setup.Get(Code) then
            Error('setup row %1 missing', Code);
        if Setup.Count() <> 1 then
            Error('setup rows');
    end;

    procedure WriteAsked(Code: Code[10])
    var
        Asked: Record "SR2 Asked";
    begin
        Asked.Code := Code;
        Asked.Insert();
    end;
}

// Neighbors of the run's one login as a later TestRunnerHub codeunit meets it: one row per kind of state the login leaves.

// The login adds a row on every run: a second login would leave other rows.
table 52800 "NB Login Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Note"; Text[20]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

// The login adds its row only when it is missing: a second login would leave the rows as they are.
table 52801 "NB Once Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Note"; Text[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// The login adds two rows on every run: a codeunit deletes one of them.
table 52802 "NB Pair Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

// The login adds a row on every run: a codeunit inserts one more.
table 52803 "NB Added Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

// The setup subscriber answers from its rows.
table 52804 "NB Switch"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// No login writes it: only the codeunits ask for its setup.
table 52805 "NB Other Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// The login adds three rows of its session on every run: runner 130450 codeunits change them in OnRun.
table 52806 "NB Session Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Session Id"; Integer) { }
        field(3; "Kind"; Text[20]) { }
        field(4; "Note"; Text[20]) { }
    }
    keys { key(PK; "Entry No.", "Kind") { Clustered = true; } }
}

// No login writes it: a runner 130450 codeunit adds a row of its session in OnRun and changes nothing else.
table 52807 "NB Kept Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Session Id"; Integer) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 52803 "NB Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

// What the login sets in the session.
codeunit 52804 "NB Login Memo"
{
    SingleInstance = true;

    var
        Value: Integer;

    procedure Set(NewValue: Integer)
    begin
        Value := NewValue;
    end;

    procedure Get(): Integer
    begin
        exit(Value);
    end;
}

// A setup subscriber that counts its asks, as a setup subscriber of a suite does.
codeunit 52805 "NB Ask Counter"
{
    SingleInstance = true;

    var
        Asks: Dictionary of [Integer, Integer];

    procedure Count(TableId: Integer): Integer
    var
        Found: Integer;
    begin
        if Asks.Get(TableId, Found) then
            exit(Found);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        Asks.Set(TableId, Count(TableId) + 1);
    end;
}

// A setup subscriber whose answer depends on data, and the insert event it switches on.
codeunit 52809 "NB Switched Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Switch: Record "NB Switch";
    begin
        if TableId = Database::"NB Login Row" then
            if Switch.Get('ON') then
                OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    var
        Note: Record "NB Once Row";
    begin
        if RecRef.Number <> Database::"NB Login Row" then
            exit;
        Note."No." := 99;
        Note.Insert();
    end;
}

// What one test hands to the next one through the session.
codeunit 52802 "NB Handed On"
{
    SingleInstance = true;

    var
        Value: Integer;

    procedure Set(NewValue: Integer)
    begin
        Value := NewValue;
    end;

    procedure Get(): Integer
    begin
        exit(Value);
    end;
}

// What one test hands to the next one through a global of the test codeunit.
codeunit 52829 "NB Keeper"
{
    var
        Value: Integer;

    procedure Set(NewValue: Integer)
    begin
        Value := NewValue;
    end;

    procedure Get(): Integer
    begin
        exit(Value);
    end;
}

codeunit 52806 "NB Publisher"
{
    procedure Ask() Answer: Integer
    begin
        OnAsk(Answer);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk(var Answer: Integer)
    begin
    end;
}

// A manual subscriber the login binds: a SingleInstance instance keeps the binding for the session.
codeunit 52807 "NB Bound"
{
    SingleInstance = true;
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Publisher", 'OnAsk', '', false, false)]
    local procedure Answer(var Answer: Integer)
    begin
        Answer := 5;
    end;
}

codeunit 52808 "NB Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "NB Login Row";
        Once: Record "NB Once Row";
        Pair: Record "NB Pair Row";
        Added: Record "NB Added Row";
        Memo: Codeunit "NB Login Memo";
        Bound: Codeunit "NB Bound";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Init();
        Row."Entry No." := 0;
        Row.Insert();
        if not Once.Get(1) then begin
            Once."No." := 1;
            Once.Insert();
        end;
        Pair.Insert();
        Pair."Entry No." := 0;
        Pair.Insert();
        Added.Insert();
        AddSessionRow('DELETE');
        AddSessionRow('RENAME');
        AddSessionRow('MODIFY');
        Memo.Set(7);
        if BindSubscription(Bound) then;
    end;

    local procedure AddSessionRow(Kind: Text[20])
    var
        Row: Record "NB Session Row";
    begin
        Row."Session Id" := SessionId();
        Row.Kind := Kind;
        Row.Note := 'LOGIN';
        Row.Insert();
    end;
}

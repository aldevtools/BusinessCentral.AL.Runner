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
        Memo.Set(7);
        if BindSubscription(Bound) then;
    end;
}

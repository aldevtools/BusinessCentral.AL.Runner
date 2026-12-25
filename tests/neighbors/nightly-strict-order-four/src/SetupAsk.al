table 78760 "SA Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; K) { } }
    trigger OnInsert()
    begin
        Note := 'ran';
    end;
}

table 78767 "SA Idle Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; K) { } }
    trigger OnInsert()
    begin
        Note := 'ran';
    end;
}

table 78768 "SA Heard Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; K) { } }
    trigger OnInsert()
    begin
        Note := 'ran';
    end;
}

codeunit 78761 "SA Single"
{
    SingleInstance = true;
    var
        Seen: Boolean;

    procedure Touch()
    begin
        Seen := true;
    end;
}

codeunit 78762 "SA Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnNothing()
    begin
    end;
}

codeunit 78763 "SA Idle"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SA Pub", 'OnNothing', '', false, false)]
    local procedure Nothing()
    begin
    end;
}

codeunit 78764 "SA Heard"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer)
    begin
    end;
}

codeunit 78765 "SA A Earlier Single Tests"
{
    Subtype = Test;

    [Test]
    procedure LeavesASingleInstance()
    var
        Single: Codeunit "SA Single";
    begin
        Single.Touch();
    end;
}

codeunit 78766 "SA B Ask Tests"
{
    Subtype = Test;

    var
        Idle: Codeunit "SA Idle";
        Heard: Codeunit "SA Heard";

    [Test]
    procedure CarriedSingleNotUsedYet()
    var
        Row: Record "SA Row";
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'SA1', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'SA1');
        Row.K := CreateGuid();
        Row.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'SA1');
        if Row.Note <> 'ran' then
            Error('note %1', Row.Note);
    end;

    [Test]
    procedure BoundIdleInstance()
    var
        Row: Record "SA Idle Row";
    begin
        BindSubscription(Idle);
        RegisterTableConnection(TableConnectionType::CRM, 'SA2', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'SA2');
        Row.K := CreateGuid();
        Row.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'SA2');
        if Row.Note <> 'ran' then
            Error('note %1', Row.Note);
        UnbindSubscription(Idle);
    end;

    [Test]
    procedure Next_BoundSubscriberOfTheAsk()
    var
        Row: Record "SA Heard Row";
    begin
        BindSubscription(Heard);
        RegisterTableConnection(TableConnectionType::CRM, 'SA3', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'SA3');
        Row.K := CreateGuid();
        Row.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'SA3');
        if Row.Note <> 'ran' then
            Error('note %1', Row.Note);
        UnbindSubscription(Heard);
    end;
}

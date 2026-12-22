table 50950 "Probe Ref Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Category; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50953 T
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Seen: Text;

    [Test]
    procedure VarChainEventGetTableFilteredSeenByCaller()
    var
        Row: Record "Probe Ref Row";
        Ref: RecordRef;
        Handler: Codeunit T;
    begin
        Initialize();
        Row.SetFilter(Id, '1|2');
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        if Format(Ref.Field(1).Value) + '/' + Format(Ref.Field(2).Value) + '/' + Ref.GetFilters() + '/' + Format(Ref.Count()) <> '1/7/Id: 2/1' then
            Error('Caller read %1/%2/%3/%4.', Ref.Field(1).Value, Ref.Field(2).Value, Ref.GetFilters(), Ref.Count());
    end;

    [Test]
    procedure VarChainEventGetTableAssignedAliasOfCaller()
    var
        Row: Record "Probe Ref Row";
        Ref: RecordRef;
        Alias: RecordRef;
        Handler: Codeunit T;
    begin
        Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        Alias := Ref;
        BindSubscription(Handler);
        OuterVar(Ref);
        UnbindSubscription(Handler);
        if Format(Alias.Field(2).Value) <> '7' then
            Error('The alias read %1.', Alias.Field(2).Value);
    end;

    [Test]
    procedure ByValueEventArgumentVarHopGetTable()
    var
        Row: Record "Probe Ref Row";
        Ref: RecordRef;
        Handler: Codeunit T;
    begin
        Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnByValue(Ref);
        UnbindSubscription(Handler);
        if Format(Ref.Field(2).Value) <> '7' then
            Error('The caller read %1.', Ref.Field(2).Value);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValue(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::T, 'OnByValue', '', false, false)]
    local procedure HandleByValue(Ref: RecordRef)
    begin
        GetTableAfterInner(Ref);
    end;

    local procedure GetTableAfterInner(var Ref: RecordRef)
    var
        Input: Record "Probe Ref Row";
    begin
        Touch(Ref);
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;

    [Test]
    procedure ByValueSubscriberHopReturnsGetTable()
    var
        Row: Record "Probe Ref Row";
        Ref: RecordRef;
        Handler: Codeunit T;
    begin
        Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        OnByValueSelfHop(Ref);
        UnbindSubscription(Handler);
        if Handler.GetSeen() <> '7' then
            Error('The subscriber read %1.', Handler.GetSeen());
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValueSelfHop(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::T, 'OnByValueSelfHop', '', false, false)]
    local procedure HandleByValueSelfHop(Ref: RecordRef)
    var
        Input: Record "Probe Ref Row";
    begin
        Touch(Ref);
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
        Seen := Format(Ref.Field(2).Value);
    end;

    [Test]
    procedure VarHopThenReopenThenSubscriberGetTable()
    var
        Row: Record "Probe Ref Row";
        Ref: RecordRef;
        Handler: Codeunit T;
    begin
        Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        BindSubscription(Handler);
        HopReopenRaise(Ref);
        UnbindSubscription(Handler);
        if Format(Ref.Field(2).Value) <> '7' then
            Error('The caller read %1.', Ref.Field(2).Value);
    end;

    local procedure HopReopenRaise(var Ref: RecordRef)
    begin
        Touch(Ref);
        Ref.Close();
        Ref.Open(Database::"Probe Ref Row");
        OnByValueDirect(Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValueDirect(Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::T, 'OnByValueDirect', '', false, false)]
    local procedure HandleByValueDirect(Ref: RecordRef)
    var
        Input: Record "Probe Ref Row";
    begin
        Input.Id := 1;
        Input.Category := 7;
        Ref.GetTable(Input);
    end;

    local procedure OuterVar(var Ref: RecordRef)
    begin
        Touch(Ref);
        OnVarReplace(Ref);
    end;

    local procedure Touch(var Ref: RecordRef)
    begin
        if Ref.FindSet() then;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarReplace(var Ref: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::T, 'OnVarReplace', '', false, false)]
    local procedure ReplaceVar(var Ref: RecordRef)
    var
        Input: Record "Probe Ref Row";
    begin
        Ref.SetTable(Input);
        Input.Category := 7;
        Input.SetRange(Id, 2);
        Ref.GetTable(Input);
    end;

    local procedure Initialize()
    var
        Row: Record "Probe Ref Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Category := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Category := 2;
        Row.Insert();
    end;
}


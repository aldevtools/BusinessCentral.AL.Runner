namespace Neighbor.Alpha;

/// Table twins beyond the two of the pin: three twins ("Shared Wide" in Alpha, Beta and Gamma), a business event, the insert
/// event of the system, an event of a table extension and an Internal twin. A plain name binds to the twin of the file's namespace.
codeunit 50157 "Twin Table More Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure PingThreeTwins()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
        Other: Record Neighbor.Gamma."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.Ping();
        Other.Ping();
        UnbindSubscription(this);
        if Log <> 'ping;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure BusinessEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
        Other: Record Neighbor.Beta."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.Biz();
        Other.Biz();
        UnbindSubscription(this);
        if Log <> 'biz;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure InsertEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
        Other: Record Neighbor.Beta."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Other.K := 1;
        Other.Insert(true);
        Row.K := 1;
        Row.Insert(true);
        UnbindSubscription(this);
        if Log <> 'insert;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure TableExtensionEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.ExtPing();
        UnbindSubscription(this);
        if Log <> 'ext;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure InternalEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
        Other: Record Neighbor.Beta."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.Int();
        Other.Int();
        UnbindSubscription(this);
        if Log <> 'int;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure TableExtensionBusinessEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.ExtBiz();
        UnbindSubscription(this);
        if Log <> 'extbiz;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure TableExtensionInternalEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
    begin
        Log := '';
        BindSubscription(this);
        Row.ExtInt();
        UnbindSubscription(this);
        if Log <> 'extint;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure InternalTwin()
    var
        Row: Record Neighbor.Alpha."Shared Internal";
        Other: Record Neighbor.Beta."Shared Internal";
    begin
        Log := '';
        BindSubscription(this);
        Row.Ping();
        Other.Ping();
        UnbindSubscription(this);
        if Log <> 'internal;' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnPing, '', false, false)]
    local procedure OnPing()
    begin
        Log += 'ping;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnBiz, '', false, false)]
    local procedure OnBiz()
    begin
        Log += 'biz;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnAfterInsertEvent, '', false, false)]
    local procedure OnInsert()
    begin
        Log += 'insert;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnExtPing, '', false, false)]
    local procedure OnExtPing()
    begin
        Log += 'ext;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Internal", OnPing, '', false, false)]
    local procedure OnInternalPing()
    begin
        Log += 'internal;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnInt, '', false, false)]
    local procedure OnInt()
    begin
        Log += 'int;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnExtBiz, '', false, false)]
    local procedure OnExtBiz()
    begin
        Log += 'extbiz;';
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnExtInt, '', false, false)]
    local procedure OnExtInt()
    begin
        Log += 'extint;';
    end;
}

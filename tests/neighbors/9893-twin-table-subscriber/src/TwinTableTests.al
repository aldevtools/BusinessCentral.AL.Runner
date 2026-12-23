namespace Neighbor.Alpha;

/// A subscriber whose table name two namespaces declare binds to the twin of its file's namespace.
codeunit 50152 "Twin Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure PingOwnNamespaceTwin()
    var
        Row: Record Neighbor.Alpha."Shared Row";
    begin
        Row.DeleteAll();
        Log := '';
        BindSubscription(this);
        Row.Ping();
        UnbindSubscription(this);
        if Log <> 'hit;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure PingOtherNamespaceTwin()
    var
        Row: Record Neighbor.Beta."Shared Row";
    begin
        Row.DeleteAll();
        Log := '';
        BindSubscription(this);
        Row.Ping();
        UnbindSubscription(this);
        if Log <> '' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Row", OnPing, '', false, false)]
    local procedure OnPing()
    begin
        Log += 'hit;';
    end;
}

namespace Neighbor.Alpha;

using Neighbor.Beta;

/// The own namespace over a `using` of another twin's namespace: the plain name binds to the Alpha twin.
codeunit 50158 "Twin Table Own Using Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure PingOwnNamespaceOverUsing()
    var
        Row: Record Neighbor.Alpha."Shared Row";
        Other: Record Neighbor.Beta."Shared Row";
    begin
        Log := '';
        BindSubscription(this);
        Row.Ping();
        Other.Ping();
        UnbindSubscription(this);
        if Log <> 'hit;' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Row", OnPing, '', false, false)]
    local procedure OnPing()
    begin
        Log += 'hit;';
    end;
}

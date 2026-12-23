namespace Neighbor.Epsilon;

using Neighbor.Zeta;

codeunit 50162 "Access Granted Own Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure GrantedOwnTable()
    var
        Named: Codeunit Neighbor.Epsilon."Raise Epsilon";
        Other: Codeunit Neighbor.Zeta."Raise Zeta";
    begin
        Log := '';
        BindSubscription(this);
        Named.Table();
        Log += '|';
        Other.Table();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Access Row", OnPing, '', false, false)]
    local procedure OnIt()
    begin
        Log += 'hit;';
    end;
}

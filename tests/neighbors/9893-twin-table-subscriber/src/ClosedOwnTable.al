namespace Neighbor.Delta;

using Neighbor.Zeta;

codeunit 50160 "Access Closed Own Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure ClosedOwnTable()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit Neighbor.Delta."Raise Delta";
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

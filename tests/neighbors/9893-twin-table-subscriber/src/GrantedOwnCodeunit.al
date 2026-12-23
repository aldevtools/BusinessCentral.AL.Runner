namespace Neighbor.Epsilon;

using Neighbor.Zeta;

codeunit 50163 "Access Granted Own Cu Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure GrantedOwnCodeunit()
    var
        Named: Codeunit Neighbor.Epsilon."Raise Epsilon";
        Other: Codeunit Neighbor.Zeta."Raise Zeta";
    begin
        Log := '';
        BindSubscription(this);
        Named.Cu();
        Log += '|';
        Other.Cu();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Access Cu", OnCuPing, '', false, false)]
    local procedure OnIt()
    begin
        Log += 'hit;';
    end;
}

namespace Neighbor.Delta;

using Neighbor.Zeta;

codeunit 50161 "Access Closed Own Cu Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure ClosedOwnCodeunit()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit Neighbor.Delta."Raise Delta";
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

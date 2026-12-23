codeunit 50173 "Access Ext Public Twin Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure ExtensionEventWhileInternalTwinDeclaresIt()
    var
        Row: Record Neighbor.Zeta."Ext Row";
        ClosedRaiser: Codeunit Neighbor.Delta."Raise Delta";
    begin
        Log := '';
        BindSubscription(this);
        Row.PingExt();
        Log += '|';
        ClosedRaiser.ExtTable();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Ext Row", OnPing, '', false, false)]
    local procedure OnHit0()
    begin
        Log += 'hit;';
    end;
}

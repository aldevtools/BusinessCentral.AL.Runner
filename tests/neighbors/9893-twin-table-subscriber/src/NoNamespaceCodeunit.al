codeunit 50165 "Access No Namespace Cu Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure NoNamespaceCodeunit()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit Neighbor.Delta."Raise Delta";
    begin
        Log := '';
        BindSubscription(this);
        Named.LoneCu();
        Log += '|';
        Other.LoneCu();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Lone Cu", OnCuPing, '', false, false)]
    local procedure OnIt()
    begin
        Log += 'hit;';
    end;
}

codeunit 50164 "Access Bare Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure NoNamespaceTable()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit Neighbor.Delta."Raise Delta";
    begin
        Log := '';
        BindSubscription(this);
        Named.LoneTable();
        Log += '|';
        Other.LoneTable();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Lone Row", OnPing, '', false, false)]
    local procedure OnIt()
    begin
        Log += 'hit;';
    end;
}

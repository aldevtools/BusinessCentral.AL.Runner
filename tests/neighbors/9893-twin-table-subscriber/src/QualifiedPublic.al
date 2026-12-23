codeunit 50167 "Twin Qualified Public Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure QualifiedNoNamespacePublicTable()
    var
        First: Record Neighbor.Alpha."Shared Row";
        Second: Record Neighbor.Beta."Shared Row";
    begin
        Log := '';
        BindSubscription(this);
        First.Ping();
        Log += '|';
        Second.Ping();
        UnbindSubscription(this);
        if Log <> 'alpha table;|beta table;' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure QualifiedNoNamespacePublicCu()
    var
        First: Codeunit Neighbor.Gamma."Shared Pub Cu";
        Second: Codeunit Neighbor.Beta."Shared Pub Cu";
    begin
        Log := '';
        BindSubscription(this);
        First.Ping();
        Log += '|';
        Second.Ping();
        UnbindSubscription(this);
        if Log <> 'gamma cu;|beta cu;' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::Neighbor.Alpha."Shared Row", OnPing, '', false, false)]
    local procedure OnAlphaRow()
    begin
        Log += 'alpha table;';
    end;

    [EventSubscriber(ObjectType::Table, Database::Neighbor.Beta."Shared Row", OnPing, '', false, false)]
    local procedure OnBetaRow()
    begin
        Log += 'beta table;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::Neighbor.Gamma."Shared Pub Cu", OnCuPing, '', false, false)]
    local procedure OnGammaCu()
    begin
        Log += 'gamma cu;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::Neighbor.Beta."Shared Pub Cu", OnCuPing, '', false, false)]
    local procedure OnBetaCu()
    begin
        Log += 'beta cu;';
    end;
}

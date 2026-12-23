codeunit 50150 "Access No Ns Qualified Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure LoneQualifiedNoNamespaceTable()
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

    [Test]
    procedure LoneQualifiedNoNamespaceCu()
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

    [EventSubscriber(ObjectType::Table, Database::Neighbor.Zeta."Lone Row", OnPing, '', false, false)]
    local procedure OnRow()
    begin
        Log += 'hit;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::Neighbor.Zeta."Lone Cu", OnCuPing, '', false, false)]
    local procedure OnCu()
    begin
        Log += 'hit;';
    end;
}

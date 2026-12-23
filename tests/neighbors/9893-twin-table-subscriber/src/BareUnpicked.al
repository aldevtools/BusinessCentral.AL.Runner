codeunit 50166 "Access Bare Unpicked Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure UnpickedTwinTable()
    var
        Other: Codeunit "Raise Bare";
    begin
        Log := '';
        BindSubscription(this);
        Other.BareTable();
        UnbindSubscription(this);
        if Log <> '' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure UnpickedTwinCu()
    var
        Other: Codeunit "Raise Bare";
    begin
        Log := '';
        BindSubscription(this);
        Other.BareCu();
        UnbindSubscription(this);
        if Log <> '' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::Neighbor.Zeta."Bare Row", OnPing, '', false, false)]
    local procedure OnRow()
    begin
        Log += 'hit;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::Neighbor.Zeta."Bare Cu", OnCuPing, '', false, false)]
    local procedure OnCu()
    begin
        Log += 'hit;';
    end;
}

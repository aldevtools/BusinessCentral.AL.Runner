namespace Neighbor.Delta;

codeunit 50154 "Access Bare Qualified Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure BareQualifiedTable()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit "Raise Bare";
    begin
        Log := '';
        BindSubscription(this);
        Named.BareTable();
        Log += '|';
        Other.BareTable();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure BareQualifiedCu()
    var
        Named: Codeunit Neighbor.Zeta."Raise Zeta";
        Other: Codeunit "Raise Bare";
    begin
        Log := '';
        BindSubscription(this);
        Named.BareCu();
        Log += '|';
        Other.BareCu();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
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

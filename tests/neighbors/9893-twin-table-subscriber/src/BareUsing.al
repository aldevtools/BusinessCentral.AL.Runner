namespace Neighbor.Delta;

using Neighbor.Zeta;

codeunit 50151 "Access Bare Using Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure BareUsingTable()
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
    procedure BareUsingCu()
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

    [EventSubscriber(ObjectType::Table, Database::"Bare Row", OnPing, '', false, false)]
    local procedure OnRow()
    begin
        Log += 'hit;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Bare Cu", OnCuPing, '', false, false)]
    local procedure OnCu()
    begin
        Log += 'hit;';
    end;
}

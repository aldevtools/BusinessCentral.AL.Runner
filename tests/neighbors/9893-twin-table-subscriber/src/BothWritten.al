namespace Neighbor.Zeta;

codeunit 50171 "Access Both Written Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure BothWrittenPublicOwnNamespaceTable()
    var
        First: Codeunit Neighbor.Zeta."Raise Zeta";
        Second: Codeunit Neighbor.Beta."Raise Beta Both";
    begin
        Log := '';
        BindSubscription(this);
        First.BothTable();
        Log += '|';
        Second.BothTable();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure BothWrittenPublicOwnNamespaceCu()
    var
        First: Codeunit Neighbor.Zeta."Raise Zeta";
        Second: Codeunit Neighbor.Beta."Raise Beta Both";
    begin
        Log := '';
        BindSubscription(this);
        First.BothCu();
        Log += '|';
        Second.BothCu();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Both Row", OnPing, '', false, false)]
    local procedure OnHit0()
    begin
        Log += 'hit;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Both Cu", OnCuPing, '', false, false)]
    local procedure OnHit1()
    begin
        Log += 'hit;';
    end;
}

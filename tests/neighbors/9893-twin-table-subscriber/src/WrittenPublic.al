codeunit 50170 "Access Written Public Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure WrittenPublicBesideInternalTable()
    var
        PublicRaiser: Codeunit Neighbor.Zeta."Raise Zeta";
        ClosedRaiser: Codeunit Neighbor.Delta."Raise Delta";
    begin
        Log := '';
        BindSubscription(this);
        PublicRaiser.WrittenTable();
        Log += '|';
        ClosedRaiser.WrittenTable();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [Test]
    procedure WrittenPublicBesideInternalCu()
    var
        PublicRaiser: Codeunit Neighbor.Zeta."Raise Zeta";
        ClosedRaiser: Codeunit Neighbor.Delta."Raise Delta";
    begin
        Log := '';
        BindSubscription(this);
        PublicRaiser.WrittenCu();
        Log += '|';
        ClosedRaiser.WrittenCu();
        UnbindSubscription(this);
        if Log <> 'hit;|' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Written Row", OnPing, '', false, false)]
    local procedure OnHit0()
    begin
        Log += 'hit;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Written Cu", OnCuPing, '', false, false)]
    local procedure OnHit1()
    begin
        Log += 'hit;';
    end;
}

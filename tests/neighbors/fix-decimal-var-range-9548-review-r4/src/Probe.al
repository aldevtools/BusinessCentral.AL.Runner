// Round-4 review of the var-argument range (issue 9548). One fact changed per test against a measured cell of corpus pull
// request 1669 (DecimalOverflowMore.al): `field_trycallee_1e16` (the TryFunction callee as a statement), `field_varset_1e16`
// (the first write raises), `field_listget_1e16` (`L.Get(1, X)`), `field_passon_1e16` and `field_event_1e16`.
table 50540 "NB DVR4 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50541 "NB DVR4 Probe"
{
    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [TryFunction]
    local procedure TrySetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetInThenPast(var X: Decimal; V: Decimal)
    begin
        X := 5;
        X := V;
    end;

    local procedure SetSameThenPast(var X: Decimal; V: Decimal)
    begin
        X := 1;
        X := V;
    end;

    local procedure PassOnInThenPast(var X: Decimal)
    begin
        X := 5;
        SetTo(X, 10000000000000000.0);
    end;

    local procedure ListGetAt(var X: Decimal; I: Integer; First: Decimal)
    var
        L: List of [Decimal];
    begin
        X := First;
        L.Add(10000000000000000.0);
        L.Add(10000000000000000.0);
        if I = 1 then
            L.Get(1, X)
        else
            L.Get(2, X);
    end;

    [IntegrationEvent(false, false)]
    procedure OnSetTwo(var X: Decimal)
    begin
    end;

    procedure Show(X: Decimal): Text
    begin
        if (X > 999999999999999.99) or (X < -999999999999999.99) then
            exit('big ' + Format(X / 1000000000000000.0, 0, 9) + ' e15');
        exit(Format(X, 0, 9));
    end;

    procedure TryCalleeUsed(var Row: Record "NB DVR4 Row"): Text
    begin
        if TrySetTo(Row.Amount, 10000000000000000.0) then
            exit('ok: ' + Show(Row.Amount));
        exit('trapped: ' + GetLastErrorCode() + '; after ' + Show(Row.Amount));
    end;

    procedure InThenPast(var Row: Record "NB DVR4 Row"): Text
    begin
        SetInThenPast(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Show(Row.Amount));
    end;

    procedure SameThenPast(var Row: Record "NB DVR4 Row"): Text
    begin
        SetSameThenPast(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Show(Row.Amount));
    end;

    procedure PassOn(var Row: Record "NB DVR4 Row"): Text
    begin
        PassOnInThenPast(Row.Amount);
        exit('ok: ' + Show(Row.Amount));
    end;

    procedure TwoSubscribers(var Row: Record "NB DVR4 Row"): Text
    begin
        OnSetTwo(Row.Amount);
        exit('ok: ' + Show(Row.Amount));
    end;

    procedure ListGet(var Row: Record "NB DVR4 Row"; I: Integer; First: Decimal): Text
    begin
        ListGetAt(Row.Amount, I, First);
        exit('ok: ' + Show(Row.Amount));
    end;
}

codeunit 50542 "NB DVR4 Subscribers"
{
    // The first subscriber writes in range, the second past it; each acts only on the value it expects, so the order of
    // the two decides only whether the second one writes.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR4 Probe", 'OnSetTwo', '', false, false)]
    local procedure SetFive(var X: Decimal)
    begin
        if X = 1 then
            X := 5;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR4 Probe", 'OnSetTwo', '', false, false)]
    local procedure SetPast(var X: Decimal)
    begin
        if X = 5 then
            X := 10000000000000000.0;
    end;
}

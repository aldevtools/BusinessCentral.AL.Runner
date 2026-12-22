// Round-5 review of the var-argument range (issue 9548). In every cell of corpus pull request 1669 (DecimalOverflowMore.al)
// the raising write is the first write to the parameter. Each shape here writes the parameter first, leaving the field's
// value (1), through one write path, then writes past the range: each keeps main's store (no cell measures it).
table 50550 "NB DVR5 Row"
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

codeunit 50551 "NB DVR5 Probe"
{
    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure LeaveIt(var X: Decimal)
    begin
        if X = 0 then
            Error('not reached');
    end;

    local procedure SetCheckedThenPast(var X: Decimal; W: Decimal; V: Decimal)
    begin
        X := W;
        X := V;
    end;

    local procedure EvaluateSameThenPast(var X: Decimal; V: Decimal)
    begin
        Evaluate(X, '1');
        X := V;
    end;

    local procedure ForeachSameThenPast(var X: Decimal; V: Decimal)
    var
        L: List of [Decimal];
    begin
        L.Add(1);
        foreach X in L do;
        X := V;
    end;

    local procedure ListGetSameThenPast(var X: Decimal; V: Decimal)
    var
        L: List of [Decimal];
    begin
        L.Add(1);
        L.Get(1, X);
        X := V;
    end;

    local procedure PassOnSameThenPast(var X: Decimal)
    begin
        SetTo(X, 1);
        SetTo(X, 10000000000000000.0);
    end;

    local procedure PassOnReadThenPast(var X: Decimal)
    begin
        LeaveIt(X);
        SetTo(X, 10000000000000000.0);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSameTwo(var X: Decimal)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnReadTwo(var X: Decimal)
    begin
    end;

    procedure Show(X: Decimal): Text
    begin
        if (X > 999999999999999.99) or (X < -999999999999999.99) then
            exit('big ' + Format(X / 1000000000000000.0, 0, 9) + ' e15');
        exit(Format(X, 0, 9));
    end;

    procedure Run(Shape: Text; var Row: Record "NB DVR5 Row"): Text
    begin
        case Shape of
            'checked':
                SetCheckedThenPast(Row.Amount, 1, 10000000000000000.0);
            'evaluate':
                EvaluateSameThenPast(Row.Amount, 10000000000000000.0);
            'foreach':
                ForeachSameThenPast(Row.Amount, 10000000000000000.0);
            'listget':
                ListGetSameThenPast(Row.Amount, 10000000000000000.0);
            'passonsame':
                PassOnSameThenPast(Row.Amount);
            'passonread':
                PassOnReadThenPast(Row.Amount);
            'subscriberssame':
                OnSameTwo(Row.Amount);
            'subscribersread':
                OnReadTwo(Row.Amount);
        end;
        exit('ok: ' + Show(Row.Amount));
    end;
}

// Two subscribers per event, in either order: a counter decides which one acts first.
codeunit 50552 "NB DVR5 Subscribers"
{
    SingleInstance = true;

    var
        Calls: Integer;

    // The first to run writes the field's value, the second past the range.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR5 Probe", 'OnSameTwo', '', false, false)]
    local procedure SameOrPastA(var X: Decimal)
    begin
        SameOrPast(X);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR5 Probe", 'OnSameTwo', '', false, false)]
    local procedure SameOrPastB(var X: Decimal)
    begin
        SameOrPast(X);
    end;

    // The first to run only reads the parameter, the second writes past the range.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR5 Probe", 'OnReadTwo', '', false, false)]
    local procedure ReadOrPastA(var X: Decimal)
    begin
        ReadOrPast(X);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR5 Probe", 'OnReadTwo', '', false, false)]
    local procedure ReadOrPastB(var X: Decimal)
    begin
        ReadOrPast(X);
    end;

    local procedure SameOrPast(var X: Decimal)
    begin
        Calls += 1;
        if Calls mod 2 = 1 then
            X := 1
        else
            X := 10000000000000000.0;
    end;

    local procedure ReadOrPast(var X: Decimal)
    begin
        Calls += 1;
        if Calls mod 2 = 1 then begin
            if X = 0 then
                Error('not reached');
        end else
            X := 10000000000000000.0;
    end;
}

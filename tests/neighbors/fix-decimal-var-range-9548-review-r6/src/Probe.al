// Round-6 review of the var-argument range (issue 9548). In every cell of corpus pull request 1669 (DecimalOverflowMore.al)
// the raising write is the first write to the parameter. Here a DotNet member writes the parameter by reference first
// (System.Decimal.TryParse), then a `:=` writes past the range: each keeps main's store (no cell measures it). The DotNet
// write itself past the range is no write any cell measures either.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Decimal"; NbDvr6DnDecimal) { }
    }
}

table 50560 "NB DVR6 Row"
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

codeunit 50561 "NB DVR6 Probe"
{
    local procedure DotNetThenPast(var X: Decimal; S: Text; V: Decimal)
    var
        D: DotNet NbDvr6DnDecimal;
    begin
        D.TryParse(S, X);
        X := V;
    end;

    local procedure DotNetPast(var X: Decimal)
    var
        D: DotNet NbDvr6DnDecimal;
    begin
        D.TryParse('10000000000000000', X);
    end;

    procedure Show(X: Decimal): Text
    begin
        if (X > 999999999999999.99) or (X < -999999999999999.99) then
            exit('big ' + Format(X / 1000000000000000.0, 0, 9) + ' e15');
        exit(Format(X, 0, 9));
    end;

    procedure Run(Shape: Text; var Row: Record "NB DVR6 Row"): Text
    begin
        case Shape of
            'same':
                DotNetThenPast(Row.Amount, '1', 10000000000000000.0);
            'other':
                DotNetThenPast(Row.Amount, '5', 10000000000000000.0);
            'past':
                DotNetPast(Row.Amount);
        end;
        exit('ok: ' + Show(Row.Amount));
    end;
}

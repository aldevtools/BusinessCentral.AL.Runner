// The minimal repro of al-runner issue 9548, unchanged (the reporter wrote it as an invented example).
table 50300 "Sample Amount Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50301 "Sample Var Range"
{
    Subtype = Test;

    [Test]
    procedure VarArgumentSetsBack()
    var
        Row: Record "Sample Amount Row";
    begin
        Row.Id := 2;
        Row.Amount := 1;
        Row.Insert();
        asserterror SetLargeThenBack(Row.Amount);
        // BC: the range error above, and Row.Amount = 1.
        // AL Runner: "An error was expected inside an ASSERTERROR statement."
    end;

    local procedure SetLargeThenBack(var D: Decimal)
    begin
        D := 10000000000000000.0;   // BC raises here
        D := 5;
    end;
}

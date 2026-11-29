// The reviewer's probe of round 1, finding H2: a field that already holds a value past the range (List.Get) is handed to a
// callee that only reads it. Keeps main's pass.
table 50510 "LV Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50513 "LV Tests"
{
    Subtype = Test;

    local procedure LeaveIt(var X: Decimal)
    begin
        if X = 0 then
            Error('not reached');
    end;

    [Test]
    procedure ListGetThenLeave()
    var
        Row: Record "LV Row";
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0);
        L.Get(1, Row.Amount);
        LeaveIt(Row.Amount);
        if Row.Amount <> 10000000000000000.0 then
            Error('changed');
    end;
}

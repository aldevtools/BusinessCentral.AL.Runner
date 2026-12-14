// ADR-083 amendment 2026-12-13: a statement the runtime refuses is not a write whose target is not named; what the rest of
// the routine names is its reach, as on main. The install code stops; a test of the table written after the refused
// statement and a test of a table nothing names show what each runs as.

table 59810 "WRS Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59811 "WRS Refused Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59812 "WRS Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59813 "WRS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WRS Stop Row" temporary;
        W: Record "WRS Refused Row";
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Debugger.Deactivate(); W.K := 'A'; if W.Insert() then;
    end;
}

codeunit 59814 "WRS Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsRefused()
    var
        R: Record "WRS Refused Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WRS Other Row";
    begin
        if R.Get('A') then;
    end;
}

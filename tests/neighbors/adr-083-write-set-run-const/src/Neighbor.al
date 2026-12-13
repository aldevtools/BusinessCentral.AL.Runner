// ADR-083 amendment 2026-12-13: a codeunit run by Codeunit.Run is not among the calls the analysis follows, so what its OnRun writes is not named: main's answer (the tables the reach declares) stays.
// The install code stops (a filter in group 1 on a temporary record is not run); what follows is never run, only its
// static reach says what it would have written. A test that reads a table the install code does not name shows whether it ran flagged.

table 59800 "WRN Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59801 "WRN Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59802 "WRN Write Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59809 "WRN Helper"
{
    trigger OnRun()
    var
        W: Record "WRN Write Row";
    begin
        W.K := 'A';
        if W.Insert() then;
    end;
}

codeunit 59803 "WRN Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WRN Stop Row" temporary;
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Codeunit.Run(Codeunit::"WRN Helper");
    end;
}

codeunit 59804 "WRN Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WRN Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsWrite()
    var
        R: Record "WRN Write Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

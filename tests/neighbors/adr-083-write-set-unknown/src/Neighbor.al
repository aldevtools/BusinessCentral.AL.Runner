// ADR-083 amendment 2026-12-13: a reach with a run by an id known only at run time writes a table the analysis does not name; main's answer (the tables the reach declares) stays.

table 59750 "WU Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59751 "WU Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59752 "WU Run Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59753 "WU Runner"
{
    trigger OnRun()
    begin
    end;
}

codeunit 59754 "WU Run By Id Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WU Stop Row" temporary;
        Id: Integer;
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Id := Codeunit::"WU Runner"; Codeunit.Run(Id);
    end;
}

codeunit 59755 "WU Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WU Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

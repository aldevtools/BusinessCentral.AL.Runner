// ADR-083 amendment 2026-12-13: NavApp.LoadPackageData with a table id known only at run time loads a table the analysis does not name; main's answer (the tables the reach declares) stays.
// The install code stops (a filter in group 1 on a temporary record is not run); what follows is never run, only its
// static reach says what it would have written. A test that reads a table the install code does not name shows whether it ran flagged.

table 59790 "WPR Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59791 "WPR Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59792 "WPR Write Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59793 "WPR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WPR Stop Row" temporary;
        Id: Integer;
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Id := Database::"WPR Write Row"; NavApp.LoadPackageData(Id);
    end;
}

codeunit 59794 "WPR Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WPR Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsWrite()
    var
        R: Record "WPR Write Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

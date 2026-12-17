// ADR-083 amendment 2026-12-13: NavApp.LoadPackageData with a constant table id loads that table only (main resolved it the same way).
// The install code stops (a filter in group 1 on a temporary record is not run); what follows is never run, only its
// static reach says what it would have written. A test that reads "WPC Write Row" only shows whether it ran flagged.

table 59780 "WPC Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59781 "WPC Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59782 "WPC Write Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59783 "WPC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WPC Stop Row" temporary;
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        NavApp.LoadPackageData(Database::"WPC Write Row");
    end;
}

codeunit 59784 "WPC Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WPC Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsWrite()
    var
        R: Record "WPC Write Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

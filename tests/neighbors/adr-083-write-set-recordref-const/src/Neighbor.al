// ADR-083 amendment 2026-12-13: a RecordRef opened on a constant table id writes that table only (main resolved it the same way).
// The install code stops (a filter in group 1 on a temporary record is not run); what follows is never run, only its
// static reach says what it would have written. A test that reads "WRC Write Row" only shows whether it ran flagged.

table 59760 "WRC Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59761 "WRC Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59762 "WRC Write Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59763 "WRC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WRC Stop Row" temporary;
        RR: RecordRef;
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        RR.Open(Database::"WRC Write Row"); RR.Insert();
    end;
}

codeunit 59764 "WRC Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WRC Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsWrite()
    var
        R: Record "WRC Write Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

// ADR-083 amendment 2026-12-13: a RecordRef opened on a table id known only at run time can write any table.
// The install code stops (a filter in group 1 on a temporary record is not run); what follows is never run, only its
// static reach says what it would have written. A test that reads a table the install code does not name shows whether it ran flagged.

table 59770 "WRR Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59771 "WRR Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59772 "WRR Write Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59773 "WRR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WRR Stop Row" temporary;
        RR: RecordRef;
        Id: Integer;
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Id := Database::"WRR Write Row"; RR.Open(Id); RR.Insert();
    end;
}

codeunit 59774 "WRR Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WRR Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsWrite()
    var
        R: Record "WRR Write Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

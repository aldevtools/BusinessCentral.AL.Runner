// ADR-083 amendment 2026-12-13: refused install code marks the tables it can write, not the tables it only reads.
// Each install codeunit stops, and its reach is one shape; the test of its table shows whether it ran flagged.

table 59700 "WS Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59701 "WS ReadOnly Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59702 "WS Direct Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59703 "WS Called Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59704 "WS Published Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59705 "WS SubRead Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59706 "WS Trigger Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert()
    var
        W: Record "WS Triggered Row";
    begin
        W.K := 'A';
        if W.Insert() then;
    end;
}

table 59707 "WS Triggered Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59708 "WS Deleted Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59709 "WS Temp Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59710 "WS Refused Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59711 "WS Other Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59727 "WS Truncated Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59728 "WS Truncate Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        W: Record "WS Truncated Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        W.Truncate();
    end;
}

codeunit 59712 "WS Helper"
{
    procedure Go()
    begin
        Deeper();
    end;

    local procedure Deeper()
    var
        W: Record "WS Called Row";
    begin
        W.K := 'A';
        if W.Insert() then;
    end;
}

codeunit 59713 "WS Publisher"
{
    procedure Raise()
    begin
        OnSomething();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSomething()
    begin
    end;
}

codeunit 59714 "WS Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WS Publisher", 'OnSomething', '', false, false)]
    local procedure Handle()
    var
        W: Record "WS Published Row";
    begin
        W.K := 'A';
        if W.Insert() then;
    end;
}

codeunit 59715 "WS ReadPublisher"
{
    procedure Raise()
    begin
        OnSomething();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSomething()
    begin
    end;
}

codeunit 59716 "WS ReadSubscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WS ReadPublisher", 'OnSomething', '', false, false)]
    local procedure Handle()
    var
        R: Record "WS SubRead Row";
    begin
        if R.Get('A') then;
    end;
}

codeunit 59717 "WS ReadOnly Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        R: Record "WS ReadOnly Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        if R.Get('A') then;
    end;
}

codeunit 59718 "WS Direct Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        W: Record "WS Direct Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        W.K := 'A'; if W.Insert() then;
    end;
}

codeunit 59719 "WS Called Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        H: Codeunit "WS Helper";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        H.Go();
    end;
}

codeunit 59720 "WS Publisher Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        P: Codeunit "WS Publisher";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        P.Raise();
    end;
}

codeunit 59721 "WS SubReads Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        P: Codeunit "WS ReadPublisher";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        P.Raise();
    end;
}

codeunit 59722 "WS Trigger Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        T: Record "WS Trigger Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        T.K := 'A'; if T.Insert(true) then;
    end;
}

codeunit 59723 "WS Delete Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        W: Record "WS Deleted Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        W.DeleteAll();
    end;
}

codeunit 59724 "WS Temp Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        W: Record "WS Temp Row" temporary;
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        W.K := 'A'; if W.Insert() then;
    end;
}

codeunit 59725 "WS Refused Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WS Stop Row" temporary;
        W: Record "WS Refused Row";
    begin
        // The install code stops here (a filter in group 1 on a temporary record is not run); what follows is never run,
        // only its static reach says what it would have written.
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Debugger.Deactivate(); W.K := 'A'; if W.Insert() then;
    end;
}

codeunit 59726 "WS Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsReadOnly()
    var
        R: Record "WS ReadOnly Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsDirect()
    var
        R: Record "WS Direct Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsCalled()
    var
        R: Record "WS Called Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsPublished()
    var
        R: Record "WS Published Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsSubRead()
    var
        R: Record "WS SubRead Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTrigger()
    var
        R: Record "WS Trigger Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTriggered()
    var
        R: Record "WS Triggered Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsDeleted()
    var
        R: Record "WS Deleted Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTemp()
    var
        R: Record "WS Temp Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsRefused()
    var
        R: Record "WS Refused Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTruncated()
    var
        R: Record "WS Truncated Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsOther()
    var
        R: Record "WS Other Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsNoTable()
    begin
    end;
}

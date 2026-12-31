codeunit 60980 "LMC Inst"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 60981 "LMC Tests"
{
    Subtype = Test;

    // Reads only what the login's call left: no binding, no publisher.
    [Test]
    procedure RowTheLoginCallWrote()
    var
        Row: Record "LMC Login Row";
    begin
        if Row.Count() <> 1 then
            Error('rows %1', Row.Count());
    end;

    // The subscriber's global as the login's call left it.
    [Test]
    procedure SubscriberTheLoginChanged()
    var
        Publisher: Codeunit "LMC Publisher";
        Calls: Integer;
    begin
        Calls := Publisher.Raise();
        if Calls <> 2 then
            Error('calls %1', Calls);
    end;
}

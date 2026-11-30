table 52990 "IS Companies Seed"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 52991 "IS Companies Free"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 52992 "IS Companies Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seed: Record "IS Companies Seed";
    begin
        Seed.K := 'X';
        Seed.Insert();
    end;
}

codeunit 52993 "IS Companies Tests"
{
    Subtype = Test;

    // A constant row the per-company install code wrote in the other company: the empty dependency subscriber reaches
    // nothing, main's answer (BC writes it in each company: record/BfInstallTests.al:125-140).
    [Test]
    procedure OtherCompany_InstallRow_WithDependencyCompanyOpenSubscriber()
    var
        Seed: Record "IS Companies Seed";
    begin
        Seed.ChangeCompany('IS Other Co');
        Seed.Get('X');
    end;

    // The session company runs every subscriber: answered as on main.
    [Test]
    procedure SessionCompany_InstallRow()
    var
        Seed: Record "IS Companies Seed";
    begin
        Seed.Get('X');
    end;

    // A table of the app no install code writes: answered in the other company as on main.
    [Test]
    procedure OtherCompany_TableNoInstallCodeWrites()
    var
        Free: Record "IS Companies Free";
    begin
        Free.ChangeCompany('IS Other Co');
        if not Free.IsEmpty() then
            Error('rows');
        Free.K := 'Y';
        Free.Insert();
    end;
}

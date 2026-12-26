table 79700 "NB AI Seen"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Identifier; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 79701 "NB AI Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seen: Record "NB AI Seen";
    begin
        Seen.Id := 1;
        Seen.Identifier := CopyStr(Session.ApplicationIdentifier(), 1, 30);
        Seen.Insert();
    end;
}

// Each test expects what main answers, so a row that differs prints what the head answers.
codeunit 79700 "NB AI Tests"
{
    Subtype = Test;

    [Test]
    procedure ApplicationIdentifier()
    begin
        if Session.ApplicationIdentifier() <> 'NAV' then
            Error('ApplicationIdentifier=%1', Session.ApplicationIdentifier());
    end;

    [Test]
    procedure IsOnPrem()
    var
        EnvironmentInformation: Codeunit "Environment Information";
    begin
        if not EnvironmentInformation.IsOnPrem() then
            Error('IsOnPrem=No');
    end;

    [Test]
    procedure IdentifierTheInstallCodeStored()
    var
        Seen: Record "NB AI Seen";
    begin
        Seen.Get(1);
        if Seen.Identifier <> 'NAV' then
            Error('stored=%1', Seen.Identifier);
    end;
}

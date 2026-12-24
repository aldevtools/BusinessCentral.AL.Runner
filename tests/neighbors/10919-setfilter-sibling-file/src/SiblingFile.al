// SetFilter with a value that is no member (al-runner issue 10919) under GlobalLanguage 1030, in an app that ships a file of
// another Danish culture (da-GL) and no da-DK file. The file has a unit for the OptionCaption of the field Opt.

table 70370 "NM Sibling Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 70371 "NM Sibling Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Danish(Value: Text)
    var
        Row: Record "NM Sibling Row";
        Got: Text;
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Opt, Value);
        GlobalLanguage(1033);
        Got := GetLastErrorText();
        if not Got.StartsWith('Filteret "' + Value + '" er ikke gyldigt for feltet Opt') then
            Error('got [%1]', Got);
    end;

    [Test]
    procedure Kept_SiblingFileAlone()
    begin
        Danish('Delta');
    end;

    [Test]
    procedure Kept_SiblingFileAloneNegative()
    begin
        Danish('-1');
    end;

    [Test]
    procedure Same_EnglishWord()
    var
        Row: Record "NM Sibling Row";
    begin
        asserterror Row.SetFilter(Opt, 'Delta');
        if GetLastErrorCode() <> 'Filter:CSide' then
            Error('got [%1]', GetLastErrorCode());
    end;
}

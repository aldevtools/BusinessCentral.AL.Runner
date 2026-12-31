/// A codeunit that starts from what a Disabled one left: the data of the first one already holds what its login stored.
/// The second login changes no entry, so only the mark of the data says that the value counts the logins.
codeunit 81330 "LCR Disabled First"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Test_Left1_ReadsAnotherKey()
    var
        Once: Codeunit "LCR Once";
    begin
        if Once.HasOther() then
            Error('other');
    end;
}

codeunit 81331 "LCR After Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    // Must not end with a value.
    [Test]
    procedure Test_Left2_FirstSession()
    var
        Once: Codeunit "LCR Once";
    begin
        Error('First %1', Once.First());
    end;
}

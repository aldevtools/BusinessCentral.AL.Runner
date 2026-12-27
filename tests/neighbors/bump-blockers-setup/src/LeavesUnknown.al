// Runs before "NB Tests": its test is not run after it committed, so what it wrote is not known to later codeunits.
codeunit 50119 "NB Leaves Unknown"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Leaves_A_Row_And_A_Stored_Value_Unknown()
    var
        Left: Record "NB Left";
    begin
        Left.Id := 1;
        Left.Insert();
        IsolatedStorage.Set('nb', 'x', DataScope::Module);
        Commit();
        WorkDate(ClosingDate(Today()));
    end;
}

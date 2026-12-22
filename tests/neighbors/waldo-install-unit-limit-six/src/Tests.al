codeunit 51240 "Unit Limit Tests 8006"
{
    Subtype = Test;

    [Test]
    procedure FeatureRowExists()
    var
        Feature: Record "Unit Limit Feature 8006";
    begin
        // A's install inserts it whatever the B subscribers do
        Feature.Get('A-FEATURE');
    end;

    [Test]
    procedure ReachesNoInstalledTable()
    begin
        // reaches nothing the refused installs wrote: runs on main and head, so the two runs compare
        if 6 * 8 <> 48 then
            Error('arithmetic');
    end;
}

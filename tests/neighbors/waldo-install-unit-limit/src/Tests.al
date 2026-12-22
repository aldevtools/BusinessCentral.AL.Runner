codeunit 51140 "Unit Limit Tests 8005"
{
    Subtype = Test;

    [Test]
    procedure FeatureRowExists()
    var
        Feature: Record "Unit Limit Feature 8005";
    begin
        // A's install inserts it whatever the B subscribers do
        Feature.Get('A-FEATURE');
    end;
}

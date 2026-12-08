// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-transferfields-table-boolean-method
// Draft observation: test the same-type removed source field with both InitPrimaryKey modes.
codeunit 99472 "REC Removed Boolean Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Source: Record "REC Removed Boolean Source";
        Target: Record "REC Removed Boolean Target";

    [Test]
    procedure TransferFields_RemovedBooleanSource_PreservesLiveTarget()
    begin
        Initialize();
        Target.TransferFields(Source);
        if not Target."Feature Enabled" then
            Error('The removed source field must preserve the live value.');
        if Target.Description <> 'LIVE VALUE' then
            Error('Transfer must copy the adjacent live field.');
        if Target.Id <> 51 then
            Error('Default transfer must copy the primary key.');
    end;

    [Test]
    procedure TransferFields_RemovedBooleanSource_WithoutPrimaryKey()
    begin
        Initialize();
        Target.TransferFields(Source, false);
        if not Target."Feature Enabled" then
            Error('The removed source field must preserve the live value.');
        if Target.Description <> 'LIVE VALUE' then
            Error('Transfer must copy the adjacent live field.');
        if Target.Id <> 87 then
            Error('InitPrimaryKey false must keep the destination key.');
    end;

    local procedure Initialize()
    begin
        Source.DeleteAll();
        Target.DeleteAll();
        Source.Init();
        Source.Id := 51;
        Source.Description := 'LIVE VALUE';
        Target.Init();
        Target.Id := 87;
        Target."Feature Enabled" := true;
    end;
}

codeunit 71180 "IPD Tests"
{
    Subtype = Test;

    // Four apps with no dependency path read platform tables in their install code (al-runner issue 6924, ADR-079
    // amendment 3). Each install logs what it read; a test compares it with the same read in the test session.

    [Test]
    procedure TiedInstallCalcFieldsTheOwnCodeunitCaption()
    var
        L: Record "IPD D1 Log";
        R: Codeunit "IPD D1 Read";
    begin
        L.Get('CUCAP');
        if L.Value <> R.Describe('CUCAP') then
            Error('install %1, session %2', L.Value, R.Describe('CUCAP'));
    end;

    [Test]
    procedure TiedInstallReadsTheOwnCodeunitName()
    var
        L: Record "IPD D1 Log";
        R: Codeunit "IPD D1 Read";
    begin
        L.Get('CUNAME');
        if L.Value <> R.Describe('CUNAME') then
            Error('install %1, session %2', L.Value, R.Describe('CUNAME'));
    end;

    [Test]
    procedure TiedInstallReadsTheOwnPageCaption()
    var
        L: Record "IPD D2 Log";
        R: Codeunit "IPD D2 Read";
    begin
        L.Get('PAGECAP');
        if L.Value <> R.Describe('PAGECAP') then
            Error('install %1, session %2', L.Value, R.Describe('PAGECAP'));
    end;

    [Test]
    procedure TiedInstallFiltersOnObjectName()
    var
        L: Record "IPD D2 Log";
        R: Codeunit "IPD D2 Read";
    begin
        L.Get('BYNAME');
        if L.Value <> R.Describe('BYNAME') then
            Error('install %1, session %2', L.Value, R.Describe('BYNAME'));
    end;

    [Test]
    procedure TiedInstallReadsTheOwnCodeunitMetadata()
    var
        L: Record "IPD D3 Log";
        R: Codeunit "IPD D3 Read";
    begin
        L.Get('CMOWN');
        if L.Value <> R.Describe('CMOWN') then
            Error('install %1, session %2', L.Value, R.Describe('CMOWN'));
    end;

    [Test]
    procedure TiedInstallFiltersFeatureKeyOnCanTry()
    var
        L: Record "IPD D3 Log";
        R: Codeunit "IPD D3 Read";
    begin
        L.Get('FKCANTRY');
        if L.Value <> R.Describe('FKCANTRY') then
            Error('install %1, session %2', L.Value, R.Describe('FKCANTRY'));
    end;

    // The test app depends on D4, so it is installed after D4: its rows are not there in D4's install.
    [Test]
    procedure InstallDoesNotSeeAPageOfAnAppInstalledLater()
    var
        L: Record "IPD D4 Log";
    begin
        L.Get('LATERPAGE');
        if L.Value <> 'No' then
            Error('page of the test app: %1', L.Value);
    end;

    [Test]
    procedure InstallDoesNotSeeACodeunitCaptionOfAnAppInstalledLater()
    var
        L: Record "IPD D4 Log";
    begin
        L.Get('LATERCU');
        if L.Value <> '' then
            Error('caption of the test codeunit: %1', L.Value);
    end;
}

page 71185 "IPD T Page"
{
    Caption = 'IPD T Page Caption';
}

// `Language` of a report variable after the run that used it, and two variables initialized before either runs.
// Each codeunit prints what it read with Error('R|...'). No table row is needed: the reports have no dataitem.
report 50130 "R1 Bare"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
}

report 50131 "R2 Init"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnInitReport()
    begin
        CurrReport.Language := 2057;
    end;
}

report 50132 "R3 Pre"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    begin
        CurrReport.Language := 1036;
    end;
}

codeunit 50230 "R1 Execute"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadAfterExecute()
    var
        Rpt: Report "R1 Bare";
    begin
        Rpt.Language := 1031;
        Rpt.Execute('');
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50231 "R2 RunModal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadAfterRunModal()
    var
        Rpt: Report "R1 Bare";
    begin
        Rpt.Language := 1031;
        Rpt.RunModal();
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50232 "R3 Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadAfterRun()
    var
        Rpt: Report "R1 Bare";
    begin
        Rpt.Language := 1031;
        Rpt.Run();
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50233 "R4 Run Init"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadAfterRunOfInitReport()
    var
        Rpt: Report "R2 Init";
    begin
        Rpt.Language := 1031;
        Rpt.Run();
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50234 "R5 Trigger Assigns"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadAfterExecuteOfAssigningReport()
    var
        Rpt: Report "R3 Pre";
    begin
        Rpt.Language := 1031;
        Rpt.Execute('');
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50235 "R6 Set After"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AssignAfterRunModal()
    var
        Rpt: Report "R1 Bare";
    begin
        Rpt.Language := 1031;
        Rpt.RunModal();
        Rpt.Language := 2057;
        Error('R|%1', Rpt.Language);
    end;
}

codeunit 50236 "R7 Two Variables"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoInitializedBeforeEitherRuns()
    var
        A: Report "R2 Init";
        B: Report "R2 Init";
    begin
        A.Language := 1031;
        B.Language := 1031;
        A.Run();
        B.Run();
        Error('R|%1', Format(DMY2Date(25, 3, 2026), 0, 4));
    end;
}

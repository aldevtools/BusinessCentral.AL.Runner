// Neighbors of al-runner issue 10628: a number sequence that was there before the run, after a test that failed, after a report with
// steps of its own, and after a row under TransactionModel::AutoRollback. The last test, Z_Reads, checks the number: 100 was taken by the
// install codeunit, so a number that was undone fails it.

table 50100 "SFT Row"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Content; Text[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "SFT Card"
{
    PageType = Card;
    SourceTable = "SFT Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

report 50100 "SFT Commits"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport() begin Commit(); end;
}

codeunit 50100 "SFT Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('SFT0', 100, 1, true); if NumberSequence.Next('SFT0', true) = 0 then;
        NumberSequence.Insert('SFT1', 100, 1); if NumberSequence.Next('SFT1') = 0 then;
        NumberSequence.Insert('SFT2', 100, 1); if NumberSequence.Next('SFT2') = 0 then;
        NumberSequence.Insert('SFT3', 100, 1); if NumberSequence.Next('SFT3') = 0 then;
        NumberSequence.Insert('SFT4', 100, 1); if NumberSequence.Next('SFT4') = 0 then;
        NumberSequence.Insert('SFT5', 100, 1); if NumberSequence.Next('SFT5') = 0 then;
        NumberSequence.Insert('SFT6', 100, 1); if NumberSequence.Next('SFT6') = 0 then;
        NumberSequence.Insert('SFT7', 100, 1); if NumberSequence.Next('SFT7') = 0 then;
        NumberSequence.Insert('SFT8', 100, 1); if NumberSequence.Next('SFT8') = 0 then;
        NumberSequence.Insert('SFT9', 100, 1); if NumberSequence.Next('SFT9') = 0 then;
        NumberSequence.Insert('SFT10', 100, 1); if NumberSequence.Next('SFT10') = 0 then;
        NumberSequence.Insert('SFT11', 100, 1); if NumberSequence.Next('SFT11') = 0 then;
        NumberSequence.Insert('SFT12', 100, 1); if NumberSequence.Next('SFT12') = 0 then;
        NumberSequence.Insert('SFT13', 100, 1); if NumberSequence.Next('SFT13') = 0 then;
        NumberSequence.Insert('SFT14', 100, 1); if NumberSequence.Next('SFT14') = 0 then;
        NumberSequence.Insert('SFT15', 100, 1); if NumberSequence.Next('SFT15') = 0 then;
        NumberSequence.Insert('SFT16', 100, 1); if NumberSequence.Next('SFT16') = 0 then;
        NumberSequence.Insert('SFT17', 100, 1); if NumberSequence.Next('SFT17') = 0 then;
        NumberSequence.Insert('SFT18', 100, 1); if NumberSequence.Next('SFT18') = 0 then;
        NumberSequence.Insert('SFT19', 100, 1); if NumberSequence.Next('SFT19') = 0 then;
        NumberSequence.Insert('SFT20', 100, 1); if NumberSequence.Next('SFT20') = 0 then;
        NumberSequence.Insert('SFT21', 100, 1); if NumberSequence.Next('SFT21') = 0 then;
        NumberSequence.Insert('SFT22', 100, 1); if NumberSequence.Next('SFT22') = 0 then;
        NumberSequence.Insert('SFT23', 100, 1); if NumberSequence.Next('SFT23') = 0 then;
        NumberSequence.Insert('SFT24', 100, 1); if NumberSequence.Next('SFT24') = 0 then;
        NumberSequence.Insert('SFT25', 100, 1); if NumberSequence.Next('SFT25') = 0 then;
        NumberSequence.Insert('SFT26', 100, 1); if NumberSequence.Next('SFT26') = 0 then;
        NumberSequence.Insert('SFT27', 100, 1); if NumberSequence.Next('SFT27') = 0 then;
        NumberSequence.Insert('SFT28', 100, 1); if NumberSequence.Next('SFT28') = 0 then;
        NumberSequence.Insert('SFT29', 100, 1); if NumberSequence.Next('SFT29') = 0 then;
        NumberSequence.Insert('SFT30', 100, 1); if NumberSequence.Next('SFT30') = 0 then;
        NumberSequence.Insert('SFT31', 100, 1); if NumberSequence.Next('SFT31') = 0 then;
        NumberSequence.Insert('SFT32', 100, 1); if NumberSequence.Next('SFT32') = 0 then;
        NumberSequence.Insert('SFT33', 100, 1); if NumberSequence.Next('SFT33') = 0 then;
    end;
}

report 50101 "SFT Runs Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport() begin Codeunit.Run(Codeunit::"SFT Reports"); end;
}

report 50102 "SFT Modal In Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport() begin Report.RunModal(Report::"SFT Commits", false); end;
}

codeunit 50104 "SFT Reports" { trigger OnRun() begin Report.Run(Report::"SFT Commits", false); end; }

codeunit 50105 "SFT Traps" { trigger OnRun() begin asserterror Error('trapped in a run'); end; }

codeunit 50106 "SFT Commits And Fails" { trigger OnRun() var Row: Record "SFT Row"; begin Row.Insert(); Commit(); Error('the run fails'); end; }

report 50103 "SFT Quiet"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

codeunit 50101 "SFT Empty" { trigger OnRun() begin end; }

codeunit 50103 "SFT Writes" { trigger OnRun() var Row: Record "SFT Row"; begin Row.Insert(); end; }

codeunit 50102 "SFT Steps" { procedure Fail() begin Error('fails in a procedure'); end; }

// Company: a sequence of the company.
codeunit 50110 "SFT Company"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT0', 3, true) = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT0', true) <> 103 then
            Error('a number was undone');
    end;
}

// Third Test: the failing drawing test is the third.
codeunit 50111 "SFT Third Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
    end;

    [Test]
    procedure B_Second()
    begin
        if NumberSequence.Current('SFT1') = 0 then;
    end;

    [Test]
    procedure C_Third()
    begin
        if NumberSequence.Range('SFT1', 3) = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT1') <> 103 then
            Error('a number was undone');
    end;
}

// Two Failed Before: two failed tests before the draws.
codeunit 50112 "SFT Two Failed Before"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        Error('fails on purpose');
    end;

    [Test]
    procedure B_Second()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
        Error('fails on purpose');
    end;

    [Test]
    procedure C_Third()
    begin
        if NumberSequence.Range('SFT2', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT2') <> 103 then
            Error('a number was undone');
    end;
}

// TestField Fails: the test fails by a TestField.
codeunit 50113 "SFT TestField Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        if NumberSequence.Range('SFT3', 3) = 0 then;
        Row.TestField(Content);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT3') <> 103 then
            Error('a number was undone');
    end;
}

// Get Fails: the test fails by a Get.
codeunit 50114 "SFT Get Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        if NumberSequence.Range('SFT4', 3) = 0 then;
        Row.Get(99);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT4') <> 103 then
            Error('a number was undone');
    end;
}

// Failed In Procedure: a procedure of another codeunit fails.
codeunit 50115 "SFT Failed In Procedure"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Steps: Codeunit "SFT Steps";
    begin
        if NumberSequence.Range('SFT5', 3) = 0 then;
        Steps.Fail();
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT5') <> 103 then
            Error('a number was undone');
    end;
}

// Two Readers: a failed reader stands between the draws and the read.
codeunit 50116 "SFT Two Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT6', 3) = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        if NumberSequence.Current('SFT6') = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure C_Third()
    begin
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT6') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Between: a failed test that touches nothing between the draws and the read.
codeunit 50117 "SFT Failed Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT7', 3) = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT7') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Commit Between: a failed test with a Commit() between them.
codeunit 50118 "SFT Failed Commit Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT8', 3) = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        Commit();
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT8') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Restart: the failed test restarts the sequence.
codeunit 50119 "SFT Failed Restart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        NumberSequence.Restart('SFT9', 500);
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT9') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Run: the failed test runs a codeunit.
codeunit 50120 "SFT Failed Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        Codeunit.Run(Codeunit::"SFT Empty");
        if NumberSequence.Range('SFT10', 3) = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT10') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Trap: the failed test traps an error before.
codeunit 50121 "SFT Failed Trap"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT11', 3) = 0 then;
        asserterror Error('trapped');
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT11') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Page: the failed test opens a page.
codeunit 50122 "SFT Failed Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Card: TestPage "SFT Card";
    begin
        if NumberSequence.Range('SFT12', 3) = 0 then;
        Card.OpenView();
        Card.Close();
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT12') <> 103 then
            Error('a number was undone');
    end;
}

// Report Commits: a report with a Commit().
codeunit 50123 "SFT Report Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT13', 3) = 0 then;
        Report.Run(Report::"SFT Commits", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT13') <> 103 then
            Error('a number was undone');
    end;
}

// Report Before: such a report in a test before the draws.
codeunit 50124 "SFT Report Before"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        Report.Run(Report::"SFT Commits", false);
    end;

    [Test]
    procedure B_Second()
    begin
        if NumberSequence.Range('SFT14', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT14') <> 103 then
            Error('a number was undone');
    end;
}

// Report Commits Failed: such a report in a test that fails.
codeunit 50125 "SFT Report Commits Failed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT15', 3) = 0 then;
        Report.Run(Report::"SFT Commits", false);
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT15') <> 103 then
            Error('a number was undone');
    end;
}

// Report Modal: such a report by RunModal.
codeunit 50126 "SFT Report Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT16', 3) = 0 then;
        Report.RunModal(Report::"SFT Commits", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT16') <> 103 then
            Error('a number was undone');
    end;
}

// Report Variable: such a report by a report variable.
codeunit 50127 "SFT Report Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Commits: Report "SFT Commits";
    begin
        if NumberSequence.Range('SFT17', 3) = 0 then;
        Commits.UseRequestPage(false);
        Commits.Run();
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT17') <> 103 then
            Error('a number was undone');
    end;
}

// Rollback Row: a row under AutoRollback, then a Commit() and the draws.
codeunit 50128 "SFT Rollback Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
    end;

    [Test]
    procedure B_Second()
    begin
        Commit();
        if NumberSequence.Range('SFT18', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT18') <> 103 then
            Error('a number was undone');
    end;
}

// Rollback Row Failed: such a test that fails.
codeunit 50129 "SFT Rollback Row Failed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
        Error('fails on purpose');
    end;

    [Test]
    procedure B_Second()
    begin
        if NumberSequence.Range('SFT19', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT19') <> 103 then
            Error('a number was undone');
    end;
}

// Rollback Row Reads: such a test that also reads the sequence, and no Commit() before the draws.
codeunit 50130 "SFT Rollback Row Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
        if NumberSequence.Current('SFT20') = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        if NumberSequence.Range('SFT20', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT20') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Run Rows: a test writes a row, runs a codeunit that writes one, and fails; the next one draws.
codeunit 50131 "SFT Failed Run Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
        Codeunit.Run(Codeunit::"SFT Writes");
        Error('fails on purpose');
    end;

    [Test]
    procedure B_Draws()
    begin
        if NumberSequence.Range('SFT21', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT21') <> 103 then
            Error('a number was undone');
    end;
}

// Many Runs: three runs in the failed test, around the draws.
codeunit 50132 "SFT Many Runs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        Codeunit.Run(Codeunit::"SFT Writes");
        if NumberSequence.Range('SFT22', 3) = 0 then;
        Codeunit.Run(Codeunit::"SFT Writes");
        Codeunit.Run(Codeunit::"SFT Writes");
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT22') <> 103 then
            Error('a number was undone');
    end;
}

// Mixed Steps: a row, runs, trapped errors, reports and a Commit() in the failed test.
codeunit 50133 "SFT Mixed Steps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
        Codeunit.Run(Codeunit::"SFT Writes");
        asserterror Error('trapped');
        if NumberSequence.Range('SFT23', 3) = 0 then;
        Commit();
        Report.Run(Report::"SFT Commits", false);
        asserterror Error('trapped');
        Codeunit.Run(Codeunit::"SFT Writes");
        Report.Run(Report::"SFT Commits", false);
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT23') <> 103 then
            Error('a number was undone');
    end;
}

// Failed Run Commits: a guarded run that commits and fails, in the failed test.
codeunit 50134 "SFT Failed Run Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT24', 3) = 0 then;
        Commit();
        if Codeunit.Run(Codeunit::"SFT Commits And Fails") then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT24') <> 103 then
            Error('a number was undone');
    end;
}

// Steps Between: a failed test with a run and a report between the draws and the read.
codeunit 50135 "SFT Steps Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT25', 3) = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        Codeunit.Run(Codeunit::"SFT Writes");
        Report.Run(Report::"SFT Commits", false);
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT25') <> 103 then
            Error('a number was undone');
    end;
}

// Report Deep: a run in a report starts the report that commits.
codeunit 50136 "SFT Report Deep"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT26', 3) = 0 then;
        Report.Run(Report::"SFT Runs Report", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT26') <> 103 then
            Error('a number was undone');
    end;
}

// Report Modal Inside: a report starts the report that commits by RunModal.
codeunit 50137 "SFT Report Modal Inside"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT27', 3) = 0 then;
        Report.Run(Report::"SFT Modal In Report", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT27') <> 103 then
            Error('a number was undone');
    end;
}

// Trap In Run: a run traps an error.
codeunit 50138 "SFT Trap In Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT28', 3) = 0 then;
        Codeunit.Run(Codeunit::"SFT Traps");
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT28') <> 103 then
            Error('a number was undone');
    end;
}

// Rollback Between: a row under AutoRollback between the draws and the read.
codeunit 50139 "SFT Rollback Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT29', 3) = 0 then;
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B_Second()
    var
        Row: Record "SFT Row";
    begin
        Row.Insert();
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT29') <> 103 then
            Error('a number was undone');
    end;
}

// Idle Rollback Between: an empty test under AutoRollback between the draws and the read.
codeunit 50140 "SFT Idle Rollback Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT30', 3) = 0 then;
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B_Second()
    begin
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT30') <> 103 then
            Error('a number was undone');
    end;
}

// Run Idle Rollback: the same after a run beside the draws: as on main, without a new mark.
codeunit 50141 "SFT Run Idle Rollback"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT31', 3) = 0 then;
        Codeunit.Run(Codeunit::"SFT Writes");
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure B_Second()
    begin
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT31') <> 103 then
            Error('a number was undone');
    end;
}

// Quiet Report Between: a report that does nothing between the draws and the read.
codeunit 50142 "SFT Quiet Report Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT32', 3) = 0 then;
    end;

    [Test]
    procedure B_Second()
    begin
        Report.Run(Report::"SFT Quiet", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT32') <> 103 then
            Error('a number was undone');
    end;
}

// Run Quiet Report: the same after a run beside the draws: as on main, without a new mark.
codeunit 50143 "SFT Run Quiet Report"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_First()
    begin
        if NumberSequence.Range('SFT33', 3) = 0 then;
        Codeunit.Run(Codeunit::"SFT Writes");
    end;

    [Test]
    procedure B_Second()
    begin
        Report.Run(Report::"SFT Quiet", false);
    end;

    [Test]
    procedure Z_Reads()
    begin
        if NumberSequence.Current('SFT33') <> 103 then
            Error('a number was undone');
    end;
}

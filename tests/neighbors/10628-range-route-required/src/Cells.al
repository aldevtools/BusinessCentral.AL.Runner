// The shapes of tests/neighbors/10628-range-and-commit on another route (--isolation required, the test codeunits with RequiredTestIsolation = Function): nothing differs from main on
// any version. "--isolation test" alone reads them by runner_rollback.rs `statements_kept`.
codeunit 55740 "RR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'RR Range|RR Commit Range|RR Range Commit|RR Commits Nexts|RR Range Guarded Run|RR Range Update Report|RR Range Page'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}

codeunit 55741 "RR Quiet Run"
{
    trigger OnRun()
    begin
    end;
}

report 55742 "RR Update Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Update;
}

page 55743 "RR Quiet Page"
{
    PageType = Card;
    ApplicationArea = All;
    Editable = false;
}

codeunit 55744 "RR Range"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RR Range', 3) = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Range') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Range'));
        if NumberSequence.Next('RR Range') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Range') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Range'));
    end;
}

codeunit 55745 "RR Commit Range"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Range('RR Commit Range', 3) = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Commit Range') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Commit Range'));
        if NumberSequence.Next('RR Commit Range') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Commit Range') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Commit Range'));
    end;
}

codeunit 55746 "RR Range Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RR Range Commit', 3) = 0 then;
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Range Commit') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Range Commit'));
        if NumberSequence.Next('RR Range Commit') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Range Commit') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Range Commit'));
    end;
}

codeunit 55747 "RR Commits Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Next('RR Commits Nexts') = 0 then;
        Commit();
        if NumberSequence.Next('RR Commits Nexts') = 0 then;
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Commits Nexts') <> 102 then
            Error('expected 102, got %1', NumberSequence.Current('RR Commits Nexts'));
        if NumberSequence.Next('RR Commits Nexts') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Commits Nexts') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Commits Nexts'));
    end;
}

codeunit 55748 "RR Range Guarded Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RR Range Guarded Run', 3) = 0 then;
        if not Codeunit.Run(Codeunit::"RR Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Range Guarded Run') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Range Guarded Run'));
        if NumberSequence.Next('RR Range Guarded Run') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Range Guarded Run') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Range Guarded Run'));
    end;
}

codeunit 55749 "RR Range Update Report"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RR Range Update Report', 3) = 0 then;
        Report.Run(Report::"RR Update Report", false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Range Update Report') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Range Update Report'));
        if NumberSequence.Next('RR Range Update Report') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Range Update Report') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Range Update Report'));
    end;
}

codeunit 55750 "RR Range Page"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    var
        QuietPage: TestPage "RR Quiet Page";
    begin
        if NumberSequence.Range('RR Range Page', 3) = 0 then;
        QuietPage.OpenView();
        QuietPage.Close();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RR Range Page') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RR Range Page'));
        if NumberSequence.Next('RR Range Page') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RR Range Page') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RR Range Page'));
    end;
}

// The shapes of tests/neighbors/10628-range-and-commit on another route (no --isolation option): nothing differs from main on
// any version. "--isolation test" alone reads them by runner_rollback.rs `statements_kept`.
codeunit 55720 "RD Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'RD Range|RD Commit Range|RD Range Commit|RD Commits Nexts|RD Range Guarded Run|RD Range Update Report|RD Range Page'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}

codeunit 55721 "RD Quiet Run"
{
    trigger OnRun()
    begin
    end;
}

report 55722 "RD Update Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Update;
}

page 55723 "RD Quiet Page"
{
    PageType = Card;
    ApplicationArea = All;
    Editable = false;
}

codeunit 55724 "RD Range"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RD Range', 3) = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Range') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Range'));
        if NumberSequence.Next('RD Range') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Range') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Range'));
    end;
}

codeunit 55725 "RD Commit Range"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Range('RD Commit Range', 3) = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Commit Range') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Commit Range'));
        if NumberSequence.Next('RD Commit Range') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Commit Range') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Commit Range'));
    end;
}

codeunit 55726 "RD Range Commit"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RD Range Commit', 3) = 0 then;
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Range Commit') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Range Commit'));
        if NumberSequence.Next('RD Range Commit') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Range Commit') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Range Commit'));
    end;
}

codeunit 55727 "RD Commits Nexts"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Next('RD Commits Nexts') = 0 then;
        Commit();
        if NumberSequence.Next('RD Commits Nexts') = 0 then;
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Commits Nexts') <> 102 then
            Error('expected 102, got %1', NumberSequence.Current('RD Commits Nexts'));
        if NumberSequence.Next('RD Commits Nexts') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Commits Nexts') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Commits Nexts'));
    end;
}

codeunit 55728 "RD Range Guarded Run"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RD Range Guarded Run', 3) = 0 then;
        if not Codeunit.Run(Codeunit::"RD Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Range Guarded Run') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Range Guarded Run'));
        if NumberSequence.Next('RD Range Guarded Run') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Range Guarded Run') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Range Guarded Run'));
    end;
}

codeunit 55729 "RD Range Update Report"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('RD Range Update Report', 3) = 0 then;
        Report.Run(Report::"RD Update Report", false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Range Update Report') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Range Update Report'));
        if NumberSequence.Next('RD Range Update Report') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Range Update Report') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Range Update Report'));
    end;
}

codeunit 55730 "RD Range Page"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    var
        QuietPage: TestPage "RD Quiet Page";
    begin
        if NumberSequence.Range('RD Range Page', 3) = 0 then;
        QuietPage.OpenView();
        QuietPage.Close();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if NumberSequence.Current('RD Range Page') <> 103 then
            Error('expected 103, got %1', NumberSequence.Current('RD Range Page'));
        if NumberSequence.Next('RD Range Page') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('RD Range Page') <> 104 then
            Error('expected 104, got %1', NumberSequence.Current('RD Range Page'));
    end;
}

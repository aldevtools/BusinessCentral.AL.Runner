table 53420 "IS R1 Flagged"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53421 "IS R1 Constant"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53422 "IS R1 Login Row"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53423 "IS R1 Login Shared"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Code[30]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53424 "IS R1 Own Open Row"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53425 "IS R1 Companies Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Flagged: Record "IS R1 Flagged";
        Constant: Record "IS R1 Constant";
        F: Codeunit "IS R1 Flag";
    begin
        Flagged.K := 'NOT SET';
        if F.IsSet() then
            Flagged.K := 'SET';
        Flagged.Insert();
        Constant.K := 'X';
        Constant.Insert();
    end;
}

codeunit 53426 "IS R1 Own Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        LoginRow: Record "IS R1 Login Row";
        Shared: Record "IS R1 Login Shared";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        LoginRow.K := 'L';
        if LoginRow.Insert() then;
        Shared.K := CopyStr(CompanyName(), 1, MaxStrLen(Shared.K));
        if Shared.Insert() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Row: Record "IS R1 Own Open Row";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Row.K := 'O';
        if Row.Insert() then;
    end;
}

table 53428 "IS R1 Constant Alone"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53429 "IS R1 Constant Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Constant: Record "IS R1 Constant Alone";
    begin
        Constant.K := 'X';
        Constant.Insert();
    end;
}

table 53430 "IS R1 After Exit"
{
    fields
    {
        field(1; K; Code[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53431 "IS R1 Exit Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "IS R1 After Exit";
        F: Codeunit "IS R1 Flag";
    begin
        if F.IsSet() then
            exit;
        Row.K := 'X';
        Row.Insert();
    end;
}

codeunit 53427 "IS R1 Companies Tests"
{
    Subtype = Test;

    // The install code wrote the row from a SingleInstance flag the dependency subscriber sets: refused in the other company.
    [Test]
    procedure OtherCompany_InstallRow_FromDependencySubscribersSingleInstance()
    var
        Flagged: Record "IS R1 Flagged";
    begin
        Flagged.ChangeCompany('IS R1 Other Co');
        Flagged.Get('SET');
    end;

    // A constant row written by install code that also reads the dependency's SingleInstance flag: the flag decides
    // neither whether nor what it writes, so BC writes it in each company (record/BfInstallTests.al:125-140), main's answer.
    [Test]
    procedure OtherCompany_ConstantRow_SameRoutineReadsFlag()
    var
        Constant: Record "IS R1 Constant";
    begin
        Constant.ChangeCompany('IS R1 Other Co');
        Constant.Get('X');
    end;

    // The app's own OnAfterLogin subscriber, raised by System Application in each company of the install session
    // (corpus PR 1589, IsInstallSessionTests.al:65): refused in the other company.
    [Test]
    procedure OtherCompany_OwnLoginSubscriberRow()
    var
        LoginRow: Record "IS R1 Login Row";
    begin
        LoginRow.ChangeCompany('IS R1 Other Co');
        LoginRow.Get('L');
    end;

    // The same subscriber's row in a table not per company, read from the session company: main's answer (follow-up).
    [Test]
    procedure SessionCompany_OwnLoginSubscriberSharedRow()
    var
        Shared: Record "IS R1 Login Shared";
    begin
        Shared.Get('CRONUS International Ltd.');
    end;

    // The app's own Company Triggers subscriber runs in the other company too: main's answer.
    [Test]
    procedure OtherCompany_OwnCompanyOpenSubscriberRow()
    var
        Row: Record "IS R1 Own Open Row";
    begin
        Row.ChangeCompany('IS R1 Other Co');
        Row.Get('O');
    end;

    // A constant row of install code that reaches no dependency subscriber: BC writes it in each company
    // (record/BfInstallTests.al:125-140), main's answer.
    [Test]
    procedure OtherCompany_ConstantInstallRow()
    var
        Constant: Record "IS R1 Constant Alone";
    begin
        Constant.ChangeCompany('IS R1 Other Co');
        Constant.Get('X');
    end;

    // A constant row after `if F.IsSet() then exit;`: the flag decides whether it is written, refused in the other company.
    [Test]
    procedure OtherCompany_RowUnderFlagBranch()
    var
        Row: Record "IS R1 After Exit";
    begin
        Row.ChangeCompany('IS R1 Other Co');
        if Row.Get('X') then
            Error('the row exists in the other company');
    end;
}

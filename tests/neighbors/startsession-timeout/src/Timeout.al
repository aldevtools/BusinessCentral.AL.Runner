// Neighbors of al-runner issue 12843: StartSession with a Timeout. The shapes the cells of corpus PR 3254 do not have.
table 50100 "NB STO Setup"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Kind; Code[20]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50101 "NB STO Row"
{
    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Info; Text[250]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// What the setup row asks for, in the codeunit of the started session.
codeunit 50102 "NB STO Worker"
{
    trigger OnRun()
    var
        Setup: Record "NB STO Setup";
        R: Record "NB STO Row";
        Id: Integer;
        Zero: Integer;
        LabelErr: Label 'label error';
    begin
        R.PK := 'RUN';
        R.Insert();
        if not Setup.Get('A') then
            exit;
        case Setup.Kind of
            'SLEEP':
                Sleep(50);
            'LABEL':
                Error(LabelErr);
            'ARGS':
                Error('error %1', 1);
            'DIVIDE':
                R.Info := Format(1 / Zero);
            'GET':
                R.Get('NONE');
            'TESTFIELD':
                R.TestField(Info);
            'COMMITTED':
                begin
                    Commit();
                    R.PK := 'AFTER';
                    R.Insert();
                    Error('plain error');
                end;
            'CHAIN':
                StartSession(Id, Codeunit::"NB STO Leaf", 60000);
            'CHAIN PLAIN':
                StartSession(Id, Codeunit::"NB STO Leaf");
        end;
    end;
}

codeunit 50103 "NB STO Worker Rec"
{
    TableNo = "NB STO Row";

    trigger OnRun()
    var
        R: Record "NB STO Row";
    begin
        R.PK := 'RUN';
        if Rec.FindSet() then
            repeat
                R.Info += Rec.PK + ' ';
            until Rec.Next() = 0;
        R.Insert();
    end;
}

codeunit 50104 "NB STO Leaf"
{
    trigger OnRun()
    var
        R: Record "NB STO Row";
    begin
        R.PK := 'LEAF';
        R.Insert();
    end;
}

codeunit 50105 "NB STO Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Setup: Record "NB STO Setup";
        R: Record "NB STO Row";
        Id: Integer;
        Kind: Code[20];
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if not Setup.Get('A') then
            exit;
        Kind := Setup.Kind;
        if not (Kind in ['OPEN ERROR', 'OPEN FIRST', 'OPEN LAST']) then
            exit;
        if Kind = 'OPEN ERROR' then
            Error('open error');
        // One start only: the next session finds no setup row.
        Setup.Delete();
        Commit();
        case Kind of
            'OPEN FIRST':
                if StartSession(Id, Codeunit::"NB STO Leaf", 60000) then;
            'OPEN LAST':
                if StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), R, 60000) then;
        end;
    end;
}

// What StartSession answers in an install codeunit, kept for a test to read.
codeunit 50106 "NB STO Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        R: Record "NB STO Row";
        I: Record "NB STO Installed";
        Id: Integer;
    begin
        I.PK := 'FIRST';
        I.Ok := StartSession(Id, Codeunit::"NB STO Leaf", 60000);
        I.Insert();
        I.PK := 'LAST';
        I.Ok := StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), R, 60000);
        I.Insert();
        I.PK := 'ZERO';
        I.Ok := StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), R, 0);
        I.Insert();
    end;
}

table 50107 "NB STO Installed"
{
    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Ok; Boolean) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50108 "NB STO Starter"
{
    trigger OnRun()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"NB STO Worker", 60000);
    end;
}

codeunit 50110 "NB STO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Arm(Kind: Code[20])
    var
        Setup: Record "NB STO Setup";
        R: Record "NB STO Row";
    begin
        Setup.DeleteAll();
        R.DeleteAll();
        Setup.PK := 'A';
        Setup.Kind := Kind;
        Setup.Insert();
        Commit();
    end;

    // The rows the session left. The next test clears them.
    local procedure Expect(Call: Text; Rows: Text)
    var
        R: Record "NB STO Row";
        Found: Text;
    begin
        if R.FindSet() then
            repeat
                Found += R.PK + '/' + R.Info + ';';
            until R.Next() = 0;
        if Call + '|' + Found <> Rows then
            Error('expected <%1> but got <%2>', Rows, Call + '|' + Found);
    end;

    local procedure StartFirst(Kind: Code[20]; Timeout: Duration; Rows: Text)
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm(Kind);
        Ok := StartSession(Id, Codeunit::"NB STO Worker", Timeout);
        Expect(Format(Ok), Rows);
    end;

    local procedure StartLast(Kind: Code[20]; Timeout: Duration; Rows: Text)
    var
        R: Record "NB STO Row";
        Id: Integer;
        Ok: Boolean;
    begin
        Arm(Kind);
        Ok := StartSession(Id, Codeunit::"NB STO Worker", CompanyName(), R, Timeout);
        Expect(Format(Ok), Rows);
    end;

    [Test]
    procedure NoTimeout_NumberIsNoCompany()
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        Ok := StartSession(Id, Codeunit::"NB STO Worker", CompanyName());
        Expect(Format(Ok), 'Yes|RUN/;');
    end;

    [Test]
    procedure First_Duration()
    begin
        StartFirst('', 60000, 'Yes|RUN/;');
    end;

    [Test]
    procedure Last_Duration()
    begin
        StartLast('', 60000, 'Yes|RUN/;');
    end;

    [Test]
    procedure First_ExpressionOfIntegers()
    var
        Id: Integer;
        Minutes: Integer;
        Ok: Boolean;
    begin
        Arm('');
        Minutes := 2;
        Ok := StartSession(Id, Codeunit::"NB STO Worker", Minutes * 60 * 1000);
        Expect(Format(Ok), 'Yes|RUN/;');
    end;

    [Test]
    procedure First_Sleeps()
    begin
        StartFirst('SLEEP', 60000, 'Yes|RUN/;');
    end;

    [Test]
    procedure First_SleepsPastTimeout()
    begin
        StartFirst('SLEEP', 10, 'Yes|');
    end;

    [Test]
    procedure First_SleepsZeroTimeout()
    begin
        StartFirst('SLEEP', 0, 'Yes|RUN/;');
    end;

    [Test]
    procedure Last_SleepsNegativeTimeout()
    begin
        StartLast('SLEEP', -1, 'Yes|RUN/;');
    end;

    [Test]
    procedure First_ErrorLabel()
    begin
        StartFirst('LABEL', 60000, 'Yes|');
    end;

    [Test]
    procedure First_ErrorWithArgument()
    begin
        StartFirst('ARGS', 60000, 'Yes|');
    end;

    [Test]
    procedure First_ErrorDivide()
    begin
        StartFirst('DIVIDE', 60000, 'Yes|');
    end;

    [Test]
    procedure Last_ErrorGet()
    begin
        StartLast('GET', 60000, 'Yes|');
    end;

    [Test]
    procedure Last_ErrorTestField()
    begin
        StartLast('TESTFIELD', 60000, 'Yes|');
    end;

    [Test]
    procedure First_ErrorAfterCommit()
    begin
        StartFirst('COMMITTED', 60000, 'Yes|RUN/;');
    end;

    [Test]
    procedure Last_ErrorAfterCommit()
    begin
        StartLast('COMMITTED', 60000, 'Yes|RUN/;');
    end;

    [Test]
    procedure First_ErrorAfterCommit_ZeroTimeout()
    begin
        StartFirst('COMMITTED', 0, 'Yes|RUN/;');
    end;

    [Test]
    procedure NoTimeout_CodeunitStartsWithTimeout()
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('CHAIN');
        Ok := StartSession(Id, Codeunit::"NB STO Worker");
        Expect(Format(Ok), 'Yes|LEAF/;RUN/;');
    end;

    [Test]
    procedure First_CodeunitStartsWithoutTimeout()
    begin
        StartFirst('CHAIN PLAIN', 60000, 'Yes|LEAF/;RUN/;');
    end;

    [Test]
    procedure NoTimeout_OpenSubscriberStartsFirst()
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('OPEN FIRST');
        Ok := StartSession(Id, Codeunit::"NB STO Worker");
        Expect(Format(Ok), 'Yes|LEAF/;RUN/;');
    end;

    [Test]
    procedure NoTimeout_OpenSubscriberStartsLast()
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('OPEN LAST');
        Ok := StartSession(Id, Codeunit::"NB STO Worker");
        Expect(Format(Ok), 'Yes|RUN/;');
    end;

    [Test]
    procedure OpenError_ZeroTimeout()
    begin
        StartFirst('OPEN ERROR', 0, 'No|');
    end;

    [Test]
    procedure OpenError_StatementAsserterror()
    var
        Id: Integer;
    begin
        Arm('OPEN ERROR');
        // The last error from before the call stays (corpus-pr2924:"LT SIE Tests"/OnCompanyOpen_Error_AssertError).
        asserterror Error('earlier error');
        asserterror StartSession(Id, Codeunit::"NB STO Worker", 60000);
        Expect(GetLastErrorText(), 'earlier error|');
    end;

    [Test]
    procedure OpenError_StatementInCodeunitRun()
    begin
        Arm('OPEN ERROR');
        Expect(Format(Codeunit.Run(Codeunit::"NB STO Starter")), 'No|');
    end;

    [Test]
    procedure First_UncommittedWrite()
    var
        R: Record "NB STO Row";
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        R.PK := 'OPEN';
        R.Insert();
        Ok := StartSession(Id, Codeunit::"NB STO Worker", 60000);
        Expect(Format(Ok), 'Yes|OPEN/;RUN/;');
    end;

    [Test]
    procedure First_TemporaryRecord()
    var
        Temp: Record "NB STO Row" temporary;
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        Temp.PK := 'T1';
        Temp.Insert();
        Ok := StartSession(Id, Codeunit::"NB STO Worker Rec", 60000, CompanyName(), Temp);
        Expect(Format(Ok), 'Yes|RUN/T1 ;');
    end;

    [Test]
    procedure Last_TemporaryRecord()
    var
        Temp: Record "NB STO Row" temporary;
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        Temp.PK := 'T1';
        Temp.Insert();
        Ok := StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), Temp, 60000);
        Expect(Format(Ok), 'Yes|RUN/T1 ;');
    end;

    [Test]
    procedure First_FilteredRecord()
    var
        R: Record "NB STO Row";
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        R.PK := 'A';
        R.Insert();
        R.PK := 'B';
        R.Insert();
        Commit();
        R.SetRange(PK, 'B');
        Ok := StartSession(Id, Codeunit::"NB STO Worker Rec", 60000, CompanyName(), R);
        Expect(Format(Ok), 'Yes|A/;B/;RUN/B ;');
    end;

    [Test]
    procedure First_OtherCompany()
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm('');
        Ok := StartSession(Id, Codeunit::"NB STO Worker", 60000, 'No Such Company');
        Expect(Format(Ok), 'No|');
    end;

    [Test]
    procedure Install_Answers()
    var
        I: Record "NB STO Installed";
        Found: Text;
    begin
        if I.FindSet() then
            repeat
                Found += I.PK + Format(I.Ok) + ' ';
            until I.Next() = 0;
        if Found <> 'FIRSTNo LASTNo ZERONo ' then
            Error('got %1', Found);
    end;
}

codeunit 50111 "NB STO Isolated Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure First_Isolated()
    var
        Id: Integer;
    begin
        asserterror StartSession(Id, Codeunit::"NB STO Leaf", 60000);
        if GetLastErrorCode() <> 'TestStartSessionNotAllowed' then
            Error('got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Last_Isolated()
    var
        R: Record "NB STO Row";
        Id: Integer;
    begin
        asserterror StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), R, 60000);
        if GetLastErrorCode() <> 'TestStartSessionNotAllowed' then
            Error('got %1', GetLastErrorCode());
    end;
}

// A Timeout of another number type: main's answer stays, no cell has one.
codeunit 50112 "NB STO Type Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure First_Decimal()
    var
        Id: Integer;
        T: Decimal;
    begin
        T := 60000;
        if not StartSession(Id, Codeunit::"NB STO Leaf", T) then
            Error('no session');
    end;

    [Test]
    procedure Last_Decimal()
    var
        R: Record "NB STO Row";
        Id: Integer;
        T: Decimal;
    begin
        T := 60000;
        if not StartSession(Id, Codeunit::"NB STO Worker Rec", CompanyName(), R, T) then
            Error('no session');
    end;

    [Test]
    procedure First_Byte()
    var
        Id: Integer;
        T: Byte;
    begin
        T := 200;
        if not StartSession(Id, Codeunit::"NB STO Leaf", T) then
            Error('no session');
    end;

    [Test]
    procedure First_Variant()
    var
        Id: Integer;
        T: Variant;
        D: Duration;
    begin
        D := 60000;
        T := D;
        if not StartSession(Id, Codeunit::"NB STO Leaf", T) then
            Error('no session');
    end;

    [Test]
    procedure First_VariantCompany()
    var
        Id: Integer;
        C: Variant;
    begin
        C := CompanyName();
        if not StartSession(Id, Codeunit::"NB STO Leaf", C) then
            Error('no session');
    end;
}

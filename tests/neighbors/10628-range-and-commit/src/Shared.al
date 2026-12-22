// Neighbors of runner_rollback.rs `statements_kept` (assumption runner-function-range-commit, corpus PRs 2260 and 2286): what
// later tests read from a number sequence after a test of draws and Commit() statements. The install codeunit makes every sequence
// and draws once. "F" at the end of a name: of every company (CompanySpecific false); "C": of the company.
// `Steps` runs the steps of a test: N Next; R<n> Range(n); T<n> Range(n) in a TryFunction; X a Range(0) trapped by a TryFunction;
// A a Range(0) trapped by asserterror; L, J, M, Q a TryFunction that fails with no draw, K one whose Commit() under
// CommitBehavior Error fails (FailedTry.al); C Commit(); W a row; w a row keyed by the sequence's name; G a guarded run; U an unguarded run; E an isolated event; O a report;
// I an XMLport import; P a TestPage; S Restart; D Delete and Insert; V a read; F a guarded run that fails; H a guarded run of a
// codeunit without an OnRun; Y a run in a TryFunction; Z an Error; B a session start; g a guarded run with a record;
// f an unguarded run that fails; e, t, q, z an Error, a TestField, a Get and a division by zero, each trapped by asserterror; n an
// asserterror inside another; y an asserterror inside a TryFunction.
codeunit 55600 "RC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'Range F|Range C|Range One C|Range Thousand C|Range Commit F|Range Commit C|Commit Range Commit F|Commit Range Commit C|Range Commit Range F|Range Commit Range C|Two Ranges C|Commits Nexts Trap C|Commits Nexts Failed Run C|Range Next C|Next Range F|Next Range C|Try Range F|Try Range Commit F|Two Commits Next F|Next Commit Next C|Commits Around F|Five Commits C|Range Row F|Range Row C|Mixed F|Mixed C|Long Mix C|Second Range F|Second Range C|Second Commit Range C|Second Commit Next F|Second Commit Next C|Second Mix F|Second Mix C|Third Range C|Read Before Range F|Read Before Range C|Read Before Next F|Read Before Next C|Row Before Range C|Row Before Commit Next F|Row Before Commit Next C|Row Commit Before F|Row Commit Before C|Commit Before Range C|Two Before C|Chain Ranges C|Chain Commit Nexts F|Chain Suite C|Chain Range Then Next F|Chain Next Then Range C|Life Range F|Life Next F|Life Next C|Life Next Commit F|Range Guarded Run C|Range Run C|Range Event C|Range Report C|Range Import C|Range Page C|Range Restart C|Range Insert C|Range Zero C|Guarded Run Range C|Run Range F|Zero Range C|Zero Error Range C|Commit Next Run C|Run Before Range C|Zero Before Range C|Zero Error Before C|Failed C|No Transaction C|Auto Rollback C|Run Between C|OnRun Next C|OnRun Commit C|OnRun Row C|OnRun Run C|Try Error C|Try Error F|Try Error Commits F|Try Argument C|Try Insert C|Try Insert Commits F|Try Get C|Try Get Commits F|Try Error Before C|Next Try Error C|Row Run Before C|Row Run Before F|Two Runs Before F|Chain Row Runs C|Range Row Run F|Drawing Run C|Drawing Run F|Chain Drawing Runs C|Chain Drawing Runs F|Draw Then Run C|Run Then Draw F|Two Drawing Runs C|Nested Guarded C|Nested Guarded F|Failed Run Before C|Range Failed Run C|Failed Drawing Run C|Nested Failed Run C|Run Page C|Run Restart C|OnRun Unguarded C|Run In Try C|No Transaction Run C|Session Start C|No OnRun C|Trap Before C|Trap Before F|Trap After C|Trap After F|Trap Between F|Trap Between C|Trapped Draws C|Trapped Draws F|Trapped Run F|Trapped Run C|Trapped Run First C|Failed Run C|Failed Run F|Trap Test Before C|Trap Test Before F|Chain Traps C|Chain Traps F|Trap TestField C|Trap Get F|Trap Zero Divide C|Failed Inner Run C|Trap Between Tests C|Zero In Trap C|Zero In Failed Run C|Nested Trap C|Trap In Run C|Trap In Try C|OnRun Trap C|No Transaction Trap C|Trap Then Failed C|Before Empty C|Before Empty Rollback C|Before Row C|Before Row Rollback C|Before Empty None C|Blocked Commit C|Blocked Commit Row C|Failed Between C|Range Record Run C|Trap Failed Between C|Trap Page Between C|Trap Read Between C|Trap Range Two C|Trap Two Ranges C|Trap Next First C|Trap Two Nexts C|Trap Traps Between C|Trap Runs Between C|Error Between C|Row Between C|Before Temp Rollback C|Before Read Rollback C'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1, Name.EndsWith('C'));
            if NumberSequence.Next(Name, Name.EndsWith('C')) = 0 then;
        end;
        // Increments.al: the same seed, the increments +1, -1, +10 and -10.
        InsertStepping('Step Up C', 1);
        InsertStepping('Step Down C', -1);
        InsertStepping('Step Up Ten C', 10);
        InsertStepping('Step Down Ten C', -10);
    end;

    local procedure InsertStepping(Name: Text; Increment: BigInteger)
    begin
        NumberSequence.Insert(Name, 100, Increment, true);
        if NumberSequence.Next(Name, true) = 0 then;
    end;
}

codeunit 55601 "RC Calls"
{
    var
        Base: BigInteger;

    procedure Steps(Name: Text; StepList: Text)
    var
        Step: Text;
    begin
        Base := Read(Name);
        foreach Step in StepList.Split(' ') do
            RunStep(Name, CopyStr(Step, 1, 1), CopyStr(Step, 2));
    end;

    procedure StepsTrapped(Name: Text; StepList: Text)
    var
        Before: BigInteger;
    begin
        Before := Read(Name);
        asserterror Steps(Name, StepList);
        Base := Before;
    end;

    procedure RunTrapped(Name: Text; StepList: Text)
    var
        StepsRun: Codeunit "RC Steps Run";
    begin
        Base := Read(Name);
        StepsRun.Prepare(Name, StepList);
        asserterror StepsRun.Run();
    end;

    procedure RunSteps(Name: Text; StepList: Text; Guarded: Boolean)
    var
        StepsRun: Codeunit "RC Steps Run";
    begin
        Base := Read(Name);
        StepsRun.Prepare(Name, StepList);
        if not Guarded then
            StepsRun.Run()
        else
            if not StepsRun.Run() then
                Error('the run failed: %1', GetLastErrorText());
    end;

    procedure RunFails(Name: Text; StepList: Text)
    var
        StepsRun: Codeunit "RC Steps Run";
    begin
        Base := Read(Name);
        StepsRun.Prepare(Name, StepList);
        if StepsRun.Run() then
            Error('the run did not fail');
    end;

    local procedure RunStep(Name: Text; Step: Text; Number: Text)
    var
        Row: Record "RC Row";
        QuietPage: TestPage "RC Quiet Page";
        HowMany: Integer;
        SessionNo: Integer;
    begin
        if Number <> '' then
            Evaluate(HowMany, Number);
        case Step of
            'N':
                TakeNext(Name);
            'R':
                TakeRange(Name, HowMany);
            'T':
                if not TryRange(Name, HowMany) then
                    Error('the Range failed');
            'X':
                if TryRange(Name, 0) then
                    Error('Range(0) gave no error');
            'A':
                asserterror TakeRange(Name, 0);
            'L':
                if TryError() then
                    Error('the TryFunction did not fail');
            'J':
                if TryInsertThenError() then
                    Error('the TryFunction did not fail');
            'M':
                if TryGet() then
                    Error('the TryFunction did not fail');
            'Q':
                if TryQuiet(Fails()) then
                    Error('the TryFunction did not fail');
            'K':
                if TryBlockedCommit() then
                    Error('the TryFunction did not fail');
            'C':
                Commit();
            'W':
                begin
                    Row.Code := Format(Row.Count() + 1);
                    Row.Insert();
                end;
            'w':
                begin
                    Row.Code := CopyStr(Name, 1, MaxStrLen(Row.Code));
                    Row.Insert();
                end;
            'G':
                if not Codeunit.Run(Codeunit::"RC Quiet Run") then
                    Error('the run failed');
            'U':
                Codeunit.Run(Codeunit::"RC Quiet Run");
            'g':
                begin
                    Row.Code := Format(Row.Count() + 1);
                    if not Codeunit.Run(Codeunit::"RC Row Run", Row) then
                        Error('the run failed');
                end;
            'E':
                OnQuiet();
            'O':
                Report.Run(Report::"RC Quiet Report", false);
            'I':
                Import();
            'P':
                begin
                    QuietPage.OpenView();
                    QuietPage.Close();
                end;
            'S':
                NumberSequence.Restart(Name, 500, OfCompany(Name));
            'D':
                begin
                    NumberSequence.Delete(Name, OfCompany(Name));
                    NumberSequence.Insert(Name, 500, 1, OfCompany(Name));
                end;
            'V':
                Read(Name);
            'F':
                if Codeunit.Run(Codeunit::"RC Failing Run") then
                    Error('the run did not fail');
            'B':
                StartSession(SessionNo, Codeunit::"RC Quiet Run");
            'H':
                if not Codeunit.Run(Codeunit::"RC No OnRun") then
                    Error('the run failed');
            'Y':
                if not TryRun() then
                    Error('the TryFunction failed');
            'Z':
                Error('on purpose');
            'f':
                Codeunit.Run(Codeunit::"RC Failing Run");
            'e':
                asserterror Error('on purpose');
            't':
                asserterror Row.TestField("Code");
            'q':
                asserterror Row.Get('NO ROW');
            'z':
                asserterror HowMany := 1 div HowMany;
            'n':
                asserterror TrapThenError();
            'y':
                if not TryTrap() then
                    Error('the TryFunction failed');
        end;
    end;

    procedure Read(Name: Text): BigInteger
    begin
        exit(NumberSequence.Current(Name, OfCompany(Name)));
    end;

    procedure TakeNext(Name: Text)
    begin
        if NumberSequence.Next(Name, OfCompany(Name)) = 0 then;
    end;

    local procedure TakeRange(Name: Text; HowMany: Integer)
    begin
        if NumberSequence.Range(Name, HowMany, OfCompany(Name)) = 0 then;
    end;

    [TryFunction]
    local procedure TryRange(Name: Text; HowMany: Integer)
    begin
        TakeRange(Name, HowMany);
    end;

    [TryFunction]
    local procedure TryError()
    begin
        Error('on purpose');
    end;

    [TryFunction]
    local procedure TryInsertThenError()
    var
        TempRow: Record "RC Row" temporary;
    begin
        TempRow.Insert();
        Error('on purpose');
    end;

    [TryFunction]
    local procedure TryGet()
    var
        Row: Record "RC Row";
    begin
        Row.Get('NO ROW');
    end;

    [TryFunction]
    local procedure TryQuiet(Number: Integer)
    begin
    end;

    [TryFunction]
    local procedure TryRun()
    begin
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [TryFunction]
    local procedure TryTrap()
    begin
        asserterror Error('on purpose');
    end;

    local procedure TrapThenError()
    begin
        asserterror Error('on purpose');
        Error('on purpose');
    end;

    [TryFunction]
    local procedure TryBlockedCommit()
    begin
        BlockedCommit();
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure BlockedCommit()
    begin
        Commit();
    end;

    procedure Rows(Name: Text): Integer
    var
        Row: Record "RC Row";
    begin
        Row.SetRange(Code, CopyStr(Name, 1, MaxStrLen(Row.Code)));
        exit(Row.Count());
    end;

    local procedure Fails(): Integer
    begin
        Error('on purpose');
    end;

    procedure Expect(Name: Text; Expected: BigInteger)
    begin
        if Read(Name) <> Base + Expected then
            Error('%1: expected Base+%2, got Base+%3', Name, Expected, Read(Name) - Base);
    end;

    local procedure Import()
    var
        Document: Record "RC Row" temporary;
        OutStr: OutStream;
        InStr: InStream;
    begin
        Document.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<Root><Item/></Root>');
        Document.Data.CreateInStream(InStr);
        Xmlport.Import(Xmlport::"RC Quiet XmlPort", InStr);
    end;

    local procedure OfCompany(Name: Text): Boolean
    begin
        exit(Name.EndsWith('C'));
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnQuiet()
    begin
    end;
}

codeunit 55602 "RC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RC Calls", 'OnQuiet', '', false, false)]
    local procedure Quiet()
    begin
    end;
}

codeunit 55603 "RC Quiet Run"
{
    trigger OnRun()
    begin
    end;
}

codeunit 55700 "RC Steps Run"
{
    var
        SequenceName: Text;
        StepList: Text;

    trigger OnRun()
    var
        Calls: Codeunit "RC Calls";
    begin
        Calls.Steps(SequenceName, StepList);
    end;

    procedure Prepare(NewName: Text; NewStepList: Text)
    begin
        SequenceName := NewName;
        StepList := NewStepList;
    end;
}

codeunit 55701 "RC Failing Run"
{
    trigger OnRun()
    begin
        Commit();
        Error('on purpose');
    end;
}

codeunit 55702 "RC No OnRun"
{
}

// A run that takes a record, as the J cells of corpus PR 2341: it reads the record and inserts it.
codeunit 55758 "RC Row Run"
{
    TableNo = "RC Row";

    trigger OnRun()
    begin
        if Rec.Code = '' then
            Error('no record');
        Rec.Insert();
    end;
}

report 55604 "RC Quiet Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

page 55605 "RC Quiet Page"
{
    PageType = Card;
    ApplicationArea = All;
    Editable = false;
}

xmlport 55606 "RC Quiet XmlPort"
{
    Direction = Both;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            textelement(Item)
            {
            }
        }
    }
}

table 55607 "RC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20])
        {
        }
        field(2; Data; Blob)
        {
        }
    }

    keys
    {
        key(PK; "Code")
        {
            Clustered = true;
        }
    }
}

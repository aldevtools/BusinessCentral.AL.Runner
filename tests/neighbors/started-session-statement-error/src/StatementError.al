// Al-runner issue 12200: the test's own StartSession statement when a subscriber of the new session's company open raises.
// Expected values: BC 28.5, standalone app, unless a test says otherwise.
table 50100 "NB SE Setup"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Ev; Code[10]) { }
        field(3; How; Code[10]) { }
        field(4; "Test Session"; Integer) { }
        field(5; Must; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50101 "NB SE Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[20]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50102 "NB SE Subs"
{
    local procedure Step(Ev: Code[10])
    var
        Setup: Record "NB SE Setup";
        R: Record "NB SE Row";
        Info: ErrorInfo;
        N: Integer;
    begin
        if not Setup.Get('A') then
            exit;
        if (Setup."Test Session" = SessionId()) or (Setup.Ev <> Ev) then
            exit;
        case Setup.How of
            'ERR':
                Error('plain subscriber error');
            'DIV':
                N := 1 div N;
            'GET':
                R.Get('NOPE');
            'TESTF':
                Setup.TestField(Must);
            'NL':
                Error('first\second');
            'EMPTY':
                Error('');
            'INFO':
                begin
                    Info.Message('info message');
                    Info.DetailedMessage('details');
                    Error(Info);
                end;
            'INS', 'COM':
                begin
                    R.PK := 'W';
                    R.Insert();
                    if Setup.How = 'COM' then
                        Commit();
                    Error('plain subscriber error');
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnInit()
    begin
        Step('INIT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    begin
        Step('OPEN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    begin
        Step('COMPL');
    end;
}

codeunit 50104 "NB SE Ran"
{
    trigger OnRun()
    var
        R: Record "NB SE Row";
    begin
        R.PK := 'RUN';
        R.Insert();
    end;
}

codeunit 50105 "NB SE Ran Rec"
{
    TableNo = "NB SE Row";

    trigger OnRun()
    var
        R: Record "NB SE Row";
    begin
        R.PK := 'RUN';
        R.Insert();
    end;
}

codeunit 50106 "NB SE Starts"
{
    trigger OnRun()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"NB SE Ran");
    end;
}

// Neighbor: the statement in the OnRun of a test codeunit. Not measured in BC: it raises nothing and the test runs, as on main.
codeunit 50108 "NB SE OnRun Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Setup: Record "NB SE Setup";
        Id: Integer;
    begin
        Setup.DeleteAll();
        Setup.PK := 'A';
        Setup.Ev := 'OPEN';
        Setup.How := 'ERR';
        Setup."Test Session" := SessionId();
        Setup.Insert();
        Commit();
        StartSession(Id, Codeunit::"NB SE Ran");
        Setup.DeleteAll();
        Commit();
    end;

    [Test]
    procedure Runs_After_Statement_In_OnRun()
    begin
    end;
}

codeunit 50110 "NB SE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Arm(Ev: Code[10]; How: Code[10])
    var
        Setup: Record "NB SE Setup";
        R: Record "NB SE Row";
    begin
        Setup.DeleteAll();
        R.DeleteAll();
        Setup.PK := 'A';
        Setup.Ev := Ev;
        Setup.How := How;
        Setup."Test Session" := SessionId();
        Setup.Insert();
        Commit();
        asserterror Error('earlier error');
    end;

    // What the call left: the last error up to the stack trace, and the rows. Takes the setup away again.
    local procedure Left(): Text
    var
        Setup: Record "NB SE Setup";
        R: Record "NB SE Row";
        Rows: Text;
        T: Text;
        C: Text;
    begin
        T := GetLastErrorText().Replace(CompanyName(), '<company>');
        C := GetLastErrorCode();
        if StrPos(T, '\\AL stack trace:\') > 0 then
            T := CopyStr(T, 1, StrPos(T, '\\AL stack trace:\') - 1);
        Sleep(1500);
        SelectLatestVersion();
        if R.FindSet() then
            repeat
                Rows += R.PK + ' ';
            until R.Next() = 0;
        Setup.DeleteAll();
        R.DeleteAll();
        Commit();
        exit(C + '|' + T + '|' + Rows);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Wrapped(Inner: Text): Text
    begin
        exit('DB:Ok|While opening company ''<company>'', the following error occurred: ''' + Inner + '''|');
    end;

    local procedure Plain(var Id: Integer)
    begin
        StartSession(Id, Codeunit::"NB SE Ran");
    end;

    local procedure Farther(var Id: Integer)
    begin
        Plain(Id);
    end;

    [TryFunction]
    local procedure TryPlain(var Id: Integer)
    begin
        StartSession(Id, Codeunit::"NB SE Ran");
    end;

    [TryFunction]
    local procedure TryFarther(var Id: Integer)
    begin
        Farther(Id);
    end;

    [TryFunction]
    local procedure TryCompany(var Id: Integer)
    begin
        StartSession(Id, Codeunit::"NB SE Ran", CompanyName());
    end;

    [TryFunction]
    local procedure TryRecord(var Id: Integer)
    var
        R: Record "NB SE Row";
    begin
        StartSession(Id, Codeunit::"NB SE Ran Rec", CompanyName(), R);
    end;

    [TryFunction]
    local procedure TryTimeout(var Id: Integer)
    begin
        StartSession(Id, Codeunit::"NB SE Ran", 60000);
    end;

    local procedure Try(Ev: Code[10]; How: Code[10]; Expected: Text)
    var
        Id: Integer;
        Ok: Boolean;
    begin
        Arm(Ev, How);
        Ok := TryPlain(Id);
        Check(Format(Ok) + ' ' + Format((Id > 0) and (Id <> SessionId())) + ' ' + Left(), 'No Yes ' + Expected);
    end;

    [Test]
    procedure Try_Open_Error()
    begin
        Try('OPEN', 'ERR', Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure Try_Init_Error()
    begin
        Try('INIT', 'ERR', Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure Try_Open_Division()
    begin
        Try('OPEN', 'DIV', Wrapped('Attempted to divide by zero.'));
    end;

    [Test]
    procedure Try_Init_Division()
    begin
        Try('INIT', 'DIV', Wrapped('Attempted to divide by zero.'));
    end;

    [Test]
    procedure Try_Open_Get()
    begin
        Try('OPEN', 'GET', Wrapped('The NB SE Row does not exist. Identification fields and values: PK=''NOPE'''));
    end;

    [Test]
    procedure Try_Open_TestField()
    begin
        Try('OPEN', 'TESTF', Wrapped('Must must have a value in NB SE Setup: PK=A. It cannot be zero or empty.'));
    end;

    [Test]
    procedure Try_Open_Backslash()
    begin
        Try('OPEN', 'NL', Wrapped('first\second'));
    end;

    [Test]
    procedure Try_Open_EmptyError()
    begin
        Try('OPEN', 'EMPTY', Wrapped('Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.'));
    end;

    [Test]
    procedure Try_Open_ErrorInfo()
    begin
        Try('OPEN', 'INFO', Wrapped('info message'));
    end;

    [Test]
    procedure Try_Open_AfterInsert()
    begin
        Try('OPEN', 'INS', Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure Try_Open_AfterCommit()
    begin
        Try('OPEN', 'COM', Wrapped('plain subscriber error') + 'W ');
    end;

    [Test]
    procedure Try_Init_AfterCommit()
    begin
        Try('INIT', 'COM', Wrapped('plain subscriber error') + 'W ');
    end;

    [Test]
    procedure Try_Company()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        Check(Format(TryCompany(Id)) + ' ' + Left(), 'No ' + Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure Try_Record()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        Check(Format(TryRecord(Id)) + ' ' + Left(), 'No ' + Wrapped('plain subscriber error'));
    end;

    // Two procedures between the statement and the TryFunction; BC measured with none (depth is no shape).
    [Test]
    procedure Try_TwoProceduresAway()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        Check(Format(TryFarther(Id)) + ' ' + Left(), 'No ' + Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure AssertError_Statement()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        asserterror StartSession(Id, Codeunit::"NB SE Ran");
        Check(Left(), 'Dialog|earlier error|');
    end;

    [Test]
    procedure AssertError_Statement_EmptyError()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'EMPTY');
        asserterror StartSession(Id, Codeunit::"NB SE Ran");
        Check(Left(), 'Dialog|earlier error|');
    end;

    [Test]
    procedure AssertError_Block()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        asserterror begin
            Id := 0;
            StartSession(Id, Codeunit::"NB SE Ran");
        end;
        Check(Left(), 'Dialog|earlier error|');
    end;

    [Test]
    procedure AssertError_Procedure()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        asserterror Plain(Id);
        Check(Left(), Wrapped('plain subscriber error'));
    end;

    [Test]
    procedure CodeunitRun()
    begin
        Arm('OPEN', 'ERR');
        Check(Format(Codeunit.Run(Codeunit::"NB SE Starts")) + ' ' + Left(), 'No ' + Wrapped('plain subscriber error'));
    end;

    // Neighbor: the function form answers false, as on main.
    [Test]
    procedure Function_Open_Error()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        Check(Format(StartSession(Id, Codeunit::"NB SE Ran")) + ' ' + Left(), 'No Dialog|earlier error|');
    end;

    // Neighbor: an error after the company is open is swallowed, as on main.
    [Test]
    procedure Statement_Completed_Error()
    var
        Id: Integer;
    begin
        Arm('COMPL', 'ERR');
        StartSession(Id, Codeunit::"NB SE Ran");
        Check(Left(), 'Dialog|earlier error|RUN ');
    end;

    // Neighbor: no subscriber raises, as on main.
    [Test]
    procedure Statement_NoError()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'NONE');
        StartSession(Id, Codeunit::"NB SE Ran");
        Check(Left(), 'Dialog|earlier error|RUN ');
    end;

    // Neighbor: the call stack and GetLastErrorText(true) of the caught error are not measured in BC. Both read the error from
    // before the call, as on main.
    [Test]
    procedure Unmeasured_Readers()
    var
        Id: Integer;
        Stack: Text;
        Same: Boolean;
    begin
        Arm('OPEN', 'ERR');
        Stack := GetLastErrorCallStack() + GetLastErrorText(true);
        if TryPlain(Id) then;
        Same := (Stack <> '') and (Stack = GetLastErrorCallStack() + GetLastErrorText(true));
        if Left() = '' then;
        Check(Format(Same), 'Yes');
    end;

    // Near the end: it fails in BC too, and under Disabled isolation a failed test leaves its rows.
    [Test]
    procedure Uncaught()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        StartSession(Id, Codeunit::"NB SE Ran");
    end;

    // Not run on main and head: the overload with an Integer Timeout. Last, because it marks every test after it.
    [Test]
    procedure Try_Timeout()
    var
        Id: Integer;
    begin
        Arm('OPEN', 'ERR');
        Check(Format(TryTimeout(Id)) + ' ' + Left(), 'No ' + Wrapped('plain subscriber error'));
    end;
}

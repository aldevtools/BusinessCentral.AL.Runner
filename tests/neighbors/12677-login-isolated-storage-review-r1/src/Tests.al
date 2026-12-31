table 81200 "LIR Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
}

page 81201 "LIR Card"
{
    SourceTable = "LIR Row";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

codeunit 81202 "LIR Reader Task"
{
    trigger OnRun()
    var
        Login: Codeunit "LIR Login";
        Result: Dictionary of [Text, Text];
    begin
        Result.Add('v', Login.ReadKey(DataScope::Module));
        Page.SetBackgroundTaskResult(Result);
    end;
}

codeunit 81203 "LIR Task"
{
    procedure Read(): Text
    var
        Row: Record "LIR Row";
        Card: TestPage "LIR Card";
        Args: Dictionary of [Text, Text];
        Result: Dictionary of [Text, Text];
    begin
        Row."Entry No." := 1;
        if Row.Insert() then;
        Card.OpenEdit();
        Result := Card.RunPageBackgroundTask(Codeunit::"LIR Reader Task", Args);
        exit(Result.Get('v'));
    end;

    procedure ExpectLock()
    var
        Value: Text;
    begin
        asserterror Value := Read();
        if GetLastErrorCode() <> 'NDBCS:LockTimeout' then
            Error('code %1 value %2 text %3', GetLastErrorCode(), Value, GetLastErrorText());
    end;
}

codeunit 81204 "LIR Task Same Value"
{
    Subtype = Test;

    [Test]
    procedure Test_Same1_Set()
    var
        Login: Codeunit "LIR Login";
    begin
        Login.SetKey('vLogin', DataScope::Module);
    end;

    [Test]
    procedure Test_Same2_TaskIsLocked()
    var
        Task: Codeunit "LIR Task";
    begin
        Task.ExpectLock();
    end;
}

codeunit 81205 "LIR Task Other Value"
{
    Subtype = Test;

    [Test]
    procedure Test_Other1_Set()
    var
        Login: Codeunit "LIR Login";
    begin
        Login.SetKey('vTest', DataScope::Module);
    end;

    [Test]
    procedure Test_Other2_TaskIsLocked()
    var
        Task: Codeunit "LIR Task";
    begin
        Task.ExpectLock();
    end;
}

codeunit 81206 "LIR Task Function Same"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure Test_FunctionSame1_Set()
    var
        Login: Codeunit "LIR Login";
    begin
        Login.SetKey('vLogin', DataScope::Module);
    end;

    [Test]
    procedure Test_FunctionSame2_TaskReadsLogin()
    var
        Task: Codeunit "LIR Task";
        Value: Text;
    begin
        Value := Task.Read();
        if Value <> 'vLogin' then
            Error('task read %1', Value);
    end;
}

codeunit 81207 "LIR Task Function Other"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure Test_FunctionOther1_Set()
    var
        Login: Codeunit "LIR Login";
    begin
        Login.SetKey('vTest', DataScope::Module);
    end;

    [Test]
    procedure Test_FunctionOther2_TaskReadsLogin()
    var
        Task: Codeunit "LIR Task";
        Value: Text;
    begin
        Value := Task.Read();
        if Value <> 'vLogin' then
            Error('task read %1', Value);
    end;
}

codeunit 81208 "LIR Scopes"
{
    Subtype = Test;

    [Test]
    procedure Test_Scopes1_DeleteEach()
    var
        Login: Codeunit "LIR Login";
    begin
        Delete(Login, DataScope::Module);
        Delete(Login, DataScope::Company);
        Delete(Login, DataScope::User);
        Delete(Login, DataScope::CompanyAndUser);
    end;

    [Test]
    procedure Test_Scopes2_SetEach()
    var
        Login: Codeunit "LIR Login";
    begin
        Set(Login, DataScope::Module);
        Set(Login, DataScope::Company);
        Set(Login, DataScope::User);
        Set(Login, DataScope::CompanyAndUser);
    end;

    local procedure Delete(var Login: Codeunit "LIR Login"; Scope: DataScope)
    begin
        if not Login.DeleteKey(Scope) then
            Error('not there');
        if Login.ReadKey(Scope) <> '<none>' then
            Error('read %1', Login.ReadKey(Scope));
    end;

    local procedure Set(var Login: Codeunit "LIR Login"; Scope: DataScope)
    begin
        if Login.ReadKey(Scope) <> '<none>' then
            Error('read %1', Login.ReadKey(Scope));
        Login.SetKey('vTest', Scope);
        if Login.ReadKey(Scope) <> 'vTest' then
            Error('read %1', Login.ReadKey(Scope));
    end;
}

codeunit 81209 "LIR Counter"
{
    Subtype = Test;

    [Test]
    procedure Test_Counter1_HasKey()
    var
        Login: Codeunit "LIR Login";
    begin
        if not Login.HasCount() then
            Error('not there');
    end;

    [Test]
    procedure Test_Counter2_GetIsRefused()
    var
        Login: Codeunit "LIR Login";
    begin
        if Login.ReadCount() = '<none>' then
            Error('not there');
    end;

    [Test]
    procedure Test_Counter3_GetOfTheTestsValue()
    var
        Login: Codeunit "LIR Login";
    begin
        Login.SetCount('vTest');
        if Login.ReadCount() <> 'vTest' then
            Error('read %1', Login.ReadCount());
    end;
}

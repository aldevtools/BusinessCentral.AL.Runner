codeunit 81110 "LIS Reads"
{
    Subtype = Test;

    [Test]
    procedure Test_ReadChangedKey()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadKey() <> 'vLogin' then
            Error('read %1', Login.ReadKey());
    end;

    [Test]
    procedure Test_ContainsChangedKey()
    var
        Login: Codeunit "LIS Login";
    begin
        if not Login.HasKey() then
            Error('not there');
    end;

    [Test]
    procedure Test_DeleteChangedKey()
    var
        Login: Codeunit "LIS Login";
    begin
        if not Login.DeleteKey() then
            Error('not there');
    end;

    [Test]
    procedure Test_ReadOtherKey()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadOtherKey() <> '<none>' then
            Error('read %1', Login.ReadOtherKey());
    end;

    [Test]
    procedure Test_ReadCompanyScope()
    var
        Login: Codeunit "LIS Login";
    begin
        if Login.ReadCompanyScope() <> '<none>' then
            Error('read %1', Login.ReadCompanyScope());
    end;
}

codeunit 81111 "LIS Set Then Read"
{
    Subtype = Test;

    [Test]
    procedure Test_SetThenRead()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
        if Login.ReadKey() <> 'vTest' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81112 "LIS Encrypted Then Read"
{
    Subtype = Test;

    [Test]
    procedure Test_SetEncryptedThenRead()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKeyEncrypted('vTest');
        if Login.ReadKey() <> 'vTest' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81113 "LIS Rollback"
{
    Subtype = Test;

    [Test]
    procedure Test_SetRollbackRead()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
        asserterror Error('roll back');
        Login.ReadKey();
    end;
}

codeunit 81114 "LIS Commit Rollback"
{
    Subtype = Test;

    [Test]
    procedure Test_SetCommitRollbackRead()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.SetKey('vTest');
        Commit();
        asserterror Error('roll back');
        if Login.ReadKey() <> 'vTest' then
            Error('read %1', Login.ReadKey());
    end;
}

codeunit 81115 "LIS Reader Job"
{
    trigger OnRun()
    var
        Login: Codeunit "LIS Login";
    begin
        Login.ReadKey();
    end;
}

codeunit 81116 "LIS Started Session"
{
    Subtype = Test;

    [Test]
    procedure Test_StartedSessionReads()
    var
        SessionId: Integer;
    begin
        StartSession(SessionId, Codeunit::"LIS Reader Job");
    end;
}

page 81117 "LIS Card"
{
    SourceTable = "LIS Row";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

codeunit 81118 "LIS Reader Task"
{
    trigger OnRun()
    var
        Login: Codeunit "LIS Login";
        Result: Dictionary of [Text, Text];
    begin
        Result.Add('v', Login.ReadKey());
        Page.SetBackgroundTaskResult(Result);
    end;
}

codeunit 81119 "LIS Background Task"
{
    Subtype = Test;

    [Test]
    procedure Test_BackgroundTaskReads()
    var
        Row: Record "LIS Row";
        Card: TestPage "LIS Card";
        Args: Dictionary of [Text, Text];
        Result: Dictionary of [Text, Text];
    begin
        Row."Entry No." := 1;
        Row.Insert();
        Card.OpenEdit();
        Result := Card.RunPageBackgroundTask(Codeunit::"LIS Reader Task", Args);
        if Result.Get('v') <> 'vLogin' then
            Error('task read %1', Result.Get('v'));
    end;
}

// A company open that fails in OnAfterInitialization while the starter holds an uncommitted change of a row.
table 50100 "NB SOI Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50101 "NB SOI Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50102 "NB SOI Tool"
{
    procedure Val(PK: Code[10]): Text
    var
        R: Record "NB SOI Row";
    begin
        if R.Get(PK) then
            exit(R.Val);
        exit('none');
    end;

    procedure AddRow(PK: Code[10]; NewVal: Text[30])
    var
        R: Record "NB SOI Row";
    begin
        R.PK := PK;
        R.Val := NewVal;
        R.Insert();
    end;

    procedure SetRow(PK: Code[10]; NewVal: Text[30])
    var
        R: Record "NB SOI Row";
    begin
        R.Get(PK);
        R.Val := NewVal;
        R.Modify();
    end;

    procedure DeleteRow(PK: Code[10])
    var
        R: Record "NB SOI Row";
    begin
        R.Get(PK);
        R.Delete();
    end;

    procedure Put(Name: Code[20]; Value: Text[30])
    var
        L: Record "NB SOI Log";
    begin
        L.PK := Name;
        L.Txt := Value;
        L.Insert();
    end;

    procedure Take(Name: Code[20]): Text
    var
        L: Record "NB SOI Log";
    begin
        if L.Get(Name) then
            exit(L.Txt);
        exit('nothing');
    end;
}

// The codeunit of the started session.
codeunit 50103 "NB SOI Ran"
{
    trigger OnRun()
    var
        Tool: Codeunit "NB SOI Tool";
    begin
        Tool.Put('RAN', 'yes');
    end;
}

codeunit 50104 "NB SOI Init"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnInit()
    var
        Tool: Codeunit "NB SOI Tool";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        case Tool.Take('MODE') of
            'ERROR':
                Error('planned in the initialization');
            'WRITEERROR':
                begin
                    Tool.Put('GONE', 'not committed');
                    Error('planned in the initialization');
                end;
            'COMMITERROR':
                begin
                    Tool.Put('READ', 'open');
                    Commit();
                    Error('planned in the initialization');
                end;
        end;
    end;
}

codeunit 50105 "NB SOI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Tool: Codeunit "NB SOI Tool";
        Id: Integer;

    local procedure Arm(Mode: Code[20])
    begin
        Clean();
        Tool.AddRow('A', 'old');
        Tool.Put('MODE', Mode);
        Commit();
    end;

    local procedure Clean()
    var
        R: Record "NB SOI Row";
        L: Record "NB SOI Log";
    begin
        R.DeleteAll();
        L.DeleteAll();
    end;

    local procedure WaitForEnd()
    var
        I: Integer;
    begin
        while Session.IsSessionActive(Id) and (I < 200) do begin
            Sleep(200);
            I += 1;
        end;
        if not Database.IsInWriteTransaction() then
            Error('the transaction of the starter is not open');
    end;

    local procedure LaunchFails()
    begin
        if StartSession(Id, Codeunit::"NB SOI Ran") then
            Error('started');
        WaitForEnd();
    end;

    [TryFunction]
    local procedure TryStatement()
    begin
        StartSession(Id, Codeunit::"NB SOI Ran");
    end;

    // What the session logged, what the starter reads in its open transaction and after the end of it: rows A and C.
    local procedure Check(Commits: Boolean; SessionRead: Text; Own: Text; AtEnd: Text)
    var
        Seen: Text;
    begin
        Seen := Tool.Val('A') + ' ' + Tool.Val('C');
        if Commits then
            Commit()
        else
            asserterror Error('planned');
        SelectLatestVersion();
        Seen := 'session <' + Tool.Take('READ') + '> own <' + Seen + '> end <' + Tool.Val('A') + ' ' + Tool.Val('C') +
            '> gone <' + Tool.Take('GONE') + '> ran <' + Tool.Take('RAN') + '>';
        Clean();
        Commit();
        if Seen <> 'session <' + SessionRead + '> own <' + Own + '> end <' + AtEnd + '> gone <nothing> ran <nothing>' then
            Error('%1', Seen);
    end;

    [Test]
    procedure InitFails_Modify_Commit()
    begin
        Arm('ERROR');
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(true, 'nothing', 'new none', 'new none');
    end;

    [Test]
    procedure InitFails_Modify_Rollback()
    begin
        Arm('ERROR');
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(false, 'nothing', 'new none', 'old none');
    end;

    [Test]
    procedure InitFails_Insert_Rollback()
    begin
        Arm('ERROR');
        Tool.AddRow('C', 'new');
        LaunchFails();
        Check(false, 'nothing', 'old new', 'old none');
    end;

    [Test]
    procedure InitFails_Delete_Commit()
    begin
        Arm('ERROR');
        Tool.DeleteRow('A');
        LaunchFails();
        Check(true, 'nothing', 'none none', 'none none');
    end;

    [Test]
    procedure InitFails_AfterAWrite()
    begin
        Arm('WRITEERROR');
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(true, 'nothing', 'new none', 'new none');
    end;

    [Test]
    procedure InitFails_AfterACommit()
    begin
        Arm('COMMITERROR');
        Tool.SetRow('A', 'new');
        LaunchFails();
        Check(false, 'open', 'new none', 'old none');
    end;

    [Test]
    procedure InitFails_Statement_Asserterror()
    begin
        Arm('ERROR');
        Tool.SetRow('A', 'new');
        asserterror StartSession(Id, Codeunit::"NB SOI Ran");
        Check(true, 'nothing', 'old none', 'old none');
    end;

    [Test]
    procedure InitFails_Statement_TryFunction_Commit()
    begin
        Arm('ERROR');
        Tool.SetRow('A', 'new');
        if TryStatement() then
            Error('the statement raised no error');
        WaitForEnd();
        Check(true, 'nothing', 'new none', 'new none');
    end;
}

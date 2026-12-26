codeunit 50120 "NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Arm(Mode: Text[30])
    var
        Setup: Record "NB Setup";
        Seen: Record "NB Seen";
        Other: Record "NB Other";
        BaseArm: Record "NB Base Arm";
    begin
        BaseArm.DeleteAll();
        if Mode = 'order' then begin
            BaseArm.Id := 1;
            BaseArm.Insert();
        end;
        Seen.DeleteAll();
        Other.DeleteAll();
        Other.Id := 9;
        Other.Insert();
        Setup.DeleteAll();
        Setup.Id := 1;
        Setup.Mode := Mode;
        Setup.Insert();
        Commit();
    end;

    local procedure Start(Object: Integer): Text
    var
        Seen: Record "NB Seen";
        Id: Integer;
        Result: Text;
    begin
        Result := Format(StartSession(Id, Object), 0, 9) + ':';
        if Seen.FindSet() then
            repeat
                Result += Seen.E + ';';
            until Seen.Next() = 0;
        exit(Result);
    end;

    local procedure Check(Mode: Text[30]; Expected: Text)
    var
        Actual: Text;
    begin
        Arm(Mode);
        Actual := Start(Codeunit::"NB Started");
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;

    // Served.
    [Test]
    procedure Open_And_Completed_Run_Before_The_Codeunit()
    begin
        Check('open', 'true:open;completed;run;');
    end;

    [Test]
    procedure Dependency_App_Subscriber_Runs_First()
    begin
        Check('order', 'true:base;app;run;');
    end;

    [Test]
    procedure Open_Error_Makes_StartSession_False()
    begin
        Check('open-error', 'false:');
    end;

    [Test]
    procedure Completed_Error_Ends_That_Subscriber_Only()
    begin
        Check('completed-error', 'true:kept;run;');
    end;

    [Test]
    procedure Login_Subscriber_Runs()
    begin
        Check('login', 'true:login;run;');
    end;

    [Test]
    procedure Subscriber_Starts_A_Session()
    begin
        Check('session', 'true:child;run;');
    end;

    [Test]
    procedure Subscriber_Starts_A_Session_With_An_Insert_Pending()
    begin
        Check('insert-session', 'true:after;run;');
    end;

    [Test]
    procedure Import_In_TryFunction_That_Stores_No_Row()
    begin
        Check('import', 'true:imported;run;');
    end;

    [Test]
    procedure Host_Values_Of_A_Started_Session()
    var
        Actual: Text;
        Expected: Text;
    begin
        Arm('');
        WorkDate(20200102D);
        ApplicationArea('#Basic');
        Expected := 'true:false Background [] 2020-01-02 ' + Format(GlobalLanguage()) + ';';
        Actual := Start(Codeunit::"NB Host Values");
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;

    // Kept as main answers: the session runs its codeunit and no subscriber counts.
    [Test]
    procedure Modify_Pending_And_Session_Keeps_Main()
    begin
        Check('modify-session', 'true:run;');
    end;

    [Test]
    procedure Refused_Subscriber_Keeps_Main()
    begin
        Check('refused', 'true:run;');
    end;

    [Test]
    procedure Import_That_Stores_A_Row_Keeps_Main()
    begin
        Check('import-row', 'true:run;');
    end;
}

codeunit 50121 "NB Other Isolation Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure StartSession_Outside_Disabled_Isolation()
    var
        Seen: Record "NB Seen";
        Id: Integer;
    begin
        if not StartSession(Id, Codeunit::"NB Started") then
            Error('not started');
        if Seen.Count() <> 1 then
            Error('%1 rows', Seen.Count());
    end;
}

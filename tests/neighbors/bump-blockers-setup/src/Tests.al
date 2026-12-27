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
        if Mode = 'order-apps' then begin
            BaseArm.Id := 2;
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
    // Starts no session, so it passes on every BC version: on the 27 series no other test of this app can.
    [Test]
    procedure Control_That_Starts_No_Session()
    var
        Seen: Record "NB Seen";
    begin
        Arm('control');
        if not Seen.IsEmpty() then
            Error('%1 rows', Seen.Count());
    end;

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

    // z (highest app id) runs before b: M has the lowest app id, no subscriber, and depends on z.
    [Test]
    procedure App_Without_A_Subscriber_Brings_Its_Dependency_Forward()
    begin
        Check('order-apps', 'true:z;b;app;run;');
    end;

    [Test]
    procedure On_After_Initialization_Runs_Before_The_Open()
    begin
        Check('init', 'true:init;open;run;');
    end;

    [Test]
    procedure On_After_Initialization_Error_Makes_StartSession_False()
    begin
        Check('init-error', 'false:');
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

    // A subscriber starts a session at every depth.
    [Test]
    procedure Sessions_At_Depth_1()
    begin
        Check('depth1', 'true:open;run;run;');
    end;

    [Test]
    procedure Sessions_At_Depth_2()
    begin
        Check('depth2', 'true:open;open;run;run;run;');
    end;

    [Test]
    procedure Sessions_At_Depth_5()
    begin
        Check('depth5', 'true:open;open;open;open;open;run;run;run;run;run;run;');
    end;

    // BC's limit: the StartSession call of the 13th session answers false.
    [Test]
    procedure Sessions_At_Depth_17()
    begin
        Check('depth17', AtTheLimit());
    end;

    [Test]
    procedure Sessions_At_Depth_1000()
    begin
        Check('depth1000', AtTheLimit());
    end;

    [Test]
    procedure Sessions_Without_An_End()
    begin
        Check('endless', AtTheLimit());
    end;

    // The statement form raises there, and the failure goes up the chain to the call of the test.
    [Test]
    procedure Statement_Form_At_Depth_17()
    begin
        Check('statement17', 'false:' + Times(13, 'open;'));
    end;

    // Three sessions with 700 calls each: past the calls al-runner holds open in total. The check expects the answer of main.
    [Test]
    procedure Calls_Past_The_Limit_In_The_Open()
    begin
        Check('deep-calls', 'true:run;');
    end;

    [Test]
    procedure Codeunit_Of_A_Started_Session_Starts_13()
    begin
        CheckRun(Codeunit::"NB Next 13", 'true:' + Times(13, 'open;') + '19@1439;' + Times(12, 'yes;'));
    end;

    [Test]
    procedure Codeunit_Of_A_Started_Session_Starts_Without_An_End()
    begin
        CheckRun(Codeunit::"NB Next Endless", 'true:' + Times(13, 'open;') + '19@1439;' + Times(12, 'yes;'));
    end;

    // Refused, as on main.
    [Test]
    procedure Codeunit_Of_A_Started_Session_Hands_Over_A_Record()
    begin
        CheckRun(Codeunit::"NB Next Record", 'true:run;');
    end;

    [Test]
    procedure Codeunit_Of_A_Started_Session_Gives_A_Timeout()
    begin
        CheckRun(Codeunit::"NB Next Timeout", 'true:run;');
    end;

    [Test]
    procedure Codeunit_Of_A_Started_Session_Starts_One_That_Fails()
    begin
        CheckRun(Codeunit::"NB Next Fails", 'true:');
    end;

    [Test]
    procedure Codeunits_Past_The_Calls_Open_In_Total()
    begin
        CheckRun(Codeunit::"NB Next Deep", 'true:open;open;open;yes;yes;yes;');
    end;

    // The test's own statement gets the error there: no codeunit runs, and the rows of the chain stay.
    [Test]
    procedure Own_Statement_At_The_End_Of_A_Chain_Raises()
    var
        Seen: Record "NB Seen";
        Id: Integer;
        Actual: Text;
    begin
        Arm('statement17');
        asserterror StartSession(Id, Codeunit::"NB Started");
        if Seen.FindSet() then
            repeat
                Actual += Seen.E + ';';
            until Seen.Next() = 0;
        if Actual <> Times(13, 'open;') then
            Error('%1 expected, %2 found', Times(13, 'open;'), Actual);
    end;

    local procedure CheckRun(Object: Integer; Expected: Text)
    var
        Actual: Text;
    begin
        Arm('none');
        Actual := Start(Object);
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;

    local procedure AtTheLimit(): Text
    begin
        exit('true:' + Times(13, 'open;') + '19@1439;run;' + Times(12, 'yes;run;'));
    end;

    local procedure Times(N: Integer; T: Text) Result: Text
    var
        I: Integer;
    begin
        for I := 1 to N do
            Result += T;
    end;

    [Test]
    procedure Sleeping_Subscriber_Goes_On()
    begin
        Check('sleep', 'true:slept;run;');
    end;

    [Test]
    procedure Unknown_Table_Keeps_Main()
    begin
        Check('unknown-table', 'true:run;');
    end;

    [Test]
    procedure Unknown_Storage_Keeps_Main()
    begin
        Check('unknown-storage', 'true:run;');
    end;

    // A session that a started session starts reads no application area, as one the test session starts. No cell reads it.
    [Test]
    procedure Application_Area_In_A_Session_A_Started_Session_Starts()
    begin
        Check('area', 'true:[];run;');
    end;

    // Two starts of the test session: every session has an id of its own, the one StartSession returned.
    [Test]
    procedure Ids_Of_Two_Sessions()
    begin
        CheckIds('', Codeunit::"NB Noted", 2);
    end;

    [Test]
    procedure Ids_With_A_Session_Started_In_OnRun_Between()
    begin
        CheckIds('', Codeunit::"NB Noted Nests", 3);
    end;

    [Test]
    procedure Ids_With_A_Session_Started_In_The_Open_Between()
    begin
        CheckIds('ids-open', Codeunit::"NB Noted", 3);
    end;

    local procedure CheckIds(Mode: Text[30]; First: Integer; Sessions: Integer)
    var
        Seen: Record "NB Seen";
        Chain: Codeunit "NB Chain";
        Own: List of [Text];
        Returned: List of [Text];
        Id: Text;
        All: Text;
    begin
        Arm(Mode);
        Chain.NotedStart(First);
        Chain.NotedStart(Codeunit::"NB Noted");
        if Seen.FindSet() then
            repeat
                All += Seen.E + ';';
                if Seen.E.StartsWith('in') then begin
                    if Own.Contains(Seen.E.Substring(3)) then
                        Error('Two sessions with one id: %1', All);
                    Own.Add(Seen.E.Substring(3));
                end else
                    Returned.Add(Seen.E.Substring(4));
            until Seen.Next() = 0;
        foreach Id in Own do
            if not Returned.Contains(Id) then
                Error('%1 was not returned: %2', Id, All);
        if (Own.Count() <> Sessions) or (Returned.Count() <> Sessions) or Own.Contains(Format(SessionId(), 0, 9)) then
            Error('%1 sessions expected: %2', Sessions, All);
    end;

    // The answer the open asked for ends with the session: the test session asks again.
    [Test]
    procedure Trigger_Setup_Asked_In_The_Open()
    var
        Trig: Record "NB Trig";
        Log: Record "NB Trig Log";
        Actual: Text;
    begin
        Arm('setup-in-open');
        Log.DeleteAll();
        Commit();
        Actual := Start(Codeunit::"NB Insert Trig");
        Actual += Format(Log.Count()) + ':';
        Trig.Insert();
        Actual += Format(Log.Count());
        if Actual <> 'true:run;1:1' then
            Error(Actual);
    end;

    // The test session asks after the open, and its answer rests on a row the open inserted.
    [Test]
    procedure Trigger_Setup_Asked_After_The_Open()
    var
        Trig: Record "NB Trig Later";
        Log: Record "NB Trig Log";
    begin
        Arm('setup-after-open');
        Log.DeleteAll();
        Commit();
        Start(Codeunit::"NB Started");
        Trig.Insert();
        if Log.Count() <> 1 then
            Error('%1 rows', Log.Count());
    end;

    [Test]
    procedure Trigger_Setup_Kept_For_A_Later_Test()
    var
        Trig: Record "NB Trig Later";
        Log: Record "NB Trig Log";
    begin
        Log.DeleteAll();
        Trig.Insert();
        if Log.Count() <> 1 then
            Error('%1 rows', Log.Count());
    end;

    // corpus PR 2924, "LT SIE Tests": OnAfterInitialization_ErrorAfterCommit_Function.
    [Test]
    procedure On_After_Initialization_Error_Keeps_Committed_Rows()
    begin
        Check('init-rollback', 'false:committed;');
    end;

    // corpus PR 2924, "LT SIE Tests": OnAfterLogin_ErrorAfterCommit_Function; OnCompanyOpenCompleted is the test above.
    [Test]
    procedure Login_Error_Ends_That_Subscriber_Only()
    begin
        Check('login-error', 'true:kept;run;');
    end;

    // corpus PR 2924, "LT SIE Tests": OnCompanyOpen_CaughtByAssertError_Function.
    [Test]
    procedure Asserterror_In_A_Subscriber_Takes_Back_Uncommitted_Rows()
    begin
        Check('open-asserterror', 'true:run;');
    end;
}

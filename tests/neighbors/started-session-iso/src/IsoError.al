// An error of a company-open subscriber of a started session after a write that stores no row. Expected values: BC 28.5,
// standalone app, al-runner pull request 12131. A mode is 'iso-<event>-<write>'.
// BC 27 refuses StartSession in a test, so no test below passes there. The run is compared by this one.
codeunit 50132 "NB Iso Control"
{
    Subtype = Test;

    [Test]
    procedure Control()
    begin
    end;
}

codeunit 50130 "NB Iso Subs"
{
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    begin
        Step('LOGIN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnDone()
    begin
        Step('DONE');
    end;

    local procedure Step(Ev: Text)
    var
        Note: Codeunit "NB Note";
        Other: Record "NB Other";
        Mode: Text;
        Id: Guid;
        N: BigInteger;
    begin
        Mode := Note.Mode();
        if not Mode.StartsWith('iso-' + Ev + '-') then
            exit;
        case CopyStr(Mode, StrLen('iso-' + Ev + '-') + 1) of
            'SET', 'OVR':
                IsolatedStorage.Set(Mode, 'new');
            'DEL':
                IsolatedStorage.Delete(Mode);
            'COM':
                begin
                    IsolatedStorage.Set(Mode, 'new');
                    Commit();
                    IsolatedStorage.Set(Mode + '2', 'new');
                end;
            'ROW':
                begin
                    IsolatedStorage.Set(Mode, 'new');
                    Other.Id := 77;
                    Other.Insert();
                end;
            'OK':
                begin
                    IsolatedStorage.Set(Mode, 'new');
                    exit;
                end;
            'SEQ':
                N := NumberSequence.Next('NBISO');
            'TASK':
                Id := TaskScheduler.CreateTask(Codeunit::"NB Empty", 0, false);
            'TASKOK':
                begin
                    Id := TaskScheduler.CreateTask(Codeunit::"NB Empty", 0, false);
                    exit;
                end;
            'TASKROW':
                begin
                    Id := TaskScheduler.CreateTask(Codeunit::"NB Empty", 0, false);
                    Other.Id := 77;
                    Other.Insert();
                    exit;
                end;
        end;
        Error('boom');
    end;
}

codeunit 50131 "NB Iso Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Check(Mode: Text[30]; Expected: Text)
    var
        Setup: Record "NB Setup";
        Other: Record "NB Other";
        Task: Record "Scheduled Task";
        Id: Integer;
        Actual: Text;
        N: BigInteger;
    begin
        Setup.DeleteAll();
        Other.DeleteAll();
        Task.SetRange("Run Codeunit", Codeunit::"NB Empty");
        if Task.FindSet() then
            repeat
                TaskScheduler.CancelTask(Task.ID);
            until Task.Next() = 0;
        if Mode.EndsWith('-DEL') or Mode.EndsWith('-OVR') then
            IsolatedStorage.Set(Mode, 'old');
        if NumberSequence.Exists('NBISO') then
            NumberSequence.Delete('NBISO');
        NumberSequence.Insert('NBISO', 0, 1);
        N := NumberSequence.Next('NBISO');
        Setup.Id := 1;
        Setup.Mode := Mode;
        Setup.Insert();
        Commit();
        Actual := Format(StartSession(Id, Codeunit::"NB Empty"), 0, 9);
        Actual += ' k=' + Value(Mode) + ' k2=' + Value(Mode + '2') + ' rows=' + Format(Other.Count());
        Actual += ' seq=' + Format(NumberSequence.Current('NBISO')) + ' tasks=' + Format(Task.Count());
        Setup.DeleteAll();
        Commit();
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;

    local procedure Value(Name: Text) Result: Text
    begin
        if not IsolatedStorage.Get(Name, Result) then
            exit('absent');
    end;

    [Test]
    procedure Open_Set()
    begin
        Check('iso-OPEN-SET', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Delete()
    begin
        Check('iso-OPEN-DEL', 'false k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Overwrite()
    begin
        Check('iso-OPEN-OVR', 'false k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Committed_First()
    begin
        Check('iso-OPEN-COM', 'false k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_With_A_Row()
    begin
        Check('iso-OPEN-ROW', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Without_Error()
    begin
        Check('iso-OPEN-OK', 'true k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Sequence_Step()
    begin
        Check('iso-OPEN-SEQ', 'false k=absent k2=absent rows=0 seq=1 tasks=0');
    end;

    [Test]
    procedure Open_Task()
    begin
        Check('iso-OPEN-TASK', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Open_Task_Without_Error()
    begin
        Check('iso-OPEN-TASKOK', 'true k=absent k2=absent rows=0 seq=0 tasks=1');
    end;

    [Test]
    procedure Init_Set()
    begin
        Check('iso-INIT-SET', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Delete()
    begin
        Check('iso-INIT-DEL', 'false k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Overwrite()
    begin
        Check('iso-INIT-OVR', 'false k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Committed_First()
    begin
        Check('iso-INIT-COM', 'false k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_With_A_Row()
    begin
        Check('iso-INIT-ROW', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Without_Error()
    begin
        Check('iso-INIT-OK', 'true k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Sequence_Step()
    begin
        Check('iso-INIT-SEQ', 'false k=absent k2=absent rows=0 seq=1 tasks=0');
    end;

    [Test]
    procedure Init_Task()
    begin
        Check('iso-INIT-TASK', 'false k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Init_Task_Without_Error()
    begin
        Check('iso-INIT-TASKOK', 'true k=absent k2=absent rows=0 seq=0 tasks=1');
    end;

    [Test]
    procedure Login_Set()
    begin
        Check('iso-LOGIN-SET', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Login_Delete()
    begin
        Check('iso-LOGIN-DEL', 'true k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Login_Overwrite()
    begin
        Check('iso-LOGIN-OVR', 'true k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Login_Committed_First()
    begin
        Check('iso-LOGIN-COM', 'true k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Login_Sequence_Step()
    begin
        Check('iso-LOGIN-SEQ', 'true k=absent k2=absent rows=0 seq=1 tasks=0');
    end;

    [Test]
    procedure Login_Task()
    begin
        Check('iso-LOGIN-TASK', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Set()
    begin
        Check('iso-DONE-SET', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Delete()
    begin
        Check('iso-DONE-DEL', 'true k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Overwrite()
    begin
        Check('iso-DONE-OVR', 'true k=old k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Committed_First()
    begin
        Check('iso-DONE-COM', 'true k=new k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Sequence_Step()
    begin
        Check('iso-DONE-SEQ', 'true k=absent k2=absent rows=0 seq=1 tasks=0');
    end;

    [Test]
    procedure Completed_Task()
    begin
        Check('iso-DONE-TASK', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    // No BC reading for the next three: the expected value is main's answer, a session without its subscribers.
    [Test]
    procedure Open_Task_Beside_A_Row()
    begin
        Check('iso-OPEN-TASKROW', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Login_Task_Without_Error()
    begin
        Check('iso-LOGIN-TASKOK', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;

    [Test]
    procedure Completed_Task_Without_Error()
    begin
        Check('iso-DONE-TASKOK', 'true k=absent k2=absent rows=0 seq=0 tasks=0');
    end;
}

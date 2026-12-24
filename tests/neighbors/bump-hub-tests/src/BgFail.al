// Failed sessions of StartSession under Disabled test isolation, cells N01, K05, K05c, Q01 and Q02 of the corpus matrix
// BgSessionMatrix.al (corpus pull request 2471).
// SETREM and STOP keep main's refusal: no cell of the matrix imports into a MediaSet or ends a session with an XmlPort stop.
table 50100 "BHT Row"
{
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

table 50101 "BHT Blob"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

xmlport 50100 "BHT Port"
{
    schema
    {
        textelement(root) { }
    }
}

codeunit 50104 "BHT Publisher"
{
    [IntegrationEvent(false, false, true)]
    procedure OnCancel(Id: Guid; CommitAfter: Boolean)
    begin
    end;
}

codeunit 50105 "BHT Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BHT Publisher", 'OnCancel', '', false, false)]
    local procedure CancelAndFail(Id: Guid; CommitAfter: Boolean)
    begin
        TaskScheduler.CancelTask(Id);
        if CommitAfter then
            Commit();
        Error('the subscriber fails on purpose');
    end;
}

codeunit 50106 "BHT Stop Inner"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50107 "BHT Stop Outer"
{
    trigger OnRun()
    var
        Row: Record "BHT Row";
    begin
        Row."Key" := 'STOP-OUTER';
        Row.Insert();
        if Codeunit.Run(Codeunit::"BHT Stop Inner") then;
    end;
}

codeunit 50100 "BHT Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50101 "BHT Nested"
{
    trigger OnRun()
    var
        Row: Record "BHT Row";
    begin
        Row."Key" := 'N-B';
        Row.Insert();
        Commit();
    end;
}

codeunit 50102 "BHT Session"
{
    TableNo = "BHT Row";

    trigger OnRun()
    var
        Row: Record "BHT Row";
        Port: XmlPort "BHT Port";
        Ok: Boolean;
    begin
        case Rec."Key" of
            'N01':
                begin
                    Row."Key" := 'N-A';
                    Row.Insert();
                    if Codeunit.Run(Codeunit::"BHT Nested") then;
                    Row."Key" := 'N-C';
                    Row.Insert();
                end;
            'K05':
                CancelTasks();
            'K05C':
                begin
                    CancelTasks();
                    Commit();
                end;
            'Q01':
                PutMedia('Q01-A');
            'Q02':
                begin
                    Row."Key" := 'Q02-A';
                    Row.Insert();
                    Commit();
                    Row.Get('Q02-A');
                    Pic(Row);
                    Row.Modify();
                end;
            'NEWCANCEL':
                begin
                    Row."Key" := 'NC-A';
                    Row.Insert();
                    TaskScheduler.CancelTask(TaskScheduler.CreateTask(Codeunit::"BHT Noop", 0, false));
                end;
            'SETREM':
                begin
                    Row."Key" := 'SR-A';
                    SetPic(Row);
                    Row.Pics.Remove(Row.Pics.Item(1));
                    Row.Insert();
                end;
            'STOP':
                begin
                    if Codeunit.Run(Codeunit::"BHT Stop Outer") then;
                    Row."Key" := 'STOP-A';
                    Row.Insert();
                    Ok := Port.Import();
                end;
        end;
        Error('the session fails on purpose');
    end;

    local procedure CancelTasks()
    var
        Task: Record "Scheduled Task";
    begin
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        if Task.FindSet() then
            repeat
                TaskScheduler.CancelTask(Task.ID);
            until Task.Next() = 0;
    end;

    local procedure PutMedia(RowKey: Code[30])
    var
        Row: Record "BHT Row";
    begin
        Row."Key" := RowKey;
        Pic(Row);
        Row.Insert();
    end;

    local procedure SetPic(var Row: Record "BHT Row")
    var
        Tmp: Record "BHT Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Tmp.Data.CreateOutStream(OutS);
        OutS.WriteText('media');
        Tmp.Insert();
        Tmp.CalcFields(Data);
        Tmp.Data.CreateInStream(InS);
        Row.Pics.ImportStream(InS, 'media');
    end;

    local procedure Pic(var Row: Record "BHT Row")
    var
        Tmp: Record "BHT Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Tmp.Data.CreateOutStream(OutS);
        OutS.WriteText('media');
        Tmp.Insert();
        Tmp.CalcFields(Data);
        Tmp.Data.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'media');
    end;
}

codeunit 50103 "BHT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure RunCell(Cell: Code[30])
    var
        Arg: Record "BHT Row";
        Id: Integer;
    begin
        Commit();
        Arg."Key" := Cell;
        if not StartSession(Id, Codeunit::"BHT Session", CompanyName(), Arg) then
            Error('StartSession returned false');
        while Session.IsSessionActive(Id) do
            Sleep(200);
        SelectLatestVersion();
    end;

    local procedure Check(Name: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', Name, Expected, Actual);
    end;

    local procedure Clean()
    var
        Row: Record "BHT Row";
        Task: Record "Scheduled Task";
    begin
        Row.DeleteAll();
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        if Task.FindSet() then
            repeat
                TaskScheduler.CancelTask(Task.ID);
            until Task.Next() = 0;
        Commit();
    end;

    local procedure Tasks(): Integer
    var
        Task: Record "Scheduled Task";
    begin
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        exit(Task.Count());
    end;

    local procedure NewTask()
    begin
        TaskScheduler.CreateTask(Codeunit::"BHT Noop", 0, true, CompanyName(), CreateDateTime(CalcDate('<+30D>', Today()), 120000T));
        Commit();
    end;

    local procedure MediaRows(): Integer
    var
        Media: Record "Tenant Media";
    begin
        exit(Media.Count());
    end;

    [Test]
    procedure N01_GuardedRunAfterWrite()
    var
        Row: Record "BHT Row";
    begin
        Clean();
        RunCell('N01');
        Check('rows', '0', Format(Row.Count()));
    end;

    [Test]
    procedure K05_CancelTask()
    begin
        Clean();
        NewTask();
        RunCell('K05');
        Check('tasks', '1', Format(Tasks()));
    end;

    [Test]
    procedure K05c_CancelTaskCommit()
    begin
        Clean();
        NewTask();
        RunCell('K05C');
        Check('tasks', '0', Format(Tasks()));
    end;

    // The same rollback in the test's own session (corpus file TestTaskInstallLifetime.al, CheckRollback).
    [Test]
    procedure OwnSession_CancelRolledBack_TaskCanBeCancelledAgain()
    var
        Task: Record "Scheduled Task";
    begin
        Clean();
        NewTask();
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        Task.FindFirst();
        asserterror CancelThenFail(Task.ID);
        Check('exists', Format(true), Format(TaskScheduler.TaskExists(Task.ID)));
        Check('cancelled', Format(true), Format(TaskScheduler.CancelTask(Task.ID)));
        Check('tasks', '0', Format(Tasks()));
        Commit();
    end;

    local procedure CancelThenFail(Id: Guid)
    begin
        TaskScheduler.CancelTask(Id);
        Error('the cancellation is rolled back');
    end;

    [Test]
    procedure Q01_InsertWithMedia()
    var
        Row: Record "BHT Row";
        Before: Integer;
    begin
        Clean();
        Before := MediaRows();
        RunCell('Q01');
        Check('rows', '0', Format(Row.Count()));
        Check('media', '0', Format(MediaRows() - Before));
    end;

    [Test]
    procedure Q02_CommitImportMedia()
    var
        Row: Record "BHT Row";
        Before: Integer;
    begin
        Clean();
        Before := MediaRows();
        RunCell('Q02');
        Row.Get('Q02-A');
        Check('has value', 'No', Format(Row.Pic.HasValue()));
        Check('media', '0', Format(MediaRows() - Before));
    end;

    [Test]
    procedure NewTaskCancel_Error_KeepsNothing()
    var
        Row: Record "BHT Row";
    begin
        Clean();
        RunCell('NEWCANCEL');
        Check('rows', '0', Format(Row.Count()));
        Check('tasks', '0', Format(Tasks()));
    end;

    [Test]
    procedure IsolatedSubscriber_CancelThenError_TaskComesBack()
    var
        Task: Record "Scheduled Task";
        Publisher: Codeunit "BHT Publisher";
    begin
        Clean();
        NewTask();
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        Task.FindFirst();
        Publisher.OnCancel(Task.ID, false);
        Check('exists', Format(true), Format(TaskScheduler.TaskExists(Task.ID)));
        Check('cancelled', Format(true), Format(TaskScheduler.CancelTask(Task.ID)));
        Check('tasks', '0', Format(Tasks()));
        Commit();
    end;

    [Test]
    procedure IsolatedSubscriber_CancelCommitError_TaskStaysCancelled()
    var
        Task: Record "Scheduled Task";
        Publisher: Codeunit "BHT Publisher";
    begin
        Clean();
        NewTask();
        Task.SetRange("Run Codeunit", Codeunit::"BHT Noop");
        Task.FindFirst();
        Publisher.OnCancel(Task.ID, true);
        Check('exists', Format(false), Format(TaskScheduler.TaskExists(Task.ID)));
        Check('tasks', '0', Format(Tasks()));
    end;

    [Test]
    procedure MediaSetImportRemoved_Error_NotServed()
    begin
        Clean();
        RunCell('SETREM');
    end;

    [Test]
    procedure ImportStopAfterTrappedStop_NotServed()
    begin
        Clean();
        RunCell('STOP');
    end;
}

// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/session/session-startsession-method
// Scope: in-scope
// Fixtures used: "CNP Call Library", "CNP Call Argument", "CNP Call Spy", "CNP Call Switch" (ClearSharedCodeunitCallKinds.al),
// "CNP Call Check" (CNPCallKindTest.Codeunit.al), "CNC I", "CNC U", "Probe Observer"
// Probe: the library path of the call kind cells, run in another session than the [Test] method: a session StartSession
// started, and a page background task. The worker observes the values of the same-session cells, compares them with the same
// expected values and hands the answer back: 'OK' when every value is equal, else the values it saw.
// local object: the library commits before it runs the holder, and a session start needs a committed transaction.
// BC versions: 27, 28, 29 (StartSession from a test needs RequiredTestIsolation = Disabled, BC 28 and later)
table 84913 "CNP Session Cell"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Key"; Code[10]) { }
        field(2; Route; Text[10]) { }
        field(3; Result; Text[2048]) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

// "CNP Call Library" without its Commit: a page background task session cannot commit.
codeunit 84918 "CNP Session Library Open"
{
    procedure PostPick()
    begin
        DoPostPick();
    end;

    procedure PostPickThenError()
    begin
        DoPostPick();
        Error('after the holder');
    end;

    local procedure DoPostPick()
    var
        Row: Record "CKK Row" temporary;
        Spy: Codeunit "CNP Call Spy";
    begin
        Row."No." := 1;
        Row.Insert();
        Spy.Put('result', Format(RunPick(Row), 0, 9));
    end;

    local procedure RunPick(var Row: Record "CKK Row") Success: Boolean
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Call Spy";
    begin
        Clear(WhseActivityPost);
        WhseActivityPost.SetMode(Spy.Mode(), false);
        Success := WhseActivityPost.Run(Row);
        Spy.Put('owner', WhseActivityPost.OwnerState());
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('after', WhseActivityPost.State());
        if Spy.After() then begin
            WhseActivityPost.RunReg();
            Spy.Put('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;
}

tableextension 84913 "CNP Session Cell Ext" extends "CNP Session Cell"
{
    procedure PostPickOpen()
    var
        Library: Codeunit "CNP Session Library Open";
    begin
        Library.PostPick();
    end;
}

// Runs one route of the library path in its own session: mode 1 (the owner writes) and mode 2 (the owner runs the register).
codeunit 84914 "CNP Session Worker"
{
    trigger OnRun()
    var
        Cell: Record "CNP Session Cell";
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Library: Codeunit "CNP Call Library";
        Argument: Record "CNP Call Argument";
        Open: Codeunit "CNP Session Library Open";
        Extended: Record "CNP Session Cell";
    begin
        Cell.Get('1');
        case Cell.Route of
            'plain':
                begin
                    Check.Start(1, '');
                    Library.PostPick();
                    Check.ObserveWrite(Observer);
                    Check.Start(2, '');
                    Library.PostPick();
                    Check.ObserveRun(Observer);
                end;
            'ext':
                begin
                    Check.Start(1, '');
                    Argument.PostPick();
                    Check.ObserveWrite(Observer);
                    Check.Start(2, '');
                    Argument.PostPick();
                    Check.ObserveRun(Observer);
                end;
            'error':
                begin
                    Check.Start(1, '');
                    asserterror Library.PostPickThenError();
                    Check.ObserveError(Observer, 1);
                    Check.ObserveWrite(Observer);
                    Check.Start(2, '');
                    asserterror Library.PostPickThenError();
                    Check.ObserveError(Observer, 2);
                    Check.ObserveRunAfterError(Observer);
                end;
            'open':
                begin
                    Check.Start(1, '');
                    Open.PostPick();
                    Check.ObserveWrite(Observer);
                end;
            'openext':
                begin
                    Check.Start(1, '');
                    Extended.PostPickOpen();
                    Check.ObserveWrite(Observer);
                end;
            'openerror':
                begin
                    Check.Start(1, '');
                    asserterror Open.PostPickThenError();
                    Check.ObserveError(Observer, 1);
                    Check.ObserveWrite(Observer);
                end;
        end;
        asserterror
        begin
            Observer.Verify();
            Error('OK');
        end;
        Cell.Get('1');
        Cell.Result := CopyStr(GetLastErrorText(), 1, MaxStrLen(Cell.Result));
        Cell.Modify();
        Commit();
    end;
}

codeunit 84915 "CNP Session Store"
{
    SingleInstance = true;

    var
        Route: Text;
        Result: Text;

    procedure Start(NewRoute: Text)
    begin
        Route := NewRoute;
        Result := '<no result>';
    end;

    procedure GetRoute(): Text
    begin
        exit(Route);
    end;

    procedure SetResult(NewResult: Text)
    begin
        Result := NewResult;
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;
}

// A page background task session is read-only: the worker sets up the state Check.Start keeps in memory and runs mode 1.
codeunit 84917 "CNP Session Task Worker"
{
    trigger OnRun()
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Library: Codeunit "CNP Call Library";
        Argument: Record "CNP Call Argument";
        Switch: Codeunit "CNP Call Switch";
        Spy: Codeunit "CNP Call Spy";
        Impl: Codeunit "CNC I";
        UomMgt: Codeunit "CNC U";
        Open: Codeunit "CNP Session Library Open";
        Extended: Record "CNP Session Cell";
        Results: Dictionary of [Text, Text];
        Route: Text;
    begin
        Route := Page.GetBackgroundParameters().Get('route');
        Switch.Arm('');
        UomMgt.Set(280);
        Impl.SetFlag(true);
        Spy.Reset(1);
        case Route of
            'plain':
                begin
                    Library.PostPick();
                    Check.ObserveWrite(Observer);
                end;
            'ext':
                begin
                    Argument.PostPick();
                    Check.ObserveWrite(Observer);
                end;
            'error':
                begin
                    asserterror Library.PostPickThenError();
                    Check.ObserveError(Observer, 1);
                    Check.ObserveWrite(Observer);
                end;
            'open':
                begin
                    Open.PostPick();
                    Check.ObserveWrite(Observer);
                end;
            'openext':
                begin
                    Extended.PostPickOpen();
                    Check.ObserveWrite(Observer);
                end;
            'openerror':
                begin
                    asserterror Open.PostPickThenError();
                    Check.ObserveError(Observer, 1);
                    Check.ObserveWrite(Observer);
                end;
        end;
        asserterror
        begin
            Observer.Verify();
            Error('OK');
        end;
        Results.Add('result', GetLastErrorText());
        Page.SetBackgroundTaskResult(Results);
    end;
}

page 84913 "CNP Session Card"
{
    PageType = Card;
    SourceTable = "CNP Session Cell";

    layout
    {
        area(Content)
        {
            field(RouteCtl; Rec.Route) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "CNP Session Store";
                    Args: Dictionary of [Text, Text];
                    TaskId: Integer;
                begin
                    Args.Add('route', Store.GetRoute());
                    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"CNP Session Task Worker", Args, 30000);
                end;
            }
        }
    }

    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Store: Codeunit "CNP Session Store";
    begin
        Store.SetResult(Results.Get('result'));
    end;

    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    var
        Store: Codeunit "CNP Session Store";
    begin
        Store.SetResult('TASKERROR ' + ErrorCode + ' ' + ErrorText);
        IsHandled := true;
    end;
}

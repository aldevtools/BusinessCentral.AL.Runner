codeunit 51320 "SDN Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoCommits()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerAndNoSubscriber()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure SubscribersAndNoTrigger()
    var
        A: Record "SDN Events";
        W: Record "SDN Events";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure SubscribersDeleteFalse()
    var
        A: Record "SDN Events";
        W: Record "SDN Events";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(false);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure OwnModifyAfterInsert()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure FourCommits()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Commit();
        Commit();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure GetThenOwnModify()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Get('X');
        A.Value := 1;
        A.Modify();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure CommittedGetAfterInsert()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        Commit();
        A.Get('X');
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure OwnRename()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Rename('Y');
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure OwnRenameThenModify()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Rename('Y');
        A.Value := 1;
        A.Modify();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure AssignedCopy()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        B: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        B := A;
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            B.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure RecordCopy()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        B: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        B.Copy(A);
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            B.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure RecordRefDelete()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        R: RecordRef;
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        R.GetTable(A);
        asserterror
        begin
            R.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure ReturnValueUsed()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            if A.Delete(true) then;
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure ByValueParameter()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            DeleteCopy(A);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure WriteBeforeTheDelete()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        D: Record "SDN Dependent";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        D."No." := 'D';
        D.Insert();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerWritesTheTable()
    var
        A: Record "SDN Writes Own";
        W: Record "SDN Writes Own";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerCommits()
    var
        A: Record "SDN Commits";
        W: Record "SDN Commits";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerLocks()
    var
        A: Record "SDN Locks";
        W: Record "SDN Locks";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerReloadsRec()
    var
        A: Record "SDN Reloads";
        W: Record "SDN Reloads";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure ExtensionDeleteTrigger()
    var
        A: Record "SDN Extended";
        W: Record "SDN Extended";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get(A."No.");
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> 'trigger;') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    local procedure DeleteCopy(A: Record "SDN Trigger")
    begin
        A.Delete(true);
    end;
}

codeunit 51320 "SDN Tests"
{
    Subtype = Test;

    var
        Carried: Record "SDN Trigger";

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

    [Test]
    procedure AssignThenModify()
    var
        A: Record "SDN Trigger";
        B: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        B.DeleteAll();
        Commit();
        B.Init();
        B."No." := 'X';
        B.Insert();
        A := B;
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
    procedure CopyThenModify()
    var
        A: Record "SDN Trigger";
        B: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        B.DeleteAll();
        Commit();
        B.Init();
        B."No." := 'X';
        B.Insert();
        A.Copy(B);
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
    procedure ByValueModify()
    var
        A: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        ModifyThenStaleDelete(A);
        if Log.Get() <> '' then
            Error('log=%1', Log.Get());
    end;

    [Test]
    procedure TransferFromTempThenModify()
    var
        A: Record "SDN Trigger";
        B: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Temp: Record "SDN Trigger" temporary;
        Log: Codeunit "SDN Log";
    begin
        B.DeleteAll();
        Commit();
        B.Init();
        B."No." := 'X';
        B.Insert();
        Temp := B;
        Temp.Insert();
        A.TransferFields(Temp);
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
    procedure KeyReassigned()
    var
        A: Record "SDN Trigger";
        B: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        B.Init();
        B."No." := 'Y';
        B.Insert();
        Commit();
        A."No." := 'Y';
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
    procedure OtherCompany()
    var
        Company: Record Company;
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        if not Company.Get('SDNOTHER') then begin
            Company.Name := 'SDNOTHER';
            Company.Insert();
        end;
        A.DeleteAll();
        W.ChangeCompany('SDNOTHER');
        W.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Init();
        W."No." := 'X';
        W.Insert();
        Commit();
        A.ChangeCompany('SDNOTHER');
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
    procedure CarriedInsert()
    var
        W: Record "SDN Trigger";
    begin
        W.DeleteAll();
        Commit();
        Carried.Init();
        Carried."No." := 'X';
        Carried.Insert();
    end;

    [Test]
    procedure CarriedDelete()
    var
        A: Record "SDN Trigger";
        W: Record "SDN Trigger";
        Log: Codeunit "SDN Log";
    begin
        W.Get('X');
        W.Value := 2;
        W.Modify();
        Commit();
        Log.Reset();
        asserterror
        begin
            Carried.Delete(true);
            Error('deleted');
        end;
        if (GetLastErrorCode() <> 'DB:RecordChanged') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerInsertsAnotherTable()
    var
        A: Record "SDN Inserts Other";
        W: Record "SDN Inserts Other";
        Dependent: Record "SDN Dependent";
    begin
        A.DeleteAll();
        Dependent.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get('X');
        W.Value := 2;
        W.Modify();
        Commit();
        asserterror A.Delete(true);
        if (GetLastErrorCode() <> 'DB:RecordChanged') or not Dependent.IsEmpty() then
            Error('code=%1 rows=%2 %3', GetLastErrorCode(), Dependent.Count(), GetLastErrorText());
    end;

    [Test]
    procedure UsedTryFunction()
    var
        A: Record "SDN Inserts Other";
        W: Record "SDN Inserts Other";
        Dependent: Record "SDN Dependent";
    begin
        A.DeleteAll();
        Dependent.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        W.Get('X');
        W.Value := 2;
        W.Modify();
        Commit();
        if TryDelete(A) then
            Error('deleted');
        Error('code=%1 rows=%2', GetLastErrorCode(), Dependent.Count());
    end;

    [TryFunction]
    local procedure TryDelete(var A: Record "SDN Inserts Other")
    begin
        A.Delete(true);
    end;

    local procedure ModifyThenStaleDelete(A: Record "SDN Trigger")
    var
        W: Record "SDN Trigger";
    begin
        A.Value := 1;
        A.Modify();
        W.Get('X');
        W.Value := 2;
        W.Modify();
        Commit();
        asserterror
        begin
            A.Delete(true);
            Error('deleted');
        end;
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code=%1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure DatabaseTriggersAllOn()
    var
        A: Record "SDN Db All";
        W: Record "SDN Db All";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure DatabaseTriggersAllOnDeleteFalse()
    var
        A: Record "SDN Db All";
        W: Record "SDN Db All";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure DatabaseTriggersOthersOnly()
    var
        A: Record "SDN Db Others";
        W: Record "SDN Db Others";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure DatabaseTriggersOthersOnlyDeleteFalse()
    var
        A: Record "SDN Db Others";
        W: Record "SDN Db Others";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure DatabaseTriggersSomeOthers()
    var
        A: Record "SDN Db Some";
        W: Record "SDN Db Some";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure DatabaseSubscriberRaises()
    var
        A: Record "SDN Db Raises";
        W: Record "SDN Db Raises";
        Log: Codeunit "SDN Log";
    begin
        A.DeleteAll();
        Commit();
        A.Init();
        A."No." := 'X';
        A.Insert();
        A.Value := 1;
        A.Modify();
        W.Get('X');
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
            Error('code=%1 log=%2', GetLastErrorCode(), Log.Get());
    end;

    [Test]
    procedure TriggerRaises()
    var
        A: Record "SDN Raise";
        W: Record "SDN Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerCommitsThenRaises()
    var
        A: Record "SDN Commit Raise";
        W: Record "SDN Commit Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerWritesCommitsThenRaises()
    var
        A: Record "SDN Write Commit Raise";
        W: Record "SDN Write Commit Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerLocksThenRaises()
    var
        A: Record "SDN Lock Raise";
        W: Record "SDN Lock Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure TriggerWritesTheTableThenRaises()
    var
        A: Record "SDN Own Raise";
        W: Record "SDN Own Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure BeforeSubscriberRaises()
    var
        A: Record "SDN Sub Raise";
        W: Record "SDN Sub Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure BeforeSubscriberCommitsThenRaises()
    var
        A: Record "SDN Sub Commit Raise";
        W: Record "SDN Sub Commit Raise";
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
        if (GetLastErrorCode() <> 'Dialog') or (Log.Get() <> '') then
            Error('code=%1 log=%2 %3', GetLastErrorCode(), Log.Get(), GetLastErrorText());
    end;

    [Test]
    procedure CommitBeforeOwnModify()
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
    procedure TwoCommitsBeforeOwnModify()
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
        Commit();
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
    procedure CommitBetweenOwnModifies()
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
        Commit();
        A.Value := 3;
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
    procedure FailedInsertBeforeOtherModify()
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
        if A.Insert() then;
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
    procedure FailedInsertThenOwnModify()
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
        if A.Insert() then;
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
    procedure FailedInsertAfterOtherModify()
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
        if A.Insert() then;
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
    procedure RowDeletedAndInsertedAgain()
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
        W.Get('X');
        W.Delete();
        W.Init();
        W."No." := 'X';
        W.Insert();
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
    procedure RowInsertedAgainWithItsSystemId()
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
        W.Get('X');
        W.Delete();
        W.Insert(false, true);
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
    procedure AnotherRowRenamedToTheKey()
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
        W.Get('X');
        W.Delete();
        W.Init();
        W."No." := 'Y';
        W.Insert();
        W.Rename('X');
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
    procedure RowRenamedAwayAndBack()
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
        W.Get('X');
        W.Rename('Y');
        W.Rename('X');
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
    procedure OtherModifiesTwice()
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
        W.Value := 3;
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
    procedure OtherInsertsAnotherRow()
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
        W.Init();
        W."No." := 'Y';
        W.Insert();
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
    procedure OtherModifyAllOfTheTable()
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
        W.ModifyAll(Value, 2);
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
}

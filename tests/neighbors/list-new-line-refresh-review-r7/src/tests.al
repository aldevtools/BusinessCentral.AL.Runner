codeunit 50150 "HR Tests"
{
    Subtype = Test;

    [Test]
    procedure SecondSave_ModifiesWithoutAChange()
    var
        P: TestPage "HR Logged";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveSave.Invoke();
        State := StoredLogged() + '|' + Trace.Take();
        if State <> '4;1/x/4|M_K001A/x/4_x/new/4;' then
            Error('%1', State);
    end;

    [Test]
    procedure ThirdSave_XRecIsTheLineBeforeTheFirstStore()
    var
        P: TestPage "HR Logged";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.ThirdSave.Invoke();
        State := StoredLogged() + '|' + Trace.Take();
        if State <> '4;1/z/4|M_K001A/y/4_x/new/4;M_K001A/z/4_x/new/4;' then
            Error('%1', State);
    end;

    [Test]
    procedure SaveAfterClose()
    var
        P: TestPage "HR Plain";
        Row: Record "HR Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveCloseSave.Invoke();
        State := Stored() + '|' + Trace.Take();
        if State <> '4;1/x/4|' then
            Error('%1', State);
    end;

    [Test]
    procedure SaveAfterBlankKey()
    var
        P: TestPage "HR Plain";
        Row: Record "HR Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        asserterror P.SaveBlankSave.Invoke();
        if GetLastErrorText() <> 'The HR Row does not exist. Identification fields and values: No.=''''' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure OneSave_PageExtensionOnModifyRecord()
    var
        P: TestPage "HR Ext Modify";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveOnly.Invoke();
        State := StoredLogged() + '|' + Trace.Take();
        if State <> '4;1/x/4|' then
            Error('%1', State);
    end;

    [Test]
    procedure OneSave_SubscriberOnModifyRecordEvent()
    var
        P: TestPage "HR Sub Modify";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveOnly.Invoke();
        State := StoredLogged() + '|' + Trace.Take();
        if State <> '4;1/x/4|' then
            Error('%1', State);
    end;

    [Test]
    procedure UpdateAfterClose()
    var
        P: TestPage "HR Plain";
        Row: Record "HR Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveCloseUpdate.Invoke();
        State := Stored() + '|' + Trace.Take();
        if State <> '4;1/x/4|' then
            Error('%1', State);
    end;

    [Test]
    procedure FirstAfterAHeldRowLeft()
    var
        P: TestPage "HR Plain";
        Row: Record "HR Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveOnly.Invoke();
        Row.Get('K001');
        Row.Batch := 9;
        Row.Modify();
        P.First();
    end;

    [Test]
    procedure SecondSave_PageExtensionOnModifyRecord()
    var
        P: TestPage "HR Ext Modify";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveSave.Invoke();
    end;

    [Test]
    procedure SecondSave_SubscriberOnModifyRecordEvent()
    var
        P: TestPage "HR Sub Modify";
        Row: Record "HR Logged Row";
        Trace: Codeunit "HR Trace";
        State: Text;
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to 3 do begin
            Row."No." := 'K00' + Format(I);
            Row.Insert();
        end;
        Trace.Take();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.SaveSave.Invoke();
    end;

    // A first view with a full load from its first row, then steps on the line that no rule serves: refused as before.
    [Test]
    procedure TypedValueAfterAFullLoadRefresh()
    var
        P: TestPage "HR Plain";
    begin
        SeedRows(21);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.NoCtl.SetValue('K001A');
    end;

    [Test]
    procedure NewNewAfterAFullLoadRefresh()
    var
        P: TestPage "HR Plain";
    begin
        SeedRows(21);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.New();
        P.New();
    end;

    local procedure SeedRows(Count: Integer)
    var
        Row: Record "HR Row";
        Trace: Codeunit "HR Trace";
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Batch := 1;
        for I := 1 to Count do begin
            Row."No." := 'K' + Format(100 + I);
            Row.Insert();
        end;
        Trace.Take();
    end;

    local procedure Stored(): Text
    var
        Row: Record "HR Row";
        Rows: Integer;
    begin
        Rows := Row.Count();
        if not Row.Get('K001A') then
            exit(Format(Rows) + ';none');
        exit(Format(Rows) + ';' + Format(Row.Batch) + '/' + Row.Note + '/' + Format(Row.Kind));
    end;

    local procedure StoredLogged(): Text
    var
        Row: Record "HR Logged Row";
        Rows: Integer;
    begin
        Rows := Row.Count();
        if not Row.Get('K001A') then
            exit(Format(Rows) + ';none');
        exit(Format(Rows) + ';' + Format(Row.Batch) + '/' + Row.Note + '/' + Format(Row.Kind));
    end;
}

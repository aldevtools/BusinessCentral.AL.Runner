codeunit 50122 "MC Tests 12"
{
    Subtype = Test;

    local procedure Seed(Res: Text)
    var
        Row: Record "MC Row";
        Other: Record "MC Other";
        Log: Codeunit "MC Log";
    begin
        Row.DeleteAll();
        Row."Code" := 'R1';
        Row.Name := 'start';
        Row.Insert(false);
        Other.DeleteAll();
        Other."Code" := 'X';
        Other.Insert();
        Commit();
        Log.Reset(Res);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MC Card N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    [Test]
    procedure TC_Card_N_N_CLEAN_V()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('good');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_N_FAIL_V()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_N_CLEAN_VV()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.View().Invoke();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('good');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_N_FAIL_VV()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.View().Invoke();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_N_CLEAN_VEV()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.Edit().Invoke();
        P.View().Invoke();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('good');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_N_FAIL_VEV()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenView();
        P.Edit().Invoke();
        P.View().Invoke();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryRead(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;
    [Test]
    procedure TC_List_N_C_DLG_SET_VVE()
    var
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
        P.OpenView();
        P.View().Invoke();
        P.Edit().Invoke();
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        Log.Note('prow=' + Log.Rows('N'));
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('N'));
        if TryReadList(P) then
            Log.Note('open=Y')
        else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [TryFunction]
    local procedure TryReadList(var P: TestPage "MC List N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;
}

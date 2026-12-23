codeunit 50121 "MC Tests 11"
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

    local procedure IsOpen_CardN(var P: TestPage "MC Card N"): Boolean
    begin
        exit(TryRead_CardN(P));
    end;

    [TryFunction]
    local procedure TryRead_CardN(var P: TestPage "MC Card N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_ListN(var P: TestPage "MC List N"): Boolean
    begin
        exit(TryRead_ListN(P));
    end;

    [TryFunction]
    local procedure TryRead_ListN(var P: TestPage "MC List N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_NoneN(var P: TestPage "MC None N"): Boolean
    begin
        exit(TryRead_NoneN(P));
    end;

    [TryFunction]
    local procedure TryRead_NoneN(var P: TestPage "MC None N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_PromptS(var P: TestPage "MC Prompt S"): Boolean
    begin
        exit(TryRead_PromptS(P));
    end;

    [TryFunction]
    local procedure TryRead_PromptS(var P: TestPage "MC Prompt S")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_StdN(var P: TestPage "MC Std N"): Boolean
    begin
        exit(TryRead_StdN(P));
    end;

    [TryFunction]
    local procedure TryRead_StdN(var P: TestPage "MC Std N")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    [Test]
    procedure TC_Card_N_N_TF_SET_V()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('TF');
        P.OpenView();
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('BAD');
        Log.Take();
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
        if IsOpen_CardN(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Name.SetValue('good');
                Commit();
                Error('NOERR');
            end;
            Log.Note('fix=' + Log.Err() + ' ' + Log.Take());
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('N'));
            if IsOpen_CardN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;
}

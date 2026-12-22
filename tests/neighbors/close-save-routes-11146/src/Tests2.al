codeunit 50112 "MC Tests 2"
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

    local procedure IsOpen_ApiN(var P: TestPage "MC Api N"): Boolean
    begin
        exit(TryRead_ApiN(P));
    end;

    [TryFunction]
    local procedure TryRead_ApiN(var P: TestPage "MC Api N")
    var
        V: Text;
    begin
        V := P.Name.Value();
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

    local procedure IsOpen_CardS(var P: TestPage "MC Card S"): Boolean
    begin
        exit(TryRead_CardS(P));
    end;

    [TryFunction]
    local procedure TryRead_CardS(var P: TestPage "MC Card S")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_CardT(var P: TestPage "MC Card T"): Boolean
    begin
        exit(TryRead_CardT(P));
    end;

    [TryFunction]
    local procedure TryRead_CardT(var P: TestPage "MC Card T")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_DlgN(var P: TestPage "MC Dlg N"): Boolean
    begin
        exit(TryRead_DlgN(P));
    end;

    [TryFunction]
    local procedure TryRead_DlgN(var P: TestPage "MC Dlg N")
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

    local procedure IsOpen_ListS(var P: TestPage "MC List S"): Boolean
    begin
        exit(TryRead_ListS(P));
    end;

    [TryFunction]
    local procedure TryRead_ListS(var P: TestPage "MC List S")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_ListT(var P: TestPage "MC List T"): Boolean
    begin
        exit(TryRead_ListT(P));
    end;

    [TryFunction]
    local procedure TryRead_ListT(var P: TestPage "MC List T")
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
    procedure OK_Prompt_S_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Prompt S";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.Name.SetValue('BAD');
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.OK().Invoke();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('S'));
        if IsOpen_PromptS(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('S'));
            if IsOpen_PromptS(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_D_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Take();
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

    [Test]
    procedure OK_Card_N_D_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.OK().Invoke();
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

    [Test]
    procedure ACT_Card_N_D_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.DoClose.Invoke();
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

    [ModalPageHandler]
    procedure H_MOK_Card_N_D_OK_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.OK().Invoke();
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
    end;
    [ModalPageHandler]
    procedure H_MCA_Card_N_D_OK_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Cancel().Invoke();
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
    end;
    [Test]
    procedure TC_List_N_D_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Take();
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
        if IsOpen_ListN(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('N'));
            if IsOpen_ListN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Std_N_D_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Std N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
        Row.Get('R1');
        Row.Delete(false);
        Commit();
        Log.Take();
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
        if IsOpen_StdN(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('N'));
            if IsOpen_StdN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_C_TF_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('TF');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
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

    [Test]
    procedure TC_Card_N_C_EXISTS_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('EXISTS');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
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

    [Test]
    procedure TC_Card_N_C_EMPTY_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('EMPTY');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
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

    [Test]
    procedure OK_Card_N_C_TF_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('TF');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.OK().Invoke();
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

    [Test]
    procedure OK_Card_N_C_EMPTY_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('EMPTY');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.OK().Invoke();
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

    [Test]
    procedure TC_Card_S_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card S";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.Name.SetValue('BAD');
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('S'));
        if IsOpen_CardS(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('S'));
            if IsOpen_CardS(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_T_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card T";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.Name.SetValue('BAD');
        Log.Take();
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
        Log.Note('row=' + Log.Rows('T'));
        if IsOpen_CardT(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P.Close();
                Commit();
                Error('NOERR');
            end;
            Log.Note('err2=' + Log.Err());
            Log.Note('trg2=' + Log.Take());
            Log.Note('row2=' + Log.Rows('T'));
            if IsOpen_CardT(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

}

codeunit 50115 "MC Tests 5"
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

    local procedure IsOpen_DlgS(var P: TestPage "MC Dlg S"): Boolean
    begin
        exit(TryRead_DlgS(P));
    end;

    [TryFunction]
    local procedure TryRead_DlgS(var P: TestPage "MC Dlg S")
    var
        V: Text;
    begin
        V := P.Name.Value();
    end;

    local procedure IsOpen_DlgT(var P: TestPage "MC Dlg T"): Boolean
    begin
        exit(TryRead_DlgT(P));
    end;

    [TryFunction]
    local procedure TryRead_DlgT(var P: TestPage "MC Dlg T")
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
    procedure ACT_Card_N_I_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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

    [Test]
    procedure ACT_Dlg_N_I_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Dlg N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_DlgN(P) then begin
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
            if IsOpen_DlgN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [ModalPageHandler]
    procedure H_MOK_Card_N_I_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('BAD');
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
    procedure H_MOK_Dlg_N_I_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_DlgN(P) then begin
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
            if IsOpen_DlgN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [ModalPageHandler]
    procedure H_MCA_Card_N_I_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('BAD');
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
    [ModalPageHandler]
    procedure H_MCA_Dlg_N_I_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_DlgN(P) then begin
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
            if IsOpen_DlgN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [Test]
    procedure TC_None_N_I_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC None N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_NoneN(P) then begin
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
            if IsOpen_NoneN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure OK_List_N_I_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure OK_None_N_I_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC None N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_NoneN(P) then begin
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
            if IsOpen_NoneN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_Card_N_I_TF_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('TF');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure TC_Card_N_I_EXISTS_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('EXISTS');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure TC_Card_N_I_EMPTY_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('EMPTY');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure TC_List_N_I_DLG_SET_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
                P."Code".SetValue('GOOD');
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
    procedure TC_List_N_I_TF_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('TF');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure TC_List_N_I_TF_SET_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('TF');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
                P."Code".SetValue('GOOD');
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
    procedure TC_List_N_I_EMPTY_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('EMPTY');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
    procedure TC_List_N_I_EMPTY_SET_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('EMPTY');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
                P."Code".SetValue('GOOD');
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
    procedure TC_Card_N_I_DLG_SET_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Card N";
    begin
        Seed('DLG');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
                P."Code".SetValue('GOOD');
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

    [Test]
    procedure TC_None_N_I_EXISTS_SET_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC None N";
    begin
        Seed('EXISTS');
        P.OpenEdit();
        P.New();
        P."Code".SetValue('BAD');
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
        if IsOpen_NoneN(P) then begin
            Log.Note('open=Y');
            asserterror
            begin
                P."Code".SetValue('GOOD');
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
            if IsOpen_NoneN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    procedure TC_List_N_I_DLG_SET_V()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
        P.OpenView();
        P.New();
        P."Code".SetValue('BAD');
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
                P."Code".SetValue('GOOD');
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
    [HandlerFunctions('H_MOKR_Card_N_C_DLG_NONE_E')]
    procedure MOKR_Card_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('DLG');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Card N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;

    [ModalPageHandler]
    procedure H_MOKR_Card_N_C_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    end;
    [ModalPageHandler]
    procedure H_MOKR_List_N_C_DLG_NONE_E(var P: TestPage "MC List N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    end;
    [ModalPageHandler]
    procedure H_MOKR_Dlg_N_C_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    end;
    [ModalPageHandler]
    procedure H_MOKR_Card_N_C_TF_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    end;
    [Test]
    [HandlerFunctions('H_MOKR_Card_N_C_EMPTY_NONE_E')]
    procedure MOKR_Card_N_C_EMPTY_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('EMPTY');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Card N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;

    [ModalPageHandler]
    procedure H_MOKR_Card_N_C_EMPTY_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    end;
    [ModalPageHandler]
    procedure H_MOKR_Card_N_I_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('BAD');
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
    end;
}
}

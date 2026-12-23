codeunit 50111 "MC Tests 1"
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
    procedure ACT_Dlg_N_C_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Dlg N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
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

    [Test]
    procedure ACT_Dlg_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Dlg N";
    begin
        Seed('DLG');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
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
    procedure H_MOK_Card_N_C_OK_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
    procedure H_MOK_Card_N_C_DLG_NONE_E(var P: TestPage "MC Card N")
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
    procedure H_MOK_Card_N_N_OK_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('new');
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
    procedure H_MOK_Card_N_N_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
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
    procedure H_MOK_Dlg_N_C_OK_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
    procedure H_MOK_Dlg_N_C_DLG_NONE_E(var P: TestPage "MC Dlg N")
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
    procedure H_MOK_Dlg_N_N_OK_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('new');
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
    procedure H_MOK_Dlg_N_N_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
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
    [HandlerFunctions('H_MOK_Api_N_C_OK_NONE_E')]
    procedure MOK_Api_N_C_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Api N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;

    [ModalPageHandler]
    procedure H_MOK_Api_N_C_OK_NONE_E(var P: TestPage "MC Api N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [ModalPageHandler]
    procedure H_MOK_Api_N_C_DLG_NONE_E(var P: TestPage "MC Api N")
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
        Log.Note('row=' + Log.Rows('N'));
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [Test]
    [HandlerFunctions('H_MOK_Api_N_N_OK_NONE_E')]
    procedure MOK_Api_N_N_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Api N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;

    [ModalPageHandler]
    procedure H_MOK_Api_N_N_OK_NONE_E(var P: TestPage "MC Api N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
        P.Name.SetValue('new');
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
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [ModalPageHandler]
    procedure H_MOK_Api_N_N_DLG_NONE_E(var P: TestPage "MC Api N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.New();
        P."Code".SetValue('N1');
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
        Log.Note('row=' + Log.Rows('N'));
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [ModalPageHandler]
    procedure H_MCA_Card_N_C_OK_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
    [HandlerFunctions('H_MCA_Card_N_C_DLG_NONE_E')]
    procedure MCA_Card_N_C_DLG_NONE_E()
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
    procedure H_MCA_Card_N_C_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
    procedure H_MCA_Dlg_N_C_OK_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
    [ModalPageHandler]
    procedure H_MCA_Dlg_N_C_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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

    [ModalPageHandler]
    procedure H_MCA_Api_N_C_OK_NONE_E(var P: TestPage "MC Api N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('new');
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
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure H_MCA_Api_N_C_DLG_NONE_E(var P: TestPage "MC Api N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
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
        if IsOpen_ApiN(P) then begin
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
            if IsOpen_ApiN(P) then
                Log.Note('open2=Y')
            else
                Log.Note('open2=N');
        end else
            Log.Note('open=N');
        ClearLastError();
    end;
    [Test]
    procedure TC_List_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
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
    procedure OK_List_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC List N";
    begin
        Seed('DLG');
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

    [ModalPageHandler]
    procedure H_MOK_List_N_C_DLG_NONE_E(var P: TestPage "MC List N")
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
    end;
    [Test]
    procedure TC_List_N_C_OK_NONE_E()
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
    procedure TC_Std_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Std N";
    begin
        Seed('DLG');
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
    procedure OK_Std_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Std N";
    begin
        Seed('DLG');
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
    procedure CANCEL_Std_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Std N";
    begin
        Seed('DLG');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
        Log.Take();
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
    procedure ACT_Std_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC Std N";
    begin
        Seed('DLG');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('BAD');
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

    [ModalPageHandler]
    procedure H_MOK_Std_N_C_DLG_NONE_E(var P: TestPage "MC Std N")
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
    end;
    [Test]
    procedure TC_None_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC None N";
    begin
        Seed('DLG');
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

    [ModalPageHandler]
    procedure H_MOK_None_N_C_DLG_NONE_E(var P: TestPage "MC None N")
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
    end;
    [Test]
    procedure TC_None_N_C_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
        P: TestPage "MC None N";
    begin
        Seed('');
        P.OpenEdit();
        Row.Get('R1');
        P.GoToRecord(Row);
        P.Name.SetValue('new');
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
    procedure TC_Prompt_S_C_DLG_NONE_E()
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
            P.Close();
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
    [HandlerFunctions('H_MCA_Api_N_C_OK_NONE_E')]
    procedure MCA_Api_N_C_OK_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Api N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;

    [Test]
    [HandlerFunctions('H_MCA_Api_N_C_DLG_NONE_E')]
    procedure MCA_Api_N_C_DLG_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('DLG');
        Row.Get('R1');
        ClearLastError();
        asserterror
        begin
            Page.RunModal(Page::"MC Api N", Row);
            Commit();
            Error('NOERR');
        end;
        Log.Note('modal=' + Log.Err());
        Log.Note('mtrg=' + Log.Take());
        Log.Note('mrow=' + Log.Rows('N'));
        Error('OBS ' + Log.AllNotes());
    end;
}

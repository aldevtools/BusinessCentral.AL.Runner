codeunit 50116 "MC Tests 6"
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

    [Test]
    [HandlerFunctions('H_MTCR_Card_N_C_DLG_NONE_E')]
    procedure MTCR_Card_N_C_DLG_NONE_E()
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
    procedure H_MTCR_Card_N_C_DLG_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
    [ModalPageHandler]
    procedure H_MTCR_List_N_C_DLG_NONE_E(var P: TestPage "MC List N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
    [ModalPageHandler]
    procedure H_MTCR_Dlg_N_C_DLG_NONE_E(var P: TestPage "MC Dlg N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
    [Test]
    [HandlerFunctions('H_MTCR_Card_N_C_TF_NONE_E')]
    procedure MTCR_Card_N_C_TF_NONE_E()
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        Seed('TF');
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
    procedure H_MTCR_Card_N_C_TF_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
    [Test]
    [HandlerFunctions('H_MTCR_Card_N_C_EMPTY_NONE_E')]
    procedure MTCR_Card_N_C_EMPTY_NONE_E()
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
    procedure H_MTCR_Card_N_C_EMPTY_NONE_E(var P: TestPage "MC Card N")
    var
        Row: Record "MC Row";
        Log: Codeunit "MC Log";
    begin
        P.Name.SetValue('BAD');
        Log.Note('pre=' + Log.Take());
        ClearLastError();
        asserterror
        begin
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
    [ModalPageHandler]
    procedure H_MTCR_Card_N_I_DLG_NONE_E(var P: TestPage "MC Card N")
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
            P.Close();
            Commit();
            Error('NOERR');
        end;
        Log.Note('err=' + Log.Err());
        Log.Note('trg=' + Log.Take());
    end;
}
}

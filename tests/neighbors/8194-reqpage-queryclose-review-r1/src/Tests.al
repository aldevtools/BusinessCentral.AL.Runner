
codeunit 78602 "OB Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_Cancel()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_Cancel', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_CaughtThenOk()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('caught-then-ok');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_CaughtThenOk', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_CaughtNoClearThenOk()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('caught-noclear-then-ok');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_CaughtNoClearThenOk', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ValidateError()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_ValidateError', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'TestValidation', 'Validation error for Field: F1,  Message = ''You must specify a value.''', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_DirectError()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('direct-error');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_DirectError', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'Dialog', 'Handler failed on purpose.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_TextUncaught()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('text-uncaught');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_TextUncaught', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel', 'TestValidation', 'Validation error for Field: F1,  Message = ''Your entry of ''abc'' is not an acceptable value for ''F1''. The format of the Date ''abc'' does not match your ', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_TextCaughtThenOk()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('text-caught-then-ok');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_TextCaughtThenOk', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ValueAssignOk()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('value-assign-ok');
        Report.Run(Report::"OB Base");
        Log.Expect('Base_ValueAssignOk', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ValueAssignErr()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('value-assign-err');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_ValueAssignErr', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'TestValidation', 'Validation error for Field: F1,  Message = ''You must specify a value.''', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ErrorInProc()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-in-proc');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_ErrorInProc', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'Dialog', 'Handler failed on purpose.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_OkInsert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_OkInsert', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_OkInsertCommit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_OkInsertCommit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_CancelInsert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_CancelInsert', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_CancelInsertCommit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_CancelInsertCommit', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ErrorInsert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_ErrorInsert', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_ErrorInsertCommit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Base_ErrorInsertCommit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_OkLang1031()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        GlobalLanguage(1031);
        Report.Run(Report::"OB Base");
        Log.Expect('Base_OkLang1031', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'Die Seite kann zu diesem Zeitpunkt nicht geschlossen werden.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Base_OkLang1033()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        GlobalLanguage(1033);
        Report.Run(Report::"OB Base");
        Log.Expect('Base_OkLang1033', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_ok_insert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_ok_insert', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_ok_insert_commit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_ok_insert_commit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_cancel_insert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_cancel_insert', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_cancel_insert_commit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_cancel_insert_commit', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_ok_commit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-commit');
        Report.Run(Report::"OB Base");
        Log.Expect('Tx_ok_commit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_error_insert()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-insert');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_error_insert', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_error_insert_commit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-insert-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_error_insert_commit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'DB:BWTMissing', 'A transaction must be started before changes can be made to the database.', '0');
    end;

    [Test]
    [HandlerFunctions('HBase')]
    procedure Tx_error_commit()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('error-commit');
        asserterror Report.Run(Report::"OB Base");
        Log.Expect('Tx_error_commit', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'Dialog', 'Handler failed on purpose.', '0');
    end;

    [Test]
    [HandlerFunctions('HText')]
    procedure Text_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB Text");
        Log.Expect('Text_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HText')]
    procedure Text_ValidateError()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"OB Text");
        Log.Expect('Text_ValidateError', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'TestValidation', 'Validation error for Field: F1,  Message = ''You must specify a value.''', '0');
    end;

    [Test]
    [HandlerFunctions('HOpenSets')]
    procedure OpenSets_OkOnly()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok-only');
        Report.Run(Report::"OB OpenSets");
        Log.Expect('OpenSets_OkOnly', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HOpenSets')]
    procedure OpenSets_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB OpenSets");
        Log.Expect('OpenSets_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HQcpWrites')]
    procedure QcpWrites_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB QcpWrites");
        Log.Expect('QcpWrites_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > state=qcp-ran-Cancel > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HQcpWrites')]
    procedure QcpWrites_Cancel()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel');
        Report.Run(Report::"OB QcpWrites");
        Log.Expect('QcpWrites_Cancel', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > state=qcp-ran-Cancel > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HQcpWrites')]
    procedure QcpWrites_DirectError()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('direct-error');
        asserterror Report.Run(Report::"OB QcpWrites");
        Log.Expect('QcpWrites_DirectError', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'Dialog', 'Handler failed on purpose.', '0');
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure Two_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB Two");
        Log.Expect('Two_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure Two_Cancel()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel');
        Report.Run(Report::"OB Two");
        Log.Expect('Two_Cancel', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure Two_DirectError()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('direct-error');
        asserterror Report.Run(Report::"OB Two");
        Log.Expect('Two_DirectError', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel', 'Dialog', 'Handler failed on purpose.', '0');
    end;

    [Test]
    [HandlerFunctions('HData')]
    procedure Data_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB Data");
        Log.Expect('Data_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnAfterGetRecord > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HData')]
    procedure Data_Cancel()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel');
        Report.Run(Report::"OB Data");
        Log.Expect('Data_Cancel', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > OnAfterGetRecord > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HRepExt')]
    procedure RepExt_Ok()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('ok');
        Report.Run(Report::"OB RepExt");
        Log.Expect('RepExt_Ok', Format(Row.Count()), 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > ExtOnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [Test]
    [HandlerFunctions('HRepExt')]
    procedure RepExt_Cancel()
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Row.DeleteAll();
        Commit();
        Log.Reset('cancel');
        Report.Run(Report::"OB RepExt");
        Log.Expect('RepExt_Cancel', Format(Row.Count()), 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > ExtOnPreReport > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.', '0');
    end;

    [RequestPageHandler]
    procedure HBase(var RP: TestRequestPage "OB Base")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HText(var RP: TestRequestPage "OB Text")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue('');
            'direct-error':
                begin
                    RP.F1.SetValue('x');
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('');
                    ClearLastError();
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue('');
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format('x');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format('');
            'error-in-proc':
                begin
                    RP.F1.SetValue('x');
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue('x');
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue('x');
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue('x');
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue('x');
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HOpenSets(var RP: TestRequestPage "OB OpenSets")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HQcpWrites(var RP: TestRequestPage "OB QcpWrites")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HTwo(var RP: TestRequestPage "OB Two")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HData(var RP: TestRequestPage "OB Data")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HRepExt(var RP: TestRequestPage "OB RepExt")
    var
        Log: Codeunit "OB Log";
        Row: Record "OB Row";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'validate-error':
                RP.F1.SetValue(0D);
            'direct-error':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'caught-noclear-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-uncaught':
                RP.F1.SetValue('abc');
            'text-caught-then-ok':
                begin
                    asserterror RP.F1.SetValue('abc');
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-ok':
                begin
                    RP.F1.Value := Format(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'value-assign-err':
                RP.F1.Value := Format(0D);
            'error-in-proc':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RaiseIt();
                end;
            'ok-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('OK returned');
                end;
            'ok-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('OK returned');
                end;
            'cancel-insert':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Log.Add('Cancel returned');
                end;
            'cancel-insert-commit':
                begin
                    RP.Cancel().Invoke();
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Log.Add('Cancel returned');
                end;
            'ok-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Commit();
                    Log.Add('OK returned');
                end;
            'error-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Commit();
                    Error('Handler failed on purpose.');
                end;
            'error-insert':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Error('Handler failed on purpose.');
                end;
            'error-insert-commit':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    Row.Id := 1;
                    Row.Insert();
                    Commit();
                    Error('Handler failed on purpose.');
                end;
        end;
    end;

    local procedure RaiseIt()
    begin
        Error('Handler failed on purpose.');
    end;
}

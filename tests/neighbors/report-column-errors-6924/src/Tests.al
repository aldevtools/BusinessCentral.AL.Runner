codeunit 72711 "NB6924 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Holder: Record "NB6924 Blob" temporary;

    local procedure Initialize(Mode: Integer)
    var
        Row: Record "NB6924 Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Mode := Mode;
        Row.Insert();
        ClearLastError();
    end;

    [TryFunction]
    local procedure TrySaveAs(ReportId: Integer)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
    end;

    [TryFunction]
    local procedure TrySaveAsOk(ReportId: Integer; var Ok: Boolean)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
    end;

    [TryFunction]
    local procedure TrySaveAsPdf(ReportId: Integer)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', ReportFormat::Pdf, OutStr);
    end;

    [TryFunction]
    local procedure TrySaveAsParams(ReportId: Integer)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters></ReportParameters>', ReportFormat::Xml, OutStr);
    end;

    [TryFunction]
    local procedure TrySaveAsVar()
    var
        Rep: Report "NB6924 Direct";
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
    end;

    [TryFunction]
    local procedure TryNested(ReportId: Integer)
    begin
        if not TrySaveAs(ReportId) then
            Error(GetLastErrorText());
    end;

    // The wrapped text and code of the cells, or (no fragment) a run that raised nothing.
    local procedure Check(Ok: Boolean; Column: Text; Fragment: Text)
    begin
        if Fragment = '' then begin
            if not Ok then
                Error('no error expected, got: %1', GetLastErrorText());
            exit;
        end;
        if Ok then
            Error('an error was expected');
        if GetLastErrorCode() <> 'ReportSourceExpression' then
            Error('code %1', GetLastErrorCode());
        if not GetLastErrorText().StartsWith('The SourceExpr for report control ''' + Column + ''' is not valid. The following error occurred: ') then
            Error('text %1', GetLastErrorText());
        if StrPos(GetLastErrorText(), Fragment) = 0 then
            Error('message %1', GetLastErrorText());
    end;

    [Test]
    procedure Direct_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Report Id must have a value in NB6924 Row');
    end;

    [Test]
    procedure Direct_ErrorEmpty_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(6);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Exception of type');
    end;

    [Test]
    procedure Direct_GetNotFound_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(4);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'does not exist');
    end;

    [Test]
    procedure Direct_FieldError_TryOk()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(3);
        Ok := TrySaveAsOk(Report::"NB6924 Direct", Saved);
        if not Ok then
            Error('the TryFunction raised: ' + GetLastErrorText());
        if Saved then
            Error('SaveAs answered Yes');
        Check(false, 'Val', 'must be set');
    end;

    [Test]
    procedure ViaTable_ErrorLabel_TryOk()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(2);
        Ok := TrySaveAsOk(Report::"NB6924 Via Table", Saved);
        if not Ok then
            Error('the TryFunction raised: ' + GetLastErrorText());
        if Saved then
            Error('SaveAs answered Yes');
        Check(false, 'Title', 'Column source failed for 1');
    end;

    [Test]
    procedure ViaTable_DivByZero_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(5);
        Ok := TrySaveAs(Report::"NB6924 Via Table");
        Check(Ok, 'Title', 'Attempted to divide by zero');
    end;

    [Test]
    procedure Direct_TestFieldWithValue_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(7);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'must be equal');
    end;

    [Test]
    procedure Direct_ErrorLiteral_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(8);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Literal text');
    end;

    [Test]
    procedure Direct_ErrorGlobalText_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(9);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Global text');
    end;

    [Test]
    procedure Direct_ErrorInfo_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(10);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Info text');
    end;

    [Test]
    procedure Inline_DivByZero_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(0);
        Ok := TrySaveAs(Report::"NB6924 Inline");
        Check(Ok, 'Val', 'Attempted to divide by zero');
    end;

    [Test]
    procedure CodeunitCall_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Codeunit Call");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure ItemRecordCall_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Item Record Call");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure WriteFirst_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Write First");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure ExtBase_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Ext Base");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure NoLayout_TestField_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 No Layout");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_ByVariable_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAsVar();
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_Pdf_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAsPdf(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_Params_Try()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TrySaveAsParams(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_NestedTry()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Ok := TryNested(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_Asserterror()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        asserterror Report.SaveAs(Report::"NB6924 Direct", '', ReportFormat::Xml, OutStr);
        Check(false, 'Val', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_TestField_NoCatcher()
    var
        Ok: Boolean;
        Saved: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(1);
        Saved := Report.SaveAs(Report::"NB6924 Direct", '', ReportFormat::Xml, OutStr);
        Check(Saved, 'Val', 'Report Id must have a value');
    end;

    local procedure InitializeTwoRows(Mode: Integer)
    var
        Row: Record "NB6924 Row";
    begin
        Initialize(0);
        Row.Init();
        Row.Id := 2;
        Row.Mode := Mode;
        Row.Insert();
    end;

    [Test]
    procedure Direct_FieldErrorNoText_Try()
    var
        Ok: Boolean;
    begin
        Initialize(11);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Report Id must not be 0');
    end;

    [Test]
    procedure Direct_WriteInColumn_Try()
    var
        Ok: Boolean;
        Row: Record "NB6924 Row";
    begin
        Initialize(12);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Failed after write');
        if not Row.Get(700) then
            Error('the write of the column source is gone');
    end;

    [Test]
    procedure Direct_LaterRow_Try()
    var
        Ok: Boolean;
    begin
        InitializeTwoRows(13);
        Ok := TrySaveAs(Report::"NB6924 Direct");
        Check(Ok, 'Val', 'Failed on row 2');
    end;

    [Test]
    procedure ExtColumn_Try()
    var
        Ok: Boolean;
    begin
        Initialize(1);
        Ok := TrySaveAs(Report::"NB6924 Ext Plain");
        Check(Ok, 'ExtVal', 'Report Id must have a value');
    end;

    [Test]
    procedure Direct_Run_Asserterror()
    var
        Row: Record "NB6924 Row";
    begin
        Initialize(2);
        asserterror Report.Run(Report::"NB6924 Direct", false, false, Row);
        Check(false, 'Val', 'Column source failed for 1');
    end;

    [Test]
    procedure Direct_Execute_Asserterror()
    begin
        Initialize(2);
        asserterror Report.Execute(Report::"NB6924 Direct", '');
        Check(false, 'Val', 'Column source failed for 1');
    end;

    [Test]
    procedure Direct_BoolResult_NoTryFunction()
    var
        Ok: Boolean;
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(2);
        Ok := Report.SaveAs(Report::"NB6924 Direct", '', ReportFormat::Xml, OutStr);
        Check(Ok, 'Val', 'Column source failed for 1');
    end;

    [Test]
    procedure Direct_ErrorLiteral_Asserterror_Stmt()
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        Initialize(8);
        asserterror Report.SaveAs(Report::"NB6924 Direct", '', ReportFormat::Xml, OutStr);
        Check(false, 'Val', 'Literal text');
    end;
}

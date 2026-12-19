codeunit 72712 "NB6924 Refused Tests"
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
}

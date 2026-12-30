// Shapes next to the served ones: none of them may answer differently than main does.
codeunit 50113 "P Ready Neighbors"
{
    Subtype = Test;

    var
        Sub: Codeunit "P Ready Sub";

    local procedure Start()
    var
        Log: Codeunit "P Ready Log";
    begin
        Clear(Sub);
        BindSubscription(Sub);
        Log.Reset(0);
    end;

    // Saves that produce no document: no event and no output. First in this codeunit, before any refused test.
    local procedure NotRaised(Rep: Integer; Fmt: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        Log: Codeunit "P Ready Log";
        O: OutStream;
    begin
        Start();
        TempBlob.CreateOutStream(O);
        if Report.SaveAs(Rep, '', Fmt, O) then
            Error('answered true');
        if (Log.GetCalls() <> 0) or TempBlob.HasValue() then
            Error('calls %1', Log.GetCalls());
    end;

    [Test] procedure N_Processing_Xml() begin NotRaised(50114, ReportFormat::Xml); end;
    [Test] procedure N_Rdlc_Html() begin NotRaised(50111, ReportFormat::Html); end;
    [Test] procedure N_Excel_Pdf() begin NotRaised(50113, ReportFormat::Pdf); end;
    [Test] procedure N_NoLayout_Pdf() begin NotRaised(50110, ReportFormat::Pdf); end;
    [Test] procedure N_NoLayout_Word() begin NotRaised(50110, ReportFormat::Word); end;

    // The refusal of a rendered save with parameters comes after the run now: asserterror must not catch it.
    [Test]
    procedure N_Rdlc_Pdf_Parameters_AssertError()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Start();
        TempBlob.CreateOutStream(O);
        asserterror Report.SaveAs(50111, Parameters(), ReportFormat::Pdf, O);
    end;

    [Test]
    procedure N_Rdlc_Pdf_Record_AssertError()
    var
        TempBlob: Codeunit "Temp Blob";
        Ref: RecordRef;
        O: OutStream;
    begin
        Start();
        Ref.Open(Database::Integer);
        TempBlob.CreateOutStream(O);
        asserterror Report.SaveAs(50111, '', ReportFormat::Pdf, O, Ref);
    end;

    [Test]
    procedure N_NoLayout_Xml_Parameters()
    var
        TempBlob: Codeunit "Temp Blob";
        Log: Codeunit "P Ready Log";
        O: OutStream;
    begin
        Start();
        TempBlob.CreateOutStream(O);
        Report.SaveAs(50110, Parameters(), ReportFormat::Xml, O);
        if Log.GetCalls() <> 0 then
            Error('calls %1', Log.GetCalls());
    end;

    [Test]
    procedure N_Word_Run()
    begin
        Start();
        Report.Run(50112, false);
    end;

    local procedure Parameters(): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="P Rdlc" id="50111"><DataItems /></ReportParameters>');
    end;
}

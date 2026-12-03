codeunit 97272 "NBX Tests"
{
    Subtype = Test;

    var
        GlobalRep: Report "NBX Word Rpt";
        UnusedGlobalRep: Report "NBX Word Rpt";

    local procedure Check(Got: Text; Expected: Text)
    var
        Mode: Codeunit "NBX Mode";
    begin
        Mode.Set(0);
        if Got <> Expected then
            Error('expected %1 but was %2', Expected, Got);
    end;

    local procedure Answer(Ok: Boolean): Text
    begin
        exit('ok=' + Format(Ok) + ', last=' + GetLastErrorCode() + '/' + GetLastErrorText());
    end;

    // The issue's call: the result of Rep.SaveAs assigned, RDLC, the report's OnPreReport (SaveAs_RdlcExt_BaseOnPreReport_VariableAssigned_Pdf).
    [Test]
    procedure Rdlc_BaseOnPreReport_VariableAssigned_Pdf_Measured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Rdlc Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Mode.Set(1);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Ok := Rep.SaveAs('', ReportFormat::Pdf, OutS);
        Check(Answer(Ok), 'ok=No, last=Dialog/X1');
    end;

    // The extension's OnPreReport, a report variable, Word (SaveAs_WordExt_ExtOnPreReport_Variable_SixCallForms).
    [Test]
    procedure Word_ExtOnPreReport_VariableBoolean_Word_Measured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Word, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // The extension's OnPreReport, the static form as a statement (SaveAs_RdlcExt_ExtOnPreReport_Static_SixCallForms).
    [Test]
    procedure Rdlc_ExtOnPreReport_StaticStatement_Xml_Measured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(5);
        TempRow.Data.CreateOutStream(OutS);
        asserterror Report.SaveAs(Report::"NBX Rdlc Rpt", '', ReportFormat::Xml, OutS);
        Check(GetLastErrorCode() + '/' + GetLastErrorText(), 'Dialog/X5');
    end;

    // The issue's exact call: an extension that only adds a column, a fresh report variable, the result assigned
    // (SaveAs_RdlcColExt_BaseOnPreReport_VariableAssigned_Pdf).
    [Test]
    procedure RdlcColExt_BaseOnPreReport_VariableAssigned_Pdf_Measured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Rdlc Col Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Mode.Set(1);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Ok := Rep.SaveAs('', ReportFormat::Pdf, OutS);
        Check(Answer(Ok), 'ok=No, last=Dialog/X1');
    end;

    // OnAfterGetRecord of the report: not a site the cells raise at with this extension.
    [Test]
    procedure Word_BaseOnAfterGetRecord_VariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(2);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X2');
    end;

    // The report variable was used before the save (a procedure call): not the fresh variable the cells save through.
    [Test]
    procedure Word_ExtOnPreReport_UsedVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Rep.Mark();
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // The report variable was used, then cleared before the save: Clear gives it a new instance, which no cell saves through.
    [Test]
    procedure Word_ExtOnPreReport_ClearedVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Rep.Mark();
        Clear(Rep);
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // The report variable was cleared before any use: no cell clears the variable before the save.
    [Test]
    procedure Word_ExtOnPreReport_ClearedUnusedVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Clear(Rep);
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // A global report variable, used, then reset by ClearAll before the save.
    [Test]
    procedure Word_ExtOnPreReport_ClearAllGlobalVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        GlobalRep.Mark();
        ClearAll();
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(GlobalRep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // The report variable was assigned another variable's unused instance before the save: the cells save through the
    // local's own instance.
    [Test]
    procedure Word_ExtOnPreReport_AssignedVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        OtherRep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Rep := OtherRep;
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    local procedure PassOn(var PassedRep: Report "NBX Word Rpt")
    begin
    end;

    // The report variable was handed to a procedure as a var argument before the save: no cell passes the variable on.
    [Test]
    procedure Word_ExtOnPreReport_VarPassedVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Word Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        PassOn(Rep);
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // A global report variable that nothing used: the cells save through a local the routine declares.
    [Test]
    procedure Word_ExtOnPreReport_UnusedGlobalVariableBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(UnusedGlobalRep.SaveAs('', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // An extension that adds a data item as well.
    [Test]
    procedure WordItemExt_ExtOnPreReport_StaticBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Report.SaveAs(Report::"NBX Item Rpt", '', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // An extension with an OnPostReport instead of an OnPreReport.
    [Test]
    procedure WordPostExt_ExtOnPostReport_StaticBoolean_Pdf_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(6);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Report.SaveAs(Report::"NBX Post Rpt", '', ReportFormat::Pdf, OutS)), 'ok=No, last=Dialog/X6');
    end;

    // An Excel layout with the same extension, as Xml.
    [Test]
    procedure ExcelExt_ExtOnPreReport_StaticBoolean_Xml_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(5);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Report.SaveAs(Report::"NBX Excel Rpt", '', ReportFormat::Xml, OutS)), 'ok=No, last=Dialog/X5');
    end;

    // The same report through a variable, with the error in OnAfterGetRecord: the variable form is measured for a
    // column-only extension only with the error in OnPreReport.
    [Test]
    procedure RdlcColExt_BaseOnAfterGetRecord_VariableBoolean_Xml_NotMeasured()
    var
        Mode: Codeunit "NBX Mode";
        Rep: Report "NBX Rdlc Col Rpt";
        TempRow: Record "NBX Row" temporary;
        OutS: OutStream;
    begin
        Mode.Set(2);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        Check(Answer(Rep.SaveAs('', ReportFormat::Xml, OutS)), 'ok=No, last=Dialog/X2');
    end;
}

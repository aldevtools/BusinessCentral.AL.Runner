// A start trigger that ends in something no cell of the corpus holds: an overflow, or CurrReport.Quit in the OnInit of the request page.
// The save then goes main's way: layout, format, record. The tests main refuses come last.
codeunit 50332 "SOR Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SOR Log";
        Mode: Codeunit "SOR Mode";
        TempOut: Record "SOR Other" temporary;
        OutS: OutStream;
        RecRef: RecordRef;
        V: Variant;

    local procedure Prepare(NewMode: Text)
    var
        Other: Record "SOR Other";
    begin
        Clear(TempOut);
        Clear(RecRef);
        RecRef.Open(Database::"SOR Other");
        V := Other;
        Mode.Set(NewMode);
        Log.Take();
        ClearLastError();
        TempOut.Data.CreateOutStream(OutS);
    end;

    // The reading of a call that returned. A call that raised ends the test with its own text.
    local procedure Finish(Answer: Text)
    begin
        Mode.Set('');
        Error('%1 [%2] written=%3 %4/%5', Answer, Log.Take(), TempOut.Data.Length > 0, GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_RefOther_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_RefOther_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_VariantRecord_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_VariantRecord_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_NoLayout_Pdf_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_RefOther_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_VariantRecord_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_RefOther_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_RefOther_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_VariantRecord_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Rdlc_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_RefOther_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_VariantRecord_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_VariantRecord_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_RefOther_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_RefOther_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init NoLayout";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Word_Pdf_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page overflow');
        asserterror First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9);
        First += GetLastErrorText() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_NoLayout_Pdf_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init NoLayout";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Word_Pdf_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page overflow');
        asserterror First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9);
        First += GetLastErrorText() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_RefOther_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_VariantRecord_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_VariantRecord_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoLayout";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_RefOther_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_RefOther_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init NoLayout";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Word_Pdf_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page quit');
        asserterror First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9);
        First += GetLastErrorText() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_SecondSave()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_NoLayout_Pdf_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init NoLayout";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Word_Pdf_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page quit');
        asserterror First := Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9);
        First += GetLastErrorText() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_SecondSave()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_ThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_ThenRun()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.UseRequestPage(false);
        SaveRpt.Run();
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_ClearThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_ClearThenSaveVariant()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Word_Pdf_RefOther_ThenExecute()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page overflow');
        asserterror SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        First := GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_ThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_ThenRun()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.UseRequestPage(false);
        SaveRpt.Run();
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_ClearThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_ClearThenSaveVariant()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page overflow');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Word_Pdf_VariantRecord_ThenExecute()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page overflow');
        asserterror SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        First := GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_ThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_ThenRun()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.UseRequestPage(false);
        SaveRpt.Run();
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_ClearThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_ClearThenSaveVariant()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Word_Pdf_RefOther_ThenExecute()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page quit');
        asserterror SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        First := GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_ThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_ThenRun()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.UseRequestPage(false);
        SaveRpt.Run();
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_ClearThenExecute()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_ClearThenSaveVariant()
    var
        SaveRpt: Report "SOR Init Rdlc";
        First: Text;
    begin
        Prepare('page quit');
        First := Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9) + GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        Clear(SaveRpt);
        Finish(First + Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Word_Pdf_VariantRecord_ThenExecute()
    var
        SaveRpt: Report "SOR Init";
        First: Text;
    begin
        Prepare('page quit');
        asserterror SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        First := GetLastErrorCode() + Log.Take() + '; ';
        // The cause of the error is gone when the variable is used again.
        Mode.Set('');
        SaveRpt.Execute('');
        Finish(First + 'ran');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_RefOther_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Rdlc_Html_VariantRecord_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Rdlc_Html_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Rdlc_Html_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init Rdlc";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;
}

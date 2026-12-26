// The shapes main refuses, then the shapes both refuse: a test after a refused one is flagged, so they come last.
codeunit 50323 "SOR Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SOR Log";
        TempOut: Record "SOR Other" temporary;
        OutS: OutStream;
        RecRef: RecordRef;
        V: Variant;

    // The argument, as a RecordRef or as a Variant.
    local procedure Prepare(Arg: Text)
    var
        Row: Record "SOR Row";
        Other: Record "SOR Other";
    begin
        Clear(V);
        Clear(RecRef);
        Clear(TempOut);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Txt := 'one';
        Row.Insert();
        Commit();
        case Arg of
            'RefOther':
                RecRef.Open(Database::"SOR Other");
            'RefOwn':
                RecRef.GetTable(Row);
            'RefAdded':
                RecRef.Open(Database::"SOR Added");
            'VariantRef':
                begin
                    RecRef.Open(Database::"SOR Other");
                    V := RecRef;
                end;
            'VariantRecord':
                V := Other;
            'VariantText':
                V := 'abc';
        end;
        Log.Take();
        ClearLastError();
        TempOut.Data.CreateOutStream(OutS);
    end;

    // The reading of a call that returned. A call that raised ends the test with its own text.
    local procedure Finish(Answer: Text)
    begin
        Error('%1 [%2] written=%3 %4/%5', Answer, Log.Take(), TempOut.Data.Length > 0, GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure Static_Word_Xml_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Word_Xml_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Word_Pdf_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Word_Pdf_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_NoLayout_Pdf_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_NoLayout_Pdf_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Extended_Xml_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Extended_Xml_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Processing_Xml_VariantText_Used()
    begin
        Prepare('VariantText');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Processing_Xml_VariantText_Statement()
    begin
        Prepare('VariantText');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Xml_VariantText_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Xml_VariantText_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Pdf_VariantText_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Pdf_VariantText_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_RefOther_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_RefOwn_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_RefAdded_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantRef_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantText_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantText_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_VariantText_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_VariantText_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Extended_Xml_VariantText_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Extended_Xml_VariantText_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Processing_Xml_VariantText_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantText');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Processing_Xml_VariantText_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantText');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_VariantRecord_AfterASave()
    var
        SaveRpt: Report "SOR Word";
        Saved: Boolean;
    begin
        Prepare('VariantRecord');
        Saved := SaveRpt.SaveAs('', ReportFormat::Xml, OutS);
        asserterror SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish(Format(Saved, 0, 9));
    end;

    [Test]
    procedure Word_Html_RefOther_Parameters()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Word", 'not xml', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Word_Xml_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Word_Xml_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Word_Xml_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Word_Xml_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Word_Pdf_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Word_Pdf_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Word_Pdf_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Word_Pdf_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Rdlc_Html_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Rdlc_Html_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_NoLayout_Pdf_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_NoLayout_Pdf_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_NoLayout_Pdf_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_NoLayout_Pdf_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Extended_Xml_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Extended_Xml_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Extended_Xml_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Extended_Xml_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Static_Processing_Xml_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Static_Processing_Xml_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Static_Processing_Xml_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Static_Processing_Xml_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Xml_RefClosed_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Xml_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Xml_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Xml_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Pdf_RefClosed_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Pdf_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Word_Pdf_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Word_Pdf_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_RefClosed_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_Rdlc_Html_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Rdlc_Html_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_RefClosed_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_RefClosed_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_NoLayout_Pdf_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Extended_Xml_RefClosed_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_Extended_Xml_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Extended_Xml_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Extended_Xml_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Processing_Xml_RefClosed_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Variable_Processing_Xml_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Variable_Processing_Xml_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Variable_Processing_Xml_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefOther_Subscriber()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('RefOther');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;
}

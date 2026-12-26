codeunit 50322 "SOR Variable Tests"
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
    procedure Word_Xml_RefOther_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefOther_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_RefOwn_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefOwn_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_RefAdded_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefAdded_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_VariantRef_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRef_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefOther_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefOther_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefOwn_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefOwn_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefAdded_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefAdded_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_VariantRef_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_VariantRef_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_VariantRecord_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Rdlc_Html_RefOther_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefOwn_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefAdded_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefClosed_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantRef_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantRecord_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOther_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOther_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefOwn_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOwn_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefAdded_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefAdded_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefClosed_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefClosed_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRef_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRef_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRecord_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefOther_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefOther_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefOwn_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefOwn_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefAdded_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefAdded_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_VariantRef_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_VariantRef_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_VariantRecord_Used()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR Extended";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefOther_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefOther');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefOther_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefOther');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefOwn_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefOwn');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefOwn_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefOwn');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefAdded_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefAdded');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefAdded_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefAdded');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefClosed_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefClosed');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefClosed_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('RefClosed');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantRef_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantRef');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantRef_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantRef');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantRecord_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantRecord');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantRecord_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantRecord');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantEmpty_Used()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantEmpty');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantEmpty_Statement()
    var
        SaveRpt: Report "SOR Processing";
    begin
        Prepare('VariantEmpty');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_VariantRecord_ThenASave()
    var
        SaveRpt: Report "SOR Word";
        Saved: Boolean;
    begin
        Prepare('VariantRecord');
        asserterror SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Saved := SaveRpt.SaveAs('', ReportFormat::Xml, OutS);
        Finish(Format(Saved, 0, 9));
    end;

    [Test]
    procedure Word_RefOther_ThenASave()
    var
        SaveRpt: Report "SOR Word";
        First: Boolean;
        Saved: Boolean;
    begin
        Prepare('RefOther');
        First := SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Saved := SaveRpt.SaveAs('', ReportFormat::Xml, OutS);
        Finish(Format(First, 0, 9) + Format(Saved, 0, 9));
    end;
}

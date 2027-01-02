codeunit 50321 "SOR Static Tests"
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
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefOther_Used()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Pdf_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Pdf_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Rdlc_Html_RefOther_Used()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure Rdlc_Html_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOther_Used()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoLayout_Pdf_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoLayout_Pdf_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefOther_Used()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Extended_Xml_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Extended_Xml_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR Extended", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefOther_Used()
    begin
        Prepare('RefOther');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefOther_Statement()
    begin
        Prepare('RefOther');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefOwn_Used()
    begin
        Prepare('RefOwn');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefOwn_Statement()
    begin
        Prepare('RefOwn');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefAdded_Used()
    begin
        Prepare('RefAdded');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefAdded_Statement()
    begin
        Prepare('RefAdded');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_RefClosed_Used()
    begin
        Prepare('RefClosed');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_RefClosed_Statement()
    begin
        Prepare('RefClosed');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantRef_Used()
    begin
        Prepare('VariantRef');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantRef_Statement()
    begin
        Prepare('VariantRef');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantRecord_Used()
    begin
        Prepare('VariantRecord');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantRecord_Statement()
    begin
        Prepare('VariantRecord');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Processing_Xml_VariantEmpty_Used()
    begin
        Prepare('VariantEmpty');
        Finish(Format(Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Processing_Xml_VariantEmpty_Statement()
    begin
        Prepare('VariantEmpty');
        Report.SaveAs(Report::"SOR Processing", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Word_Xml_RefOther_Filtered()
    var
        Other: Record "SOR Other";
        TempOther: Record "SOR Other" temporary;
        Row: Record "SOR Row";
    begin
        Prepare('');
        Other.SetRange(Id, 1);
        RecRef.GetTable(Other);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_RefOther_Temporary()
    var
        Other: Record "SOR Other";
        TempOther: Record "SOR Other" temporary;
        Row: Record "SOR Row";
    begin
        Prepare('');
        RecRef.GetTable(TempOther);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Filtered()
    var
        Other: Record "SOR Other";
        TempOther: Record "SOR Other" temporary;
        Row: Record "SOR Row";
    begin
        Prepare('');
        Row.SetRange(Id, 1);
        V := Row;
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Word_Xml_VariantRecord_Temporary()
    var
        Other: Record "SOR Other";
        TempOther: Record "SOR Other" temporary;
        Row: Record "SOR Row";
    begin
        Prepare('');
        V := TempOther;
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure Rdlc_Xml_RefOther_Subscriber()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('RefOther');
        BindSubscription(Subscriber);
        asserterror Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Xml, OutS, RecRef);
        Finish('raised');
    end;

    [Test]
    procedure Word_Xml_RefOther_PendingRow()
    var
        Row: Record "SOR Row";
        Saved: Boolean;
    begin
        Prepare('RefOther');
        Row.Id := 2;
        Row.Insert();
        Saved := Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish(Format(Saved, 0, 9) + Format(Row.Count()));
    end;
}

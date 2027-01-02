// A subscriber the test can see, for each event a save raises: where BC would call it and this runtime does not, main keeps its answer.
// The refused ones come last: a test after a refused one is flagged.
codeunit 50325 "SOR Subscriber Tests"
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
    procedure Xml_Word_Ready_Used()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Xml_Word_Substitute_Used()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Xml_NoLayout_Substitute_Used()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Pdf_Word_ReportManagement_Used()
    var
        Management: Codeunit ReportManagement;
    begin
        Prepare('');
        Clear(Management);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Html_Rdlc_Ready_Used()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Pdf_NoLayout_Ready_Used()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Xml_Word_Ready_Statement()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Xml_Word_Substitute_Statement()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Xml_NoLayout_Substitute_Statement()
    var
        Subscriber: Codeunit "SOR Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Pdf_Word_ReportManagement_Statement()
    var
        Management: Codeunit ReportManagement;
    begin
        Prepare('');
        Clear(Management);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Pdf_NoLayout_Ready_Statement()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Html_Rdlc_Ready_Statement()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Pdf_Word_Ready_Used()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Pdf_Word_Ready_Statement()
    var
        Subscriber: Codeunit "SOR Ready Subscriber";
    begin
        Prepare('');
        BindSubscription(Subscriber);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;
}

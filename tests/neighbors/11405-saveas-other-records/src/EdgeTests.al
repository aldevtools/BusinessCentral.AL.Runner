// The edges of the two rules: what OnInitReport does, another company, MarkedOnly, no data item, an Enum and a RecordId.
// They are the cells of codeunit "SRE SaveAs Record Edge Tests" of the corpus.
codeunit 50324 "SOR Edge Tests"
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
    procedure InitError_Pdf_RefOther_Static_Used()
    begin
        Prepare('error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitRecordError_Pdf_RefOther_Static_Used()
    begin
        Prepare('record error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitRecordError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('record error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitRecordError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('record error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitRecordError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('record error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitZeroDivide_Pdf_RefOther_Static_Used()
    begin
        Prepare('zero');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitZeroDivide_Pdf_RefOther_Static_Statement()
    begin
        Prepare('zero');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitZeroDivide_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('zero');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitZeroDivide_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('zero');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitTestField_Pdf_RefOther_Static_Used()
    begin
        Prepare('testfield');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitTestField_Pdf_RefOther_Static_Statement()
    begin
        Prepare('testfield');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitTestField_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('testfield');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitTestField_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('testfield');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Pdf_RefOther_Static_Used()
    begin
        Prepare('overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Pdf_RefOther_Static_Statement()
    begin
        Prepare('overflow');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitOverflow_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitOverflow_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageError_Pdf_RefOther_Static_Used()
    begin
        Prepare('page error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageEmptyError_Pdf_RefOther_Static_Used()
    begin
        Prepare('page empty error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageEmptyError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page empty error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageEmptyError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page empty error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageEmptyError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page empty error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageRecordError_Pdf_RefOther_Static_Used()
    begin
        Prepare('page record error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageRecordError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page record error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageRecordError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page record error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageRecordError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page record error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageZeroDivide_Pdf_RefOther_Static_Used()
    begin
        Prepare('page zero');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageZeroDivide_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page zero');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageZeroDivide_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page zero');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageZeroDivide_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page zero');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageTestField_Pdf_RefOther_Static_Used()
    begin
        Prepare('page testfield');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageTestField_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page testfield');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageTestField_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page testfield');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageTestField_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page testfield');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Pdf_RefOther_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Pdf_RefOther_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Pdf_RefOther_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure PageQuit_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure PageError_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageError_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageError_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageError_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page error');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageEmptyError_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page empty error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageEmptyError_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page empty error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageEmptyError_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page empty error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageEmptyError_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page empty error');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageRecordError_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page record error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageRecordError_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page record error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageRecordError_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page record error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageRecordError_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page record error');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageZeroDivide_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page zero');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageZeroDivide_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page zero');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageZeroDivide_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page zero');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageZeroDivide_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page zero');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageTestField_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page testfield');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageTestField_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page testfield');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageTestField_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page testfield');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageTestField_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page testfield');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page overflow');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageOverflow_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageOverflow_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page overflow');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Xml_VariantRecord_Static_Used()
    begin
        Prepare('page quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Xml_VariantRecord_Static_Statement()
    begin
        Prepare('page quit');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure PageQuit_Xml_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure PageQuit_Xml_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('page quit');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure InitEmptyError_Pdf_RefOther_Static_Used()
    begin
        Prepare('empty error');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitEmptyError_Pdf_RefOther_Static_Statement()
    begin
        Prepare('empty error');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure InitEmptyError_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('empty error');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure InitEmptyError_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('empty error');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_Xml_RefOther_Static_Used()
    begin
        Prepare('');
        Finish(Format(Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoItem_Xml_RefOther_Static_Statement()
    begin
        Prepare('');
        Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_Xml_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoItem_Xml_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_VariantRecord_Static_Used()
    begin
        Prepare('');
        Finish(Format(Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoItem_VariantRecord_Static_Statement()
    begin
        Prepare('');
        Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure NoItem_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure OwnCompany_RefOther_Static_Used()
    begin
        Prepare('');
        RecRef.ChangeCompany(CompanyName());
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure OwnCompany_RefOther_Static_Statement()
    begin
        Prepare('');
        RecRef.ChangeCompany(CompanyName());
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure OwnCompany_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.ChangeCompany(CompanyName());
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure OwnCompany_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.ChangeCompany(CompanyName());
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure MarkedOnly_RefOther_Static_Used()
    begin
        Prepare('');
        RecRef.MarkedOnly(true);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure MarkedOnly_RefOther_Static_Statement()
    begin
        Prepare('');
        RecRef.MarkedOnly(true);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure MarkedOnly_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.MarkedOnly(true);
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure MarkedOnly_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.MarkedOnly(true);
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Virtual_RefOther_Static_Used()
    begin
        Prepare('');
        RecRef.Close();
        RecRef.Open(Database::Integer);
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Virtual_RefOther_Static_Statement()
    begin
        Prepare('');
        RecRef.Close();
        RecRef.Open(Database::Integer);
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Virtual_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.Close();
        RecRef.Open(Database::Integer);
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Virtual_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        RecRef.Close();
        RecRef.Open(Database::Integer);
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    // A RecordRef from a record a procedure of an XmlPort took by value, whose view the runtime does not know.
    local procedure ViewOfACopy()
    var
        Other: Record "SOR Other";
        Taker: XmlPort "SOR Taker";
    begin
        Other.SetCurrentKey(Id);
        Other.Ascending(false);
        Other.FilterGroup(10);
        Other.SetRange(Id, 1);
        Other.FilterGroup(0);
        Taker.Take(Other, RecRef);
    end;

    [Test]
    procedure CopiedView_NoLayout_Pdf_RefOther_Static_Used()
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_NoLayout_Pdf_RefOther_Static_Statement()
    begin
        Prepare('');
        ViewOfACopy();
        Report.SaveAs(Report::"SOR NoLayout", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure CopiedView_NoLayout_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_NoLayout_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR NoLayout";
    begin
        Prepare('');
        ViewOfACopy();
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure CopiedView_Rdlc_Html_RefOther_Static_Used()
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_Rdlc_Html_RefOther_Static_Statement()
    begin
        Prepare('');
        ViewOfACopy();
        Report.SaveAs(Report::"SOR Rdlc", '', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure CopiedView_Rdlc_Html_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_Rdlc_Html_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Rdlc";
    begin
        Prepare('');
        ViewOfACopy();
        SaveRpt.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure CopiedView_Word_Xml_RefOther_Static_Used()
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_Word_Xml_RefOther_Static_Statement()
    begin
        Prepare('');
        ViewOfACopy();
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure CopiedView_Word_Xml_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        ViewOfACopy();
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure CopiedView_Word_Xml_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        ViewOfACopy();
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    // Refused on main.
    [Test]
    procedure Quit_Pdf_RefOther_Static_Used()
    begin
        Prepare('quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_Pdf_RefOther_Static_Statement()
    begin
        Prepare('quit');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_NoLayout_RefOther_Static_Used()
    begin
        Prepare('quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoPage", '', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_NoLayout_RefOther_Static_Statement()
    begin
        Prepare('quit');
        Report.SaveAs(Report::"SOR Init NoPage", '', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_NoLayout_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoPage";
    begin
        Prepare('quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_NoLayout_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoPage";
    begin
        Prepare('quit');
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_PageOverflow_RefOther_Static_Used()
    begin
        Prepare('quit, page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_PageOverflow_RefOther_Static_Statement()
    begin
        Prepare('quit, page overflow');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_PageOverflow_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit, page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure Quit_PageOverflow_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit, page overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure Quit_PageOverflow_VariantRecord_Static_Used()
    begin
        Prepare('quit, page overflow');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_PageOverflow_VariantRecord_Static_Statement()
    begin
        Prepare('quit, page overflow');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Quit_PageOverflow_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit, page overflow');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_PageOverflow_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit, page overflow');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Quit_VariantRecord_Static_Used()
    begin
        Prepare('quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_VariantRecord_Static_Statement()
    begin
        Prepare('quit');
        Report.SaveAs(Report::"SOR Init", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Quit_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init";
    begin
        Prepare('quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Quit_NoLayout_VariantRecord_Static_Used()
    begin
        Prepare('quit');
        Finish(Format(Report.SaveAs(Report::"SOR Init NoPage", '', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_NoLayout_VariantRecord_Static_Statement()
    begin
        Prepare('quit');
        Report.SaveAs(Report::"SOR Init NoPage", '', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure Quit_NoLayout_VariantRecord_Variable_Used()
    var
        SaveRpt: Report "SOR Init NoPage";
    begin
        Prepare('quit');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V), 0, 9));
    end;

    [Test]
    procedure Quit_NoLayout_VariantRecord_Variable_Statement()
    var
        SaveRpt: Report "SOR Init NoPage";
    begin
        Prepare('quit');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_Pdf_RefOther_Static_Used()
    begin
        Prepare('');
        Finish(Format(Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoItem_Pdf_RefOther_Static_Statement()
    begin
        Prepare('');
        Report.SaveAs(Report::"SOR NoItem", '', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure NoItem_Pdf_RefOther_Variable_Used()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef), 0, 9));
    end;

    [Test]
    procedure NoItem_Pdf_RefOther_Variable_Statement()
    var
        SaveRpt: Report "SOR NoItem";
    begin
        Prepare('');
        SaveRpt.SaveAs('', ReportFormat::Pdf, OutS, RecRef);
        Finish('returned');
    end;

    [Test]
    procedure VariantEnum_Static_Used()
    var
        Color: Enum "SOR Color";
    begin
        Prepare('');
        V := Color::Blue;
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure VariantEnum_Static_Statement()
    var
        Color: Enum "SOR Color";
    begin
        Prepare('');
        V := Color::Blue;
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure VariantEnum_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
        Color: Enum "SOR Color";
    begin
        Prepare('');
        V := Color::Blue;
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure VariantEnum_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
        Color: Enum "SOR Color";
    begin
        Prepare('');
        V := Color::Blue;
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure VariantRecordId_Static_Used()
    begin
        Prepare('');
        V := RecRef.RecordId();
        Finish(Format(Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure VariantRecordId_Static_Statement()
    begin
        Prepare('');
        V := RecRef.RecordId();
        Report.SaveAs(Report::"SOR Word", '', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;

    [Test]
    procedure VariantRecordId_Variable_Used()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        V := RecRef.RecordId();
        Finish(Format(SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V), 0, 9));
    end;

    [Test]
    procedure VariantRecordId_Variable_Statement()
    var
        SaveRpt: Report "SOR Word";
    begin
        Prepare('');
        V := RecRef.RecordId();
        SaveRpt.SaveAs('', ReportFormat::Xml, OutS, V);
        Finish('returned');
    end;
}

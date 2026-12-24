codeunit 97310 "RX Rvw Proc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RX Rvw FP Log";

    local procedure Seed(Rows: Integer)
    var
        R: Record "RX Rvw FP Row";
        K: Record "RX Rvw FP Kid";
        S: Record "RX Rvw FP Side";
        i: Integer;
    begin
        R.DeleteAll();
        K.DeleteAll();
        S.DeleteAll();
        for i := 1 to Rows do begin
            R.Id := i;
            R.Amt := 1234.5 + i;
            R.Txt := 'txt';
            R.Insert();
        end;
        K.Ref := 1;
        K.Id := 1;
        K.Insert();
        K.Id := 2;
        K.Insert();
        Commit();
    end;

    local procedure Check(What: Text; Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('%1: got <%2>, expected <%3>', What, Got, Expected);
    end;

    local procedure Sides(): Text
    var
        S: Record "RX Rvw FP Side";
    begin
        exit(Format(S.Count()));
    end;

    local procedure Order(Called: Boolean; Rows: Integer) Log_: Text
    var
        R: Integer;
        N: Integer;
    begin
        Log_ := 'pre;';
        for R := 1 to Rows do begin
            Log_ += 'rec' + Format(R) + ';kidpre;';
            if R = 1 then
                Log_ += 'kid1;';
            Log_ += Column('A', Called, N) + Column('B', Called, N);
            if R = 1 then
                Log_ += Column('K', Called, N) + 'kid2;' + Column('K', Called, N);
        end;
        if Called then
            Log_ += 'post,cnt=' + Format(N) + ';'
        else
            Log_ += 'post,cnt=0;';
    end;

    local procedure Column(C: Text; Called: Boolean; var N: Integer): Text
    begin
        if not Called then
            exit('src' + C + ';');
        N += 1;
        exit('src' + C + ';fmt' + C + ',cnt=' + Format(N) + ';');
    end;

    local procedure Run(ReportId: Integer; ReportFormat_: ReportFormat; Rows: Integer; Called: Boolean; Written: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Msg: Codeunit "Email Message";
        OutS: OutStream;
        InS: InStream;
        Body: Text;
        Ok: Boolean;
    begin
        Seed(Rows);
        Log.Reset('');
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(ReportId, '', ReportFormat_, OutS);
        Check('ok', Format(Ok, 0, 9) + GetLastErrorText(), 'true');
        Check('log', Log.Get(), Order(Called, Rows));
        Check('rows written', Sides(), Format(Written));
        if ReportFormat_ = ReportFormat::Html then begin
            TempBlob.CreateInStream(InS, TextEncoding::UTF8);
            InS.Read(Body);
            Msg.Create('rxrvw@contoso.com', 's', Body, true);
            Check('body not empty', Format(Msg.GetBody() <> '', 0, 9), 'true');
        end;
    end;

    local procedure Fails(ReportId: Integer; ReportFormat_: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        Ok: Boolean;
    begin
        Seed(2);
        Log.Reset('error');
        TempBlob.CreateOutStream(OutS);
        Ok := Report.SaveAs(ReportId, '', ReportFormat_, OutS);
        Check('ok', Format(Ok, 0, 9), 'false');
        Check('error', GetLastErrorText(), 'The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR A');
        Check('log', Log.Get(), 'pre;rec1;kidpre;kid1;srcA;fmtA,cnt=1;');
        Check('rows written', Sides(), '1');
    end;

    local procedure FailsStatement(ReportId: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
    begin
        Seed(2);
        Log.Reset('error');
        TempBlob.CreateOutStream(OutS);
        asserterror Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
        Check('error', GetLastErrorText(), 'The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR A');
        Check('rows written', Sides(), '0');
    end;

    [Test]
    procedure None_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP None", ReportFormat::Xml, 1, false, 0);
    end;

    [Test]
    procedure None_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP None", ReportFormat::Xml, 2, false, 0);
    end;

    [Test]
    procedure None_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP None", ReportFormat::Html, 1, false, 0);
    end;

    [Test]
    procedure None_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP None", ReportFormat::Html, 2, false, 0);
    end;

    [Test]
    procedure None_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP None", ReportFormat::Word, 2, false, 0);
    end;

    [Test]
    procedure T0_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP T0", ReportFormat::Xml, 1, false, 0);
    end;

    [Test]
    procedure T0_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP T0", ReportFormat::Xml, 2, false, 0);
    end;

    [Test]
    procedure T0_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP T0", ReportFormat::Html, 1, false, 0);
    end;

    [Test]
    procedure T0_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP T0", ReportFormat::Html, 2, false, 0);
    end;

    [Test]
    procedure T0_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP T0", ReportFormat::Word, 2, false, 0);
    end;

    [Test]
    procedure T1_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP T1", ReportFormat::Xml, 1, true, 4);
    end;

    [Test]
    procedure T1_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP T1", ReportFormat::Xml, 2, true, 6);
    end;

    [Test]
    procedure T1_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP T1", ReportFormat::Html, 1, true, 4);
    end;

    [Test]
    procedure T1_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP T1", ReportFormat::Html, 2, true, 6);
    end;

    [Test]
    procedure T1_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP T1", ReportFormat::Word, 2, true, 6);
    end;

    [Test]
    procedure T1_Error_Xml()
    begin
        Fails(Report::"RX Rvw FP T1", ReportFormat::Xml);
    end;

    [Test]
    procedure T1_Error_Html()
    begin
        Fails(Report::"RX Rvw FP T1", ReportFormat::Html);
    end;

    [Test]
    procedure T1_Error_Statement()
    begin
        FailsStatement(Report::"RX Rvw FP T1");
    end;

    [Test]
    procedure T2_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP T2", ReportFormat::Xml, 1, true, 4);
    end;

    [Test]
    procedure T2_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP T2", ReportFormat::Xml, 2, true, 6);
    end;

    [Test]
    procedure T2_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP T2", ReportFormat::Html, 1, true, 4);
    end;

    [Test]
    procedure T2_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP T2", ReportFormat::Html, 2, true, 6);
    end;

    [Test]
    procedure T2_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP T2", ReportFormat::Word, 2, true, 6);
    end;

    [Test]
    procedure T2_Error_Xml()
    begin
        Fails(Report::"RX Rvw FP T2", ReportFormat::Xml);
    end;

    [Test]
    procedure T2_Error_Html()
    begin
        Fails(Report::"RX Rvw FP T2", ReportFormat::Html);
    end;

    [Test]
    procedure T2_Error_Statement()
    begin
        FailsStatement(Report::"RX Rvw FP T2");
    end;

    [Test]
    procedure T10_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP T10", ReportFormat::Xml, 1, true, 4);
    end;

    [Test]
    procedure T10_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP T10", ReportFormat::Xml, 2, true, 6);
    end;

    [Test]
    procedure T10_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP T10", ReportFormat::Html, 1, true, 4);
    end;

    [Test]
    procedure T10_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP T10", ReportFormat::Html, 2, true, 6);
    end;

    [Test]
    procedure T10_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP T10", ReportFormat::Word, 2, true, 6);
    end;

    [Test]
    procedure T10_Error_Xml()
    begin
        Fails(Report::"RX Rvw FP T10", ReportFormat::Xml);
    end;

    [Test]
    procedure T10_Error_Html()
    begin
        Fails(Report::"RX Rvw FP T10", ReportFormat::Html);
    end;

    [Test]
    procedure T10_Error_Statement()
    begin
        FailsStatement(Report::"RX Rvw FP T10");
    end;

    [Test]
    procedure T11_Xml_1Rows()
    begin
        Run(Report::"RX Rvw FP T11", ReportFormat::Xml, 1, true, 4);
    end;

    [Test]
    procedure T11_Xml_2Rows()
    begin
        Run(Report::"RX Rvw FP T11", ReportFormat::Xml, 2, true, 6);
    end;

    [Test]
    procedure T11_Html_1Rows()
    begin
        Run(Report::"RX Rvw FP T11", ReportFormat::Html, 1, true, 4);
    end;

    [Test]
    procedure T11_Html_2Rows()
    begin
        Run(Report::"RX Rvw FP T11", ReportFormat::Html, 2, true, 6);
    end;

    [Test]
    procedure T11_Word_2Rows()
    begin
        Run(Report::"RX Rvw FP T11", ReportFormat::Word, 2, true, 6);
    end;

    [Test]
    procedure T11_Error_Xml()
    begin
        Fails(Report::"RX Rvw FP T11", ReportFormat::Xml);
    end;

    [Test]
    procedure T11_Error_Html()
    begin
        Fails(Report::"RX Rvw FP T11", ReportFormat::Html);
    end;

    [Test]
    procedure T11_Error_Statement()
    begin
        FailsStatement(Report::"RX Rvw FP T11");
    end;
}

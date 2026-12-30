table 50100 "RLN Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 50110 "RLN Routes"
{
    var
        L: Codeunit "RLN Log";

    // The error code of one route, or 'ok', and the triggers that ran.
    procedure Route(Id: Integer; Name: Text): Text
    var
        Outcome: Text;
        Code: Text;
    begin
        if L.Take() <> '' then;
        ClearLastError();
        if TryRoute(Id, Name) then
            Outcome := 'ok'
        else begin
            Code := GetLastErrorCode();
            if Code = '' then
                Code := GetLastErrorText();
            Outcome := Code;
        end;
        exit(Name + '=' + Outcome + '(' + L.Take() + ')');
    end;

    [TryFunction]
    local procedure TryRoute(Id: Integer; Name: Text)
    var
        Bl: Record "RLN Blob" temporary;
        OutS: OutStream;
    begin
        Bl.Data.CreateOutStream(OutS);
        case Name of
            'Run':
                Report.Run(Id);
            'Execute':
                Report.Execute(Id, '');
            'Xml':
                Report.SaveAs(Id, '', ReportFormat::Xml, OutS);
            'Pdf':
                Report.SaveAs(Id, '', ReportFormat::Pdf, OutS);
            'Word':
                Report.SaveAs(Id, '', ReportFormat::Word, OutS);
            'Excel':
                Report.SaveAs(Id, '', ReportFormat::Excel, OutS);
        end;
    end;

    // The default layout and the rows of Report Layout List.
    procedure Rows(Id: Integer): Text
    var
        Lay: Record "Report Layout List";
        Me: ModuleInfo;
        Out: Text;
    begin
        NavApp.GetCurrentModuleInfo(Me);
        Lay.SetRange("Report ID", Id);
        Out := Format(Report.DefaultLayout(Id)) + ' ' + Format(Lay.Count(), 0, 9);
        if Lay.FindSet() then
            repeat
                Out += ' ' + Lay.Name + '|' + Format(Lay."Layout Format");
                if Lay."Application ID" <> Me.Id then
                    Out += '|other';
            until Lay.Next() = 0;
        exit(Out);
    end;

    procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}

codeunit 50111 "RLN Run Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        R: Codeunit "RLN Routes";

    // Every run that renders nothing: Run, Execute and Xml.
    local procedure Runs(Id: Integer; Triggers: Text)
    begin
        R.Same('Run=ok(' + Triggers + ')', R.Route(Id, 'Run'));
        R.Same('Execute=ok(' + Triggers + ')', R.Route(Id, 'Execute'));
        R.Same('Xml=ok(' + Triggers + ')', R.Route(Id, 'Xml'));
    end;

    local procedure NoLayout(Id: Integer; Triggers: Text)
    begin
        R.Same('Run=ReportNoLayout()', R.Route(Id, 'Run'));
        R.Same('Execute=ReportNoLayout()', R.Route(Id, 'Execute'));
        R.Same('Xml=ok(' + Triggers + ')', R.Route(Id, 'Xml'));
    end;

    [Test] procedure Reporter_TwoProperties() begin Runs(Report::"RxRW", 'Row,XRow,Row,XRow'); end;
    [Test] procedure Reporter_RenderingSection() begin Runs(Report::"SRxR", 'Row,XRow,Row,XRow'); end;
    [Test] procedure WxR() begin Runs(Report::"WxR", 'XPre,Row,Row'); end;
    [Test] procedure WxW() begin NoLayout(Report::"WxW", 'XPre,Row,Row'); end;
    [Test] procedure SWxRW() begin Runs(Report::"SWxRW", 'XPre,Row,Row'); end;
    [Test] procedure SExRW_Xml() begin R.Same('Xml=ok(XPre,Row,Row)', R.Route(Report::"SExRW", 'Xml')); end;
    [Test] procedure SExRW_Run() begin R.Same('Run=ReportUnsupportedOperation()', R.Route(Report::"SExRW", 'Run')); end;
    [Test] procedure PxR_Run() begin R.Same('Run=ok(XPre,Row,Row)', R.Route(Report::"PxR", 'Run')); end;
    [Test] procedure PxR_Xml() begin R.Same('Xml=ReportProcessingOnly()', R.Route(Report::"PxR", 'Xml')); end;
    [Test] procedure NxR_AndExtensionWithoutProperty() begin Runs(Report::"NxR,0", 'XPre,YPre,Row,Row'); end;
    [Test] procedure DWNxW() begin Runs(Report::"DWNxW", 'XPre,Row,Row'); end;
    [Test] procedure DWRxR() begin NoLayout(Report::"DWRxR", 'XPre,Row,Row'); end;
    [Test] procedure DWRxW() begin Runs(Report::"DWRxW", 'XPre,Row,Row'); end;
    [Test] procedure NxSW_AndExtensionRdlc() begin Runs(Report::"NxSW,R", 'XPre,YPre,Row,Row'); end;
    [Test] procedure QuietExtension_NxqR() begin Runs(Report::"NxqR", 'Row,Row'); end;
    [Test] procedure QuietExtension_RxqW() begin Runs(Report::"RxqW", 'Row,Row'); end;
}

codeunit 50112 "RLN Render Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        R: Codeunit "RLN Routes";

    [Test] procedure RxRW_Pdf() begin R.Same('Pdf=ok(Row,XRow,Row,XRow)', R.Route(Report::"RxRW", 'Pdf')); end;
    [Test] procedure RxRW_Excel() begin R.Same('Excel=ok(Row,XRow,Row,XRow)', R.Route(Report::"RxRW", 'Excel')); end;
    [Test] procedure SRxR_Pdf() begin R.Same('Pdf=ok(Row,XRow,Row,XRow)', R.Route(Report::"SRxR", 'Pdf')); end;
    [Test] procedure WxR_Pdf() begin R.Same('Pdf=ok(XPre,Row,Row)', R.Route(Report::"WxR", 'Pdf')); end;
    [Test] procedure WxW_Pdf() begin R.Same('Pdf=ReportNoLayout()', R.Route(Report::"WxW", 'Pdf')); end;
    [Test] procedure WxW_Word() begin R.Same('Word=ReportNoLayout()', R.Route(Report::"WxW", 'Word')); end;
    [Test] procedure SWxRW_Pdf() begin R.Same('Pdf=ok(XPre,Row,Row)', R.Route(Report::"SWxRW", 'Pdf')); end;
    [Test] procedure SWxRW_Word() begin R.Same('Word=ok(XPre,Row,Row)', R.Route(Report::"SWxRW", 'Word')); end;
    [Test] procedure SWxRW_Excel() begin R.Same('Excel=ReportUnsupportedFormat()', R.Route(Report::"SWxRW", 'Excel')); end;
    [Test] procedure SExRW_Pdf() begin R.Same('Pdf=ReportUnsupportedFormat()', R.Route(Report::"SExRW", 'Pdf')); end;
    [Test] procedure DWNxW_Pdf() begin R.Same('Pdf=ok(XPre,Row,Row)', R.Route(Report::"DWNxW", 'Pdf')); end;
    [Test] procedure DWNxW_Excel() begin R.Same('Excel=ReportUnsupportedFormat()', R.Route(Report::"DWNxW", 'Excel')); end;
    [Test] procedure DWRxR_Pdf() begin R.Same('Pdf=ReportNoLayout()', R.Route(Report::"DWRxR", 'Pdf')); end;
    [Test] procedure DWRxW_Word() begin R.Same('Word=ok(XPre,Row,Row)', R.Route(Report::"DWRxW", 'Word')); end;
    [Test] procedure NxSW_AndExtensionRdlc_Pdf() begin R.Same('Pdf=ok(XPre,YPre,Row,Row)', R.Route(Report::"NxSW,R", 'Pdf')); end;
    [Test] procedure QuietExtension_NxqR_Pdf() begin R.Same('Pdf=ok(Row,Row)', R.Route(Report::"NxqR", 'Pdf')); end;
}

codeunit 50113 "RLN Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        R: Codeunit "RLN Routes";

    [Test] procedure RxRW() begin R.Same('RDLC 3 ./l/rxrw.rdlc|RDLC ./l/x100.docx|Word ./l/x100.rdlc|RDLC', R.Rows(Report::"RxRW")); end;
    [Test] procedure QRxR() begin R.Same('RDLC 2 ./l/qrxr.rdlc|RDLC ./l/x101.rdlc|RDLC', R.Rows(Report::"QRxR")); end;
    [Test] procedure SRxR() begin R.Same('RDLC 2 ./l/x102.rdlc|RDLC R1|RDLC', R.Rows(Report::"SRxR")); end;
    [Test] procedure NxR_AndExtensionWithoutProperty() begin R.Same('RDLC 1 ./l/x113.rdlc|RDLC', R.Rows(Report::"NxR,0")); end;
    [Test] procedure DWNxW() begin R.Same('Word 1 ./l/x114.docx|Word', R.Rows(Report::"DWNxW")); end;
    [Test] procedure DWRxR() begin R.Same('Word 2 ./l/dwrxr.rdlc|RDLC ./l/x115.rdlc|RDLC', R.Rows(Report::"DWRxR")); end;
    [Test] procedure NxSW_AndExtensionRdlc() begin R.Same('RDLC 2 ./l/y118.rdlc|RDLC XW|Word', R.Rows(Report::"NxSW,R")); end;
    [Test] procedure QuietExtension_RxqW() begin R.Same('RDLC 2 ./l/rxqw.rdlc|RDLC ./l/x120.docx|Word', R.Rows(Report::"RxqW")); end;
    [Test] procedure OtherApp() begin R.Same('Word 5 ./l/x150.docx|Word ./l/x150.rdlc|RDLC R1|RDLC|other W1|Word|other W2|Word|other', R.Rows(Report::"RLN Other App")); end;
}

codeunit 50114 "RLN Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        R: Codeunit "RLN Routes";
        L: Codeunit "RLN Log";
        Mode: Integer;
        Seen: Text;

    local procedure Open(Id: Integer; NewMode: Integer; Expected: Text)
    begin
        Commit();
        Mode := NewMode;
        if L.Take() <> '' then;
        Report.Run(Id);
        R.Same(Expected, L.Take());
    end;

    [Test]
    [HandlerFunctions('OtherAppHandler')]
    procedure OtherApp_Xml_SavedValue_Cancel()
    begin
        Open(Report::"RLN Other App", 1, 'Pre1,XPre,Row,XRow,Row,XRow');
        R.Same('0', Seen);
        Open(Report::"RLN Other App", 2, '');
        R.Same('1', Seen);
    end;

    [Test]
    [HandlerFunctions('OtherAppHandler')]
    procedure OtherApp_Cancel()
    begin
        Open(Report::"RLN Other App", 2, '');
    end;

    [Test]
    [HandlerFunctions('OtherAppHandler')]
    procedure OtherApp_Xml()
    begin
        Open(Report::"RLN Other App", 1, 'Pre1,XPre,Row,XRow,Row,XRow');
    end;

    [Test]
    [HandlerFunctions('OtherAppHandler')]
    procedure OtherApp_Pdf()
    begin
        Open(Report::"RLN Other App", 4, 'Pre4,XPre,Row,XRow,Row,XRow');
    end;

    [Test]
    [HandlerFunctions('OtherAppWordHandler')]
    procedure OtherApp_Word()
    begin
        Open(Report::"RLN Other App", 5, 'Pre5,XPre,Row,XRow,Row,XRow');
    end;

    [RequestPageHandler]
    procedure OtherAppHandler(var P: TestRequestPage "RLN Other App")
    begin
        Seen := P.Opt.Value();
        P.Opt.SetValue(Mode);
        case Mode of
            1:
                P.SaveAsXml(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'), TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
            2:
                P.Cancel().Invoke();
            4:
                P.SaveAsPdf(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
        end;
    end;

    [RequestPageHandler]
    procedure OtherAppWordHandler(var P: TestRequestPage "RLN Other App")
    begin
        P.Opt.SetValue(Mode);
        P.SaveAsWord(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
    end;

    [Test]
    [HandlerFunctions('TwoLayoutsHandler')]
    procedure TwoLayouts_OtherApp()
    begin
        R.Same('RDLC 3 ./l/o3.docx|Word|other ./l/o3.rdlc|RDLC|other ./l/x151.rdlc|RDLC', R.Rows(Report::"RLN Two Layouts"));
        Open(Report::"RLN Two Layouts", 1, 'Pre1,XPre,Row,XRow,Row,XRow');
        Open(Report::"RLN Two Layouts", 4, 'Pre4,XPre,Row,XRow,Row,XRow');
        Open(Report::"RLN Two Layouts", 2, '');
    end;

    [RequestPageHandler]
    procedure TwoLayoutsHandler(var P: TestRequestPage "RLN Two Layouts")
    begin
        P.Opt.SetValue(Mode);
        case Mode of
            1:
                P.SaveAsXml(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'), TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
            2:
                P.Cancel().Invoke();
            4:
                P.SaveAsPdf(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
        end;
    end;

    [Test]
    [HandlerFunctions('ReporterHandler')]
    procedure Reporter_RequestPage()
    begin
        Open(Report::"QRxR", 1, 'Pre1,Row,XRow,Row,XRow');
    end;

    [RequestPageHandler]
    procedure ReporterHandler(var P: TestRequestPage "QRxR")
    begin
        P.Opt.SetValue(Mode);
        P.SaveAsXml(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'), TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
    end;

    // Extensions without a layout property: the save runs both, also the one that adds nothing to the page.
    [Test]
    [HandlerFunctions('NoPropertyHandler')]
    procedure NoProperty_Saves()
    begin
        Open(Report::"Rx0,0", 1, 'Pre1,XPre8,YPre,Row,XRow,YRow0,Row,XRow,YRow0,Post,XPost,YPost');
        Open(Report::"Rx0,0", 4, 'Pre4,XPre8,YPre,Row,XRow,YRow0,Row,XRow,YRow0,Post,XPost,YPost');
        Open(Report::"Rx0,0", 2, '');
    end;

    // What the report variable's extension procedure stored is what the save reads.
    [Test]
    [HandlerFunctions('NoPropertyHandler')]
    procedure NoProperty_Variable()
    var
        Rep: Report "Rx0,0";
    begin
        Commit();
        Mode := 1;
        if L.Take() <> '' then;
        Rep.Keep(5);
        Rep.RunModal();
        R.Same('Pre1,XPre8,YPre,Row,XRow,YRow5,Row,XRow,YRow5,Post,XPost,YPost', L.Take());
    end;

    // Corpus pull request 3053, codeunit 98366: an extension without a layout property and outside the page runs.
    [Test]
    [HandlerFunctions('OffPageHandler')]
    procedure OffPageExtension_Saves()
    begin
        Open(Report::"Nx0", 1, 'Pre1,XPre,Row,XRow0,XSub,Row,XRow0,XSub,Post,XPost');
        Open(Report::"Nx0", 4, 'Pre4,XPre,Row,XRow0,XSub,Row,XRow0,XSub,Post,XPost');
        Open(Report::"Nx0", 2, '');
    end;

    [Test]
    [HandlerFunctions('OffPageHandler')]
    procedure OffPageExtension_Variable()
    var
        Rep: Report "Nx0";
    begin
        Commit();
        Mode := 1;
        if L.Take() <> '' then;
        Rep.Keep(5);
        Rep.RunModal();
        R.Same('Pre1,XPre,Row,XRow5,XSub,Row,XRow5,XSub,Post,XPost', L.Take());
    end;

    [RequestPageHandler]
    procedure OffPageHandler(var P: TestRequestPage "Nx0")
    begin
        P.Opt.SetValue(Mode);
        case Mode of
            1:
                P.SaveAsXml(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'), TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
            2:
                P.Cancel().Invoke();
            4:
                P.SaveAsPdf(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
        end;
    end;

    [RequestPageHandler]
    procedure NoPropertyHandler(var P: TestRequestPage "Rx0,0")
    begin
        P.Opt.SetValue(Mode);
        P.XOpt.SetValue(8);
        case Mode of
            1:
                P.SaveAsXml(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'), TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
            2:
                P.Cancel().Invoke();
            4:
                P.SaveAsPdf(TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-'));
        end;
    end;

    [Test]
    [HandlerFunctions('PreviewHandler')]
    procedure QuietExtension_PreviewVisible()
    begin
        Commit();
        Report.Run(Report::"NxqR Page");
        R.Same('Yes', Seen);
    end;

    [RequestPageHandler]
    procedure PreviewHandler(var P: TestRequestPage "NxqR Page")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;
}

codeunit 61000 "NB Dump"
{
    procedure Dump(var InS: InStream): Text
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom(InS, Doc);
        Doc.GetRoot(Root);
        exit(Walk(Root));
    end;

    local procedure Walk(Element: XmlElement): Text
    var
        Node: XmlNode;
        Attr: XmlAttribute;
        Result: Text;
        ElemName: Text;
    begin
        ElemName := Element.LocalName();
        if ElemName = 'Label' then
            exit('');
        if ElemName in ['Column', 'DataItem'] then
            if Element.Attributes().Get('name', Attr) then;
        if ElemName = 'Column' then
            exit(Attr.Value() + '=' + Element.InnerText() + ';');
        foreach Node in Element.GetChildElements() do
            Result += Walk(Node.AsXmlElement());
        if ElemName = 'DataItem' then
            exit(Attr.Value() + '{' + Result + '}');
        exit(Result);
    end;

    procedure Seed(Rows: Integer)
    var
        Src: Record "NB Src";
        Par: Record "NB Par";
        OutS: OutStream;
        i: Integer;
    begin
        Src.DeleteAll();
        Src.PK := 'A';
        Src.B.CreateOutStream(OutS);
        OutS.WriteText('SRCA');
        Src.Insert();
        Par.DeleteAll();
        for i := 1 to Rows do begin
            Par.Init();
            Par.PK := i;
            Par.Own := 'db';
            Par.Insert();
        end;
        Commit();
    end;
}

codeunit 61001 "NB Tree Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: Codeunit "NB Dump";

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    local procedure Run(ParRows: Integer; C: Integer; G: Integer; S: Integer; SkipFrom: Integer; SkipTo: Integer; BreakAt: Integer; BreakPre: Boolean): Text
    var
        Temp: Record "NB Src" temporary;
        Tree: Report "NB Tree";
        OutS: OutStream;
        InS: InStream;
    begin
        Helper.Seed(ParRows);
        Tree.Setup(C, G, S, SkipFrom, SkipTo, BreakAt, BreakPre);
        Temp.B.CreateOutStream(OutS);
        Tree.SaveAs('', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        exit(Helper.Dump(InS));
    end;

    [Test]
    procedure T01Child2()
    begin
        Check(Run(1, 2, 0, 0, 0, 0, 0, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}}');
    end;

    [Test]
    procedure T02Child0()
    begin
        Check(Run(1, 0, 0, 0, 0, 0, 0, false), 'P{cInt=3;cText=CPre;cBlob=Q1ByZQ==;cOwn=CPre;cFn=1@CPre;}');
    end;

    [Test]
    procedure T03Child1()
    begin
        Check(Run(1, 1, 0, 0, 0, 0, 0, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}}');
    end;

    [Test]
    procedure T04SkipFirst()
    begin
        Check(Run(1, 2, 0, 0, 1, 1, 0, false), 'P{cInt=6;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=2;cAtC=GPre;}}');
    end;

    [Test]
    procedure T05SkipAll()
    begin
        Check(Run(1, 2, 0, 0, 1, 2, 0, false), 'P{cInt=6;cText=CPost;cBlob=Q1Bvc3Q=;cOwn=CPost;cFn=1@CPost;}');
    end;

    [Test]
    procedure T06BreakFirst()
    begin
        Check(Run(1, 2, 0, 0, 0, 0, 1, false), 'P{cInt=5;cText=CPost;cBlob=Q1Bvc3Q=;cOwn=CPost;cFn=1@CPost;}');
    end;

    [Test]
    procedure T07BreakPre()
    begin
        Check(Run(1, 2, 0, 0, 0, 0, 0, true), 'P{cInt=4;cText=CPost;cBlob=Q1Bvc3Q=;cOwn=CPost;cFn=1@CPost;}');
    end;

    [Test]
    procedure T08Grandchild()
    begin
        Check(Run(1, 2, 2, 0, 0, 0, 0, false), 'P{cInt=6;cText=G1;cBlob=RzE=;cOwn=G1;cFn=1@G1;C{cNo=1;cAtC=G1;G{gNo=1;}G{gNo=2;}}C{cNo=2;cAtC=G1;G{gNo=1;}G{gNo=2;}}}');
    end;

    [Test]
    procedure T09Siblings()
    begin
        Check(Run(1, 2, 0, 2, 0, 0, 0, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}S{sNo=1;}S{sNo=2;}}');
    end;

    [Test]
    procedure T10OnlySecondSibling()
    begin
        Check(Run(1, 0, 0, 2, 0, 0, 0, false), 'P{cInt=3;cText=CPre;cBlob=Q1ByZQ==;cOwn=CPre;cFn=1@CPre;S{sNo=1;}S{sNo=2;}}');
    end;

    [Test]
    procedure T11TwoParents()
    begin
        Check(Run(2, 2, 0, 0, 0, 0, 0, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}}P{cInt=16;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=2@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}}');
    end;

    [Test]
    procedure T12SkipAllThenSibling()
    begin
        Check(Run(1, 2, 0, 1, 1, 2, 0, false), 'P{cInt=6;cText=CPost;cBlob=Q1Bvc3Q=;cOwn=CPost;cFn=1@CPost;S{sNo=1;}}');
    end;

    [Test]
    procedure T13SkipSecond()
    begin
        Check(Run(1, 2, 0, 0, 2, 2, 0, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}}');
    end;

    [Test]
    procedure T14BreakSecond()
    begin
        Check(Run(1, 2, 0, 0, 0, 0, 2, false), 'P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}}');
    end;

    [Test]
    procedure D1OnlyIfDetail()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Only If Detail", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        Check(Helper.Dump(InS), 'P{cText=C1;cFn=1@C1;C{cNo=1;}C{cNo=2;}}');
    end;

    [Test]
    procedure R0IssueRepro()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Helper.Seed(1);
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Repro", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        Check(Helper.Dump(InS), 'Header{CompanyPicture=U1JDQQ==;Line{LineNo=1;LinePicture=U1JDQQ==;}Line{LineNo=2;LinePicture=;}}');
    end;

    // The call forms. Form: 1 RecordRef of the first data item, 2 the same with a filter, 3 request parameters, 4 both,
    // 5 SetTableView, 6 RecordRef of a table only nested data items use, with a filter.
    local procedure RunAs(Form: Integer; ParRows: Integer): Text
    var
        Temp: Record "NB Src" temporary;
        Par: Record "NB Par";
        Tree: Report "NB Tree";
        RecRef: RecordRef;
        OutS: OutStream;
        InS: InStream;
        Parameters: Text;
    begin
        Helper.Seed(ParRows);
        Tree.Setup(2, 0, 0, 0, 0, 0, false);
        Parameters := '<?xml version="1.0" standalone="yes"?><ReportParameters name="NB Tree" id="61000"><DataItems><DataItem name="P">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>';
        Temp.B.CreateOutStream(OutS);
        case Form of
            1, 2:
                begin
                    RecRef.Open(Database::"NB Par");
                    if Form = 2 then
                        RecRef.Field(1).SetRange(2);
                    Tree.SaveAs('', ReportFormat::Xml, OutS, RecRef);
                end;
            3:
                Tree.SaveAs(Parameters, ReportFormat::Xml, OutS);
            4:
                begin
                    RecRef.Open(Database::"NB Par");
                    Tree.SaveAs(Parameters, ReportFormat::Xml, OutS, RecRef);
                end;
            5:
                begin
                    Par.SetRange(PK, 2);
                    Tree.SetTableView(Par);
                    Tree.SaveAs('', ReportFormat::Xml, OutS);
                end;
            6:
                begin
                    RecRef.Open(Database::Integer);
                    RecRef.Field(1).SetRange(7);
                    Tree.SaveAs('', ReportFormat::Xml, OutS, RecRef);
                end;
        end;
        Temp.B.CreateInStream(InS);
        exit(Helper.Dump(InS));
    end;

    local procedure FirstParent(): Text
    begin
        exit('P{cInt=5;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=1@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}}');
    end;

    local procedure BothParents(): Text
    begin
        exit(FirstParent() + 'P{cInt=16;cText=GPre;cBlob=R1ByZQ==;cOwn=GPre;cFn=2@GPre;C{cNo=1;cAtC=GPre;}C{cNo=2;cAtC=GPre;}}');
    end;

    [Test]
    procedure V1RecordRef()
    begin
        Check(RunAs(1, 2), BothParents());
    end;

    [Test]
    procedure V2RecordRefFiltered()
    begin
        Check(RunAs(2, 2), FirstParent());
    end;

    [Test]
    procedure V3Parameters()
    begin
        Check(RunAs(3, 2), BothParents());
    end;

    [Test]
    procedure V4ParametersAndRecordRef()
    begin
        Check(RunAs(4, 2), BothParents());
    end;

    [Test]
    procedure V5SetTableView()
    begin
        Check(RunAs(5, 2), FirstParent());
    end;

    [Test]
    procedure V6RecordRefOfNestedItemTable()
    begin
        Check(RunAs(6, 2), BothParents());
    end;

    // The call `Library - Report Dataset`.RunReportAndLoad makes, with the issue's report shape.
    [Test]
    procedure V7IssueReproThroughRecordRef()
    var
        Temp: Record "NB Src" temporary;
        RecRef: RecordRef;
        OutS: OutStream;
        InS: InStream;
    begin
        Helper.Seed(1);
        RecRef.Open(Database::Integer);
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Repro", '', ReportFormat::Xml, OutS, RecRef);
        Temp.B.CreateInStream(InS);
        Check(Helper.Dump(InS), 'Header{CompanyPicture=U1JDQQ==;Line{LineNo=1;LinePicture=U1JDQQ==;}Line{LineNo=2;LinePicture=;}}');
    end;

    [Test]
    procedure N1QuitInChild()
    var
        Temp: Record "NB Src" temporary;
        Tree: Report "NB Tree";
        OutS: OutStream;
    begin
        Helper.Seed(1);
        Tree.Setup(2, 0, 0, 0, 0, 0, false);
        Tree.Stop(2, 0);
        Temp.B.CreateOutStream(OutS);
        Tree.SaveAs('', ReportFormat::Xml, OutS);
        Error('length %1', Temp.B.Length());
    end;

    [Test]
    procedure N2ErrorInChild()
    var
        Temp: Record "NB Src" temporary;
        Tree: Report "NB Tree";
        OutS: OutStream;
    begin
        Helper.Seed(1);
        Tree.Setup(2, 0, 0, 0, 0, 0, false);
        Tree.Stop(0, 2);
        Temp.B.CreateOutStream(OutS);
        Tree.SaveAs('', ReportFormat::Xml, OutS);
    end;

    [Test]
    procedure N3ChildOnlyIfDetail()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Child Only If Detail", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        Error('got %1', Helper.Dump(InS));
    end;

    [Test]
    procedure N4ChildNoColumns()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Child No Columns", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        Error('got %1', Helper.Dump(InS));
    end;

    [Test]
    procedure N5ReportExtension()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Extended", '', ReportFormat::Xml, OutS);
        Temp.B.CreateInStream(InS);
        Error('got %1', Helper.Dump(InS));
    end;

    [Test]
    [HandlerFunctions('TreePageHandler')]
    procedure N6RequestPageSaveAsXml()
    var
        Tree: Report "NB Tree";
        F: File;
        InS: InStream;
        Line: Text;
        All: Text;
    begin
        Helper.Seed(1);
        Tree.Setup(1, 0, 0, 0, 0, 0, false);
        Tree.RunModal();
        F.TextMode(true);
        F.Open(TemporaryPath() + 'nbdata.xml');
        while F.Read(Line) > 0 do
            All += Line;
        Error('got %1', All);
    end;

    [RequestPageHandler]
    procedure TreePageHandler(var Page: TestRequestPage "NB Tree")
    begin
        Page.SaveAsXml(TemporaryPath() + 'nbparam.xml', TemporaryPath() + 'nbdata.xml');
    end;
}

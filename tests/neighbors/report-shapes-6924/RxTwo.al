// A failing column source in a report that declares an RDLC and a Word layout, and in one with a Word layout only (al-runner 6924).
// Each test is the pair of cells <Report>_<Format>_NoRecordRef and _RecordRef of corpus-pr2752:"RPT ColErr Layouts Tests" (open), run
// locally on BC 28.5. A format the default layout cannot give is tested as `Ok :=` only: the statement is refused (its layout events).
table 98776 "RX Two Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

report 98777 "RX Two RdlcWord"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './reports/html-email-body/RxCnt.rdl';
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98778 "RX Two WordRdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    RDLCLayout = './reports/html-email-body/RxCnt.rdl';
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98779 "RX Two BothNoDefault"
{
    UsageCategory = None;
    UseRequestPage = false;
    RDLCLayout = './reports/html-email-body/RxCnt.rdl';
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98780 "RX Two WordOnly"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98781 "RX Two RenderRdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98782 "RX Two RenderWord"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = W;

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            column(Id; Row.Id) { }
            column(Val; Log.Src()) { }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98783 "RX Two Partner"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = './reports/html-email-body/RxCnt.rdl';
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';
    EnableExternalImages = true;
    PreviewMode = PrintLayout;
    WordMergeDataItem = Row;

    dataset
    {
        dataitem(Row; "RX Two Row")
        {
            RequestFilterFields = Id;
            dataitem(CopyLoop; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(Id; Row.Id) { }
                column(Val; Log.Src()) { }
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(CopiesField; Copies) { ApplicationArea = All; Caption = 'Copies'; }
            }
        }

        trigger OnInit()
        begin
            Copies := 1;
        end;
    }

    trigger OnInitReport()
    begin
        Copies := 0;
    end;

    var
        Log: Codeunit "RX Cnt Log";
        Copies: Integer;
}

codeunit 98784 "RX Two Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RX Cnt Log";
        Assert: Codeunit "RX AFP Assert";

    local procedure Seed()
    var
        Row: Record "RX Two Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Log.Reset('SRC');
    end;

    [TryFunction]
    local procedure Statement(Id: Integer; F: ReportFormat; WithRef: Boolean; var Blob: Record "RX Cnt Blob" temporary)
    var
        Row: Record "RX Two Row";
        Ref: RecordRef;
        O: OutStream;
    begin
        Blob.Data.CreateOutStream(O);
        Ref.GetTable(Row);
        if WithRef then
            Report.SaveAs(Id, '', F, O, Ref)
        else
            Report.SaveAs(Id, '', F, O);
    end;

    local procedure Used(Id: Integer; F: ReportFormat; WithRef: Boolean; var Blob: Record "RX Cnt Blob" temporary): Boolean
    var
        Row: Record "RX Two Row";
        Ref: RecordRef;
        O: OutStream;
    begin
        Blob.Data.CreateOutStream(O);
        Ref.GetTable(Row);
        if WithRef then
            exit(Report.SaveAs(Id, '', F, O, Ref));
        exit(Report.SaveAs(Id, '', F, O));
    end;

    local procedure ColumnError(Id: Integer; F: ReportFormat)
    var
        Blob: Record "RX Cnt Blob" temporary;
        WithRef: Boolean;
    begin
        Seed();
        foreach WithRef in Both() do begin
            ClearLastError();
            Assert.IsTrue(not Statement(Id, F, WithRef, Blob), 'the statement raises');
            Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code after the statement');
            ClearLastError();
            Assert.IsTrue(not Used(Id, F, WithRef, Blob), 'saved');
            Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code after Ok');
            Assert.IsTrue(GetLastErrorText().StartsWith('The SourceExpr for report control ''Val'' is not valid. The following error occurred: '), 'text');
            Assert.IsTrue(not Blob.Data.HasValue(), 'no output');
        end;
    end;

    local procedure Unsupported(Id: Integer; F: ReportFormat)
    var
        Blob: Record "RX Cnt Blob" temporary;
        WithRef: Boolean;
    begin
        Seed();
        foreach WithRef in Both() do begin
            ClearLastError();
            Assert.IsTrue(not Used(Id, F, WithRef, Blob), 'saved');
            Assert.AreEqual('ReportUnsupportedFormat', GetLastErrorCode(), 'code');
            Assert.IsTrue(not Blob.Data.HasValue(), 'no output');
        end;
    end;

    local procedure Both() Forms: List of [Boolean]
    begin
        Forms.Add(false);
        Forms.Add(true);
    end;

    [Test]
    procedure RdlcWord_Html_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two RdlcWord", ReportFormat::Html);
    end;

    [Test]
    procedure WordRdlc_Excel_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two WordRdlc", ReportFormat::Excel);
    end;

    [Test]
    procedure WordOnly_Excel_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two WordOnly", ReportFormat::Excel);
    end;

    [Test]
    procedure RenderRdlc_Html_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two RenderRdlc", ReportFormat::Html);
    end;

    [Test]
    procedure RenderWord_Excel_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two RenderWord", ReportFormat::Excel);
    end;

    [Test]
    procedure Partner_Html_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two Partner", ReportFormat::Html);
    end;

    [Test]
    procedure RdlcWord_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two RdlcWord", ReportFormat::Xml);
    end;

    [Test]
    procedure RdlcWord_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two RdlcWord", ReportFormat::Pdf);
    end;

    [Test]
    procedure RdlcWord_Excel_ColumnError()
    begin
        ColumnError(Report::"RX Two RdlcWord", ReportFormat::Excel);
    end;

    [Test]
    procedure RdlcWord_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two RdlcWord", ReportFormat::Word);
    end;

    [Test]
    procedure WordRdlc_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two WordRdlc", ReportFormat::Xml);
    end;

    [Test]
    procedure WordRdlc_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two WordRdlc", ReportFormat::Pdf);
    end;

    [Test]
    procedure WordRdlc_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two WordRdlc", ReportFormat::Word);
    end;

    [Test]
    procedure WordRdlc_Html_ColumnError()
    begin
        ColumnError(Report::"RX Two WordRdlc", ReportFormat::Html);
    end;

    [Test]
    procedure BothNoDefault_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two BothNoDefault", ReportFormat::Xml);
    end;

    [Test]
    procedure WordOnly_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two WordOnly", ReportFormat::Xml);
    end;

    [Test]
    procedure WordOnly_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two WordOnly", ReportFormat::Pdf);
    end;

    [Test]
    procedure WordOnly_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two WordOnly", ReportFormat::Word);
    end;

    [Test]
    procedure WordOnly_Html_ColumnError()
    begin
        ColumnError(Report::"RX Two WordOnly", ReportFormat::Html);
    end;

    [Test]
    procedure RenderRdlc_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderRdlc", ReportFormat::Xml);
    end;

    [Test]
    procedure RenderRdlc_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderRdlc", ReportFormat::Pdf);
    end;

    [Test]
    procedure RenderRdlc_Excel_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderRdlc", ReportFormat::Excel);
    end;

    [Test]
    procedure RenderRdlc_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderRdlc", ReportFormat::Word);
    end;

    [Test]
    procedure RenderWord_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderWord", ReportFormat::Xml);
    end;

    [Test]
    procedure RenderWord_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderWord", ReportFormat::Pdf);
    end;

    [Test]
    procedure RenderWord_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderWord", ReportFormat::Word);
    end;

    [Test]
    procedure RenderWord_Html_ColumnError()
    begin
        ColumnError(Report::"RX Two RenderWord", ReportFormat::Html);
    end;

    [Test]
    procedure Partner_Xml_ColumnError()
    begin
        ColumnError(Report::"RX Two Partner", ReportFormat::Xml);
    end;

    [Test]
    procedure Partner_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two Partner", ReportFormat::Pdf);
    end;

    [Test]
    procedure Partner_Excel_ColumnError()
    begin
        ColumnError(Report::"RX Two Partner", ReportFormat::Excel);
    end;

    [Test]
    procedure Partner_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two Partner", ReportFormat::Word);
    end;

    // Refused by the save table, as on main: BC takes the RDLC layout of a report with both layouts and no default.
    [Test]
    procedure BothNoDefault_Pdf_ColumnError()
    begin
        ColumnError(Report::"RX Two BothNoDefault", ReportFormat::Pdf);
    end;

    [Test]
    procedure BothNoDefault_Excel_ColumnError()
    begin
        ColumnError(Report::"RX Two BothNoDefault", ReportFormat::Excel);
    end;

    [Test]
    procedure BothNoDefault_Word_ColumnError()
    begin
        ColumnError(Report::"RX Two BothNoDefault", ReportFormat::Word);
    end;

    [Test]
    procedure BothNoDefault_Html_UnsupportedFormat()
    begin
        Unsupported(Report::"RX Two BothNoDefault", ReportFormat::Html);
    end;
}

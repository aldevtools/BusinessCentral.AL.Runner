codeunit 50310 "N2 0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TextNumberFormat()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":"1"}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50311 "N2 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EnumNameFormat()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":" einvoice ,PdfA3B,"}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50312 "N2 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UnknownTextFormat()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":"abc"}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50313 "N2 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WideNumberFormat()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":2147483648}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50314 "N2 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DecimalFormat()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":1.0}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error(GetLastErrorText());
    end;
}

codeunit 50315 "N2 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NumberNameList()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"saveformat":"Default,,Einvoice"}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50316 "N2 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure BoolDocument()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"additionalDocuments":[true]}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50317 "N2 7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure BoolProtection()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"protection":{"user":true}}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50318 "N2 8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NullAttachments()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":null}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50319 "N2 9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AttachmentName()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":[{"name":1}]}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50320 "N2 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AttachmentUnknown()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":[{"x":"y"}]}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50321 "N2 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AttachmentRelationship()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":[{"relationship":"Data, Source"}]}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50322 "N2 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AttachmentBadRelationship()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":[{"relationship":"Einvoice"}]}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50323 "N2 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NullAttachment()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"attachments":[null]}');
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N2 Val", '', ReportFormat::Xml, Out);
    end;
}

codeunit 50324 "N2 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ExcelUnknownMember()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('{"Foo":1}');
        Buffer.Data.CreateOutStream(Out);
        asserterror Report.SaveAs(Report::"N2 Xlsx", '', ReportFormat::Excel, Out);
        if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
            Error('got "%1"', GetLastErrorText());
    end;
}

codeunit 50325 "N2 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PrintOnlyIfDetail()
    var
        Log: Codeunit "N2 Log";
        Buffer: Record "N2 Buffer" temporary;
        Out: OutStream;
    begin
        Log.Init('');
        Report.Run(Report::"N2 Poid", false);
        if Log.Take() <> 'true' then
            Error('got "%1"', Log.Take());
    end;
}

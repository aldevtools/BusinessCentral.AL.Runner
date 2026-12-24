codeunit 50211 "NR 0 SaveFormatNull"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveFormatNull()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"saveformat":null}', '');
        asserterror Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50212 "NR 1 SaveFormatNumber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SaveFormatNumber()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"saveformat":0}', '');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;post;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50213 "NR 2 VersionNull"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure VersionNull()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"version":null}', '');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;post;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50214 "NR 3 PrimaryNull"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PrimaryNull()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"primaryDocument":null}', '');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;post;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50215 "NR 4 DocsNullItem"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DocsNullItem()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"additionalDocuments":[null]}', '');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;post;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50216 "NR 5 DocsObjectItem"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DocsObjectItem()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"additionalDocuments":[{}]}', '');
        asserterror Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50217 "NR 6 AttachIntItem"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AttachIntItem()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"attachments":[1,2]}', '');
        asserterror Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50218 "NR 7 ProtThirdKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ProtThirdKey()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"protection":{"other":"a"}}', '');
        asserterror Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50219 "NR 8 ProtIntValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ProtIntValue()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"protection":{"user":1}}', '');
        asserterror Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50220 "NR 9 ProtNullValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ProtNullValue()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"protection":{"user":null}}', '');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;post;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50221 "NR 10 UsedRdlc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UsedRdlc()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"Foo":1}', '');
        Ok := Report.SaveAs(Report::"NR Rdlc", '', ReportFormat::Xml, Out);
        Check(Format(Ok, 0, 9) + ' ' + GetLastErrorText(), 'false Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50222 "NR 11 UsedWord"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UsedWord()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"Foo":1}', '');
        Ok := Report.SaveAs(Report::"NR Word", '', ReportFormat::Xml, Out);
        Check(Format(Ok, 0, 9) + ' ' + GetLastErrorText(), 'false Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50223 "NR 12 NestedStmt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedStmt()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"Foo":1}', '');
        asserterror Report.Run(Report::"NR Outer Stmt", false);
        Check(GetLastErrorText(), 'Unable to deserialize report rendering payload.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50224 "NR 13 NestedUsed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedUsed()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"Foo":1}', '');
        Report.Run(Report::"NR Outer Used", false);
        Check(Log.Take(), 'ext;inner=false;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50225 "NR 14 QuitStmt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure QuitStmt()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'quit');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take() + Format(Buffer.Data.HasValue(), 0, 9), 'ext;false');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50226 "NR 15 QuitUsed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure QuitUsed()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'quit');
        Ok := Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Check(Log.Take() + Format(Ok, 0, 9), 'ext;false');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50227 "NR 16 NestedQuit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedQuit()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'quit');
        Report.SaveAs(Report::"NR Outer Pre", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;after;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50228 "NR 17 NestedBreakPreReport"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedBreakPreReport()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'break');
        Report.SaveAs(Report::"NR Outer Pre", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50229 "NR 18 NestedBreakRow"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedBreakRow()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'break');
        Report.SaveAs(Report::"NR Outer Row", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'row1;ext;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50230 "NR 19 DirectBreak"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DirectBreak()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'break');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50231 "NR 20 NestedBreakPreRendering"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedBreakPreRendering()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'break');
        Report.SaveAs(Report::"NR Outer Rendering", '', ReportFormat::Xml, Out);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50232 "NR 21 NestedSkipPreReport"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedSkipPreReport()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'skip');
        Report.SaveAs(Report::"NR Outer Pre", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'ext;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50233 "NR 22 NestedSkipRow"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedSkipRow()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'skip');
        Report.SaveAs(Report::"NR Outer Row", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'row1;ext;row2;ext;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50234 "NR 23 DirectSkip"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DirectSkip()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'skip');
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50235 "NR 24 NestedSkipPreRendering"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NestedSkipPreRendering()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', 'skip');
        Report.SaveAs(Report::"NR Outer Rendering", '', ReportFormat::Xml, Out);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50236 "NR 25 PdfAttachment"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfAttachment()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"attachments":[{}]}', '');
        asserterror Report.SaveAs(Report::"NR Rdlc", '', ReportFormat::Pdf, Out);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50237 "NR 26 RunRenders"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RunRenders()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('{"version":"1.0.0.0"}', '');
        Report.Run(Report::"NR Rdlc", false);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}

codeunit 50238 "NR 27 DependencyOrder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DependencyOrder()
    var
        Log: Codeunit "NR Log";
        Buffer: Record "NR Buffer" temporary;
        Out: OutStream;
        Ok: Boolean;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Init('', '');
        Report.SaveAs(Report::"NR Dep", '', ReportFormat::Xml, Out);
        Check(Log.Take(), 'dep;main;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got "%1", want "%2"', Got, Want);
    end;
}


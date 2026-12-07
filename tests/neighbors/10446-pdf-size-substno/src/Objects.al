// Neighbors of al-runner issue 10446: the byte size of a placeholder Pdf of a report, kept in a record field and read back, goes
// into StrSubstNo and the text is only logged as telemetry (System Application's EmailDispatcher.LogAttachments). Invented names only.
table 97600 "N46 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97601 "N46 Attachment"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Length; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

report 97602 "N46 Invoice"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset { dataitem(T; "N46 Row") { column(Id; Id) { } } }
    rendering { layout(L) { Type = Word; LayoutFile = './src/N46Invoice.docx'; } }
}

codeunit 97603 "N46 Lib"
{
    // The size of the Pdf, through a field of a stored row as Email Message Attachment.Length holds it.
    procedure PdfSize(): Integer
    var
        R: Record "N46 Row";
        Att: Record "N46 Attachment";
        Tmp: Record "N46 Row" temporary;
        Out: OutStream;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"N46 Invoice", '', ReportFormat::Pdf, Out);
        Att.DeleteAll();
        Att.Id := 1;
        Att.Length := Tmp.Data.Length();
        Att.Insert();
        Att.Get(1);
        exit(Att.Length);
    end;

    procedure Log(Msg: Text)
    begin
        Session.LogMessage('0000CTS', Msg, Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'Category', 'N46');
    end;
}

table 97604 "N46 TextRow"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Txt; Text[100]) { } field(3; Short; Text[10]) { } field(4; C; Code[20]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 97605 "N46 P"
{
    procedure T(): Text
    var Lib: Codeunit "N46 Lib";
    begin
        exit(StrSubstNo('size %1', Lib.PdfSize()));
    end;
}

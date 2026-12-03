// Neighbor of issue 10221: only Base Application's ReportManagement listens to SubstituteReport and OnDocumentReady.
// The static SaveAs of a report with no layout now raises them; the run stays a clean pass (no mark).
report 50130 "N10221B NoLayout"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Line; "Integer")
        {
            DataItemTableView = where(Number = const(1));
            column(Amount; AmountValue) { }

            trigger OnAfterGetRecord()
            begin
                AmountValue := 33;
            end;
        }
    }

    var
        AmountValue: Integer;
}

codeunit 50130 "N10221B Tests"
{
    Subtype = Test;

    [Test]
    procedure Xml_NoLayout_BaseAppOnly_StaysClean()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Xml: Text;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"N10221B NoLayout", '', ReportFormat::Xml, OutStr);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(Xml);
        if not Xml.Contains('>33<') then
            Error('dataset %1', CopyStr(Xml, 1, 200));
    end;
}

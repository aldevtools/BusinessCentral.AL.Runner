// al-runner issue 10221: the reporter's repro, unchanged.
using Microsoft.Foundation.Reporting;
using System.TestLibraries.Utilities;
using System.Utilities;

report 50100 "Base Report"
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
                AmountValue := 1;
            end;
        }
    }

    var
        AmountValue: Integer;
}

report 50101 "Replacement Report"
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
                AmountValue := 2;
            end;
        }
    }

    var
        AmountValue: Integer;
}

codeunit 50100 "Substitute Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, OnAfterSubstituteReport, '', false, false)]
    local procedure Substitute(ReportId: Integer; var NewReportId: Integer)
    begin
        if ReportId = Report::"Base Report" then
            NewReportId := Report::"Replacement Report";
    end;
}

codeunit 50101 "Substitute Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure SaveAsAppliesSubstitution()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Xml: Text;
    begin
        Assert.AreEqual(Report::"Replacement Report", Report.GetSubstituteReportId(Report::"Base Report"), 'Substitute id.');
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"Base Report", '', ReportFormat::Xml, OutStr);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(Xml);
        Assert.IsTrue(Xml.Contains('>2<'), 'Dataset of the replacement report: ' + Xml);
    end;
}

report 61006 "NB Child Language"
{
    UsageCategory = None;
    ProcessingOnly = false;

    dataset
    {
        dataitem(P; "Integer")
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(cNo; Number) { }

            dataitem(C; "Integer")
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(cChild; Number) { }

                trigger OnAfterGetRecord()
                begin
                    CurrReport.Language := 1031;
                end;
            }
        }
    }
}

// A language set by a nested item, after the parent item was opened: refused on main, and still refused.
codeunit 61002 "NB Language Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure N7LanguageSetInChild()
    var
        Temp: Record "NB Src" temporary;
        OutS: OutStream;
    begin
        Temp.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NB Child Language", '', ReportFormat::Xml, OutS);
    end;
}

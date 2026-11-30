// P41: its install code runs a processing-only report whose OnPreReport sets PrintOnlyIfDetail, which stays set until
// the next report run starts.
table 53640 "IS R7 P41 Row"
{
    DataPerCompany = false;
    fields
    {
        field(1; K; Text[50]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

report 53641 "IS R7 P41 Detail"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(R; "IS R7 P41 Row") { }
    }

    trigger OnPreReport()
    begin
        CurrReport.PrintOnlyIfDetail := true;
    end;
}

codeunit 53642 "IS R7 P41 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        Report.Run(Report::"IS R7 P41 Detail", false);
    end;
}

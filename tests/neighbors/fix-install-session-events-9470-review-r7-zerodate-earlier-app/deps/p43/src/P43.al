// P43: its install code catches the failed run of a report whose DataItemTableView holds const(0D) on a Date field.
table 53647 "IS R7 P43 Dated"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { }
        field(2; D; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 53648 "IS R7 P43 Zero"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(X; "IS R7 P43 Dated")
        {
            DataItemTableView = where(D = const(0D));
        }
    }
}

codeunit 53649 "IS R7 P43 Run Zero"
{
    trigger OnRun()
    begin
        Report.Run(Report::"IS R7 P43 Zero", false);
    end;
}

codeunit 53650 "IS R7 P43 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        Commit();
        if not Codeunit.Run(Codeunit::"IS R7 P43 Run Zero") then;
    end;
}

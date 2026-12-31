// One row for every report of this app: a run without a dataset row ends with BC's "report was empty" error, which is
// not what these tests look at.
codeunit 50339 "RV Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "RV Row";
    begin
        Row."No." := 1;
        Row.Insert();
    end;
}

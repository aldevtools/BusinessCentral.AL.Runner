// P36: its install code makes a temporary file and closes it; the count that names the next temporary file moves.
codeunit 53621 "IS R6 P36 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        F: File;
    begin
        F.CreateTempFile();
        F.Close();
    end;
}

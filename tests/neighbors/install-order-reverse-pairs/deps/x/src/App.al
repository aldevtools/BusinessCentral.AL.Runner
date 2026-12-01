codeunit 73410 "IORP X Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "IORP Hub";
    begin
        Hub.Note('X');
    end;
}

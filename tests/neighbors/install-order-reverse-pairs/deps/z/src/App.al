codeunit 73430 "IORP Z Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "IORP Hub";
    begin
        Hub.Note('Z');
    end;
}

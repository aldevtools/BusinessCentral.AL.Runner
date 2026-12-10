codeunit 73420 "IORP Y Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "IORP Hub";
    begin
        Hub.Note('Y');
    end;
}

codeunit 69420 "SI Trial B4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Shared: Record "SI Trial Shared";
    begin
        // the same row in every one of B2 to B5: four installs whose order matters, more than the runner tries
        Shared."Code" := 'SHARED';
        Shared.Owner := 'B4';
        if not Shared.Insert() then
            Shared.Modify();
    end;
}

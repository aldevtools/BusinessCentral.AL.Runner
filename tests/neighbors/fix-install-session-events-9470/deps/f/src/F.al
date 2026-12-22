// F: per-database install code only, and an OnCompanyOpen subscriber.
codeunit 52962 "IS F Install"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('F install per database');
    end;
}

codeunit 52963 "IS F Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('F OnCompanyOpen');
    end;
}

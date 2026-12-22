codeunit 72060 "WIO P4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('P4');
    end;
}

codeunit 72061 "WIO P4 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WIO Hub", 'OnStep', '', false, false)]
    local procedure OnStep(Installing: Text)
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Note('SUB', 'P4', Installing);
    end;
}

codeunit 72050 "WIO P3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('P3');
    end;
}

codeunit 72051 "WIO P3 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WIO Hub", 'OnStep', '', false, false)]
    local procedure OnStep(Installing: Text)
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Note('SUB', 'P3', Installing);
    end;
}

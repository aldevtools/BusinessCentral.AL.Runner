codeunit 72030 "WIO P1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('P1');
    end;
}

codeunit 72031 "WIO P1 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WIO Hub", 'OnStep', '', false, false)]
    local procedure OnStep(Installing: Text)
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Note('SUB', 'P1', Installing);
    end;
}

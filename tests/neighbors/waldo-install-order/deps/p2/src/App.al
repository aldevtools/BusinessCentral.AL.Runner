codeunit 72040 "WIO P2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('P2');
    end;
}

codeunit 72041 "WIO P2 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WIO Hub", 'OnStep', '', false, false)]
    local procedure OnStep(Installing: Text)
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Note('SUB', 'P2', Installing);
    end;
}

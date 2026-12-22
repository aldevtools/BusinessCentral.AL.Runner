codeunit 72010 "WIO C1 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('C1');
    end;
}

codeunit 72011 "WIO C1 Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"WIO Hub", 'OnStep', '', false, false)]
    local procedure OnStep(Installing: Text)
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Note('SUB', 'C1', Installing);
    end;
}

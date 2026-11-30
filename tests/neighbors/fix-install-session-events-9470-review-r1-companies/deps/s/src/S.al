// A dependency app whose Company Triggers subscriber sets a flag of its SingleInstance codeunit.
codeunit 53435 "IS R1 Flag"
{
    SingleInstance = true;

    var
        Flag: Boolean;

    procedure Set()
    begin
        Flag := true;
    end;

    procedure IsSet(): Boolean
    begin
        exit(Flag);
    end;
}

codeunit 53436 "IS R1 Companies S Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        F: Codeunit "IS R1 Flag";
    begin
        F.Set();
    end;
}

table 50150 "NB OC Dep Arm"
{
    DataPerCompany = false;
    fields { field(1; PK; Code[10]) { } }
    keys { key(PK; PK) { } }
}

table 50151 "NB OC Dep Row"
{
    fields { field(1; PK; Code[10]) { } }
    keys { key(PK; PK) { } }
}

codeunit 50152 "NB OC Dep Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "NB OC Dep Arm";
        Row: Record "NB OC Dep Row";
    begin
        if not Arm.IsEmpty() then
            if Row.FindFirst() then;
    end;
}

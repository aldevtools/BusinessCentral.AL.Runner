// Partner app (publisher AZ Partner Co): the subscriber fills 9034 by a direct call: Initialized only, outside any raise (the measured shape).
table 60931 "AZP Tab"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 60934 "AZP Login 1"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        T: Record "AZP Tab";
        Z: Codeunit "Azure AD User Subscribers";
    begin
        Z.Fill();
    end;
}

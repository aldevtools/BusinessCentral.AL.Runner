// Partner app (publisher AZ Partner Co): two login subscribers of the partner app change 9034 (Fill, then IsAzure).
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

codeunit 60935 "AZP Login 2"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        T: Record "AZP Tab";
        Z: Codeunit "Azure AD User Subscribers";
    begin
        Z.SetAzure();
    end;
}

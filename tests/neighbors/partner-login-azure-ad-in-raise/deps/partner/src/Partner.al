// Partner app (publisher AZ Partner Co): the subscriber inserts a row; 9034 fills inside the insert raise (another place).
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
        T.K := 1;
        T.Insert();
    end;
}

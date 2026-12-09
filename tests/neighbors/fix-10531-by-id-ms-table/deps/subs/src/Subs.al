// A partner dependency app of the app under test: bare-id subscribers (a table of Microsoft's (50550), its own table,
// a partner table and a partner codeunit of the publisher app).
table 50530 "NB Dep Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50531 "NB Dep Ms Table"
{
    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterInsertEvent', '', false, false)]
    local procedure DepMsInsert(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepMs');
    end;
}

codeunit 50532 "NB Dep Own Table"
{
    [EventSubscriber(ObjectType::Table, 50530, 'OnAfterInsertEvent', '', false, false)]
    local procedure DepOwnInsert(var Rec: Record "NB Dep Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepOwn');
    end;
}

codeunit 50533 "NB Dep Partner Table"
{
    [EventSubscriber(ObjectType::Table, 50520, 'OnAfterDeleteEvent', '', false, false)]
    local procedure DepPartnerDelete(var Rec: Record "NB Pub Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepPartner');
    end;
}

codeunit 50534 "NB Dep Partner Codeunit"
{
    [EventSubscriber(ObjectType::Codeunit, 50522, 'OnPing', '', false, false)]
    local procedure DepPing()
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepPing');
    end;
}

// A partner dependency app of the app under test: bare-id subscribers (a table of Microsoft's (50550), its own table,
// a partner table and a partner codeunit of the publisher app).
table 50530 "NB Dep Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50531 "NB Dep Ms Table"
{
    [EventSubscriber(ObjectType::Table, 50550, 'OnBeforeInsertEvent', '', false, false)]
    local procedure DepMsBeforeInsert(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepBeforeInsert');
    end;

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

// By id on table 50552 OnAfterModifyEvent (the order between the apps is not measured for this event) and on 50555 OnBeforeModifyEvent
// with the Skip flags true, true (measured, SbiMsTableTests.al:546).
codeunit 50535 "NB Dep Ms Order"
{
    [EventSubscriber(ObjectType::Table, 50552, 'OnAfterModifyEvent', '', false, false)]
    local procedure DepOrderModify(var Rec: Record "NB Ms Order Row"; var xRec: Record "NB Ms Order Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepOrderModify');
    end;

    [EventSubscriber(ObjectType::Table, 50555, 'OnBeforeModifyEvent', '', true, true)]
    local procedure DepBeforeModify(var Rec: Record "NB Ms Modify Row"; var xRec: Record "NB Ms Modify Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepBeforeModify');
    end;
}

// By name on table 50553 OnAfterModifyEvent: the name form in both apps, main's answer.
codeunit 50536 "NB Dep Ms Name"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Ms Name Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure DepNameModify(var Rec: Record "NB Ms Name Row"; var xRec: Record "NB Ms Name Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepNameModify');
    end;
}

// Cells added in round 2 (corpus PR 2079, 30ac21666): OnBeforeDeleteEvent with Skip flags true, true (:849, :866) and OnBeforeModifyEvent
// with mixed flags (:902, :914), both by id on a table of Microsoft's.
codeunit 50537 "NB Dep Ms Round2"
{
    [EventSubscriber(ObjectType::Table, 50557, 'OnBeforeDeleteEvent', '', true, true)]
    local procedure DepBeforeDelete(var Rec: Record "NB Ms Del Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepBeforeDelete');
    end;

    [EventSubscriber(ObjectType::Table, 50558, 'OnBeforeModifyEvent', '', false, true)]
    local procedure DepMixModify(var Rec: Record "NB Ms MixMod Row"; var xRec: Record "NB Ms MixMod Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('DepMixModify');
    end;
}

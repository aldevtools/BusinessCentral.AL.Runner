// Bare-id subscribers of the app under test, each in a codeunit of its own so a refusal reaches only the tests that use it.
codeunit 50500 "NB Aut Ms Events"
{
    [EventSubscriber(ObjectType::Table, 50550, 'OnBeforeInsertEvent', '', false, false)]
    local procedure AutBeforeInsert(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBeforeInsert');
    end;

    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterInsertEvent', '', false, false)]
    local procedure AutAfterInsert(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutAfterInsert');
    end;

    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterValidateEvent', 'Description', false, false)]
    local procedure AutValidate(var Rec: Record "NB Ms Row"; var xRec: Record "NB Ms Row"; CurrFieldNo: Integer)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutValidate');
    end;

    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterModifyEvent', '', false, false)]
    local procedure AutModify(var Rec: Record "NB Ms Row"; var xRec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutModify');
    end;

    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterDeleteEvent', '', false, false)]
    local procedure AutDelete(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutDelete');
    end;
}

codeunit 50501 "NB Aut Ms Skip Flags"
{
    [EventSubscriber(ObjectType::Table, 50556, 'OnAfterInsertEvent', '', true, true)]
    local procedure AutSkipInsert(var Rec: Record "NB Ms Skip Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutSkip');
    end;
}

codeunit 50502 "NB Aut Ms Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterDeleteEvent', '', false, false)]
    local procedure AutManualDelete(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutManual');
    end;
}

codeunit 50503 "NB Aut Ms Other Event"
{
    [EventSubscriber(ObjectType::Table, 50551, 'OnBeforeDeleteEvent', '', false, false)]
    local procedure AutBeforeDelete(var Rec: Record "NB Ms Other Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBeforeDelete');
    end;
}

codeunit 50504 "NB Aut Partner Table"
{
    [EventSubscriber(ObjectType::Table, 50520, 'OnAfterModifyEvent', '', false, false)]
    local procedure AutPartnerModify(var Rec: Record "NB Pub Row"; var xRec: Record "NB Pub Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutPartner');
    end;
}

// By id on table 50552 OnAfterModifyEvent: the dependency app subscribes to the same event (NB Dep Ms Order).
codeunit 50505 "NB Aut Ms Order"
{
    [EventSubscriber(ObjectType::Table, 50552, 'OnAfterModifyEvent', '', false, false)]
    local procedure AutOrderModify(var Rec: Record "NB Ms Order Row"; var xRec: Record "NB Ms Order Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutOrderModify');
    end;

    [EventSubscriber(ObjectType::Table, 50555, 'OnBeforeModifyEvent', '', true, true)]
    local procedure AutBeforeModify(var Rec: Record "NB Ms Modify Row"; var xRec: Record "NB Ms Modify Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBeforeModify');
    end;
}

// By name on table 50553 OnAfterModifyEvent, as the dependency app's subscriber (NB Dep Ms Name).
codeunit 50506 "NB Aut Ms Name"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Ms Name Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AutNameModify(var Rec: Record "NB Ms Name Row"; var xRec: Record "NB Ms Name Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutNameModify');
    end;
}

// The Skip flags differ (true, false): not measured.
codeunit 50507 "NB Aut Ms Mixed Flags"
{
    [EventSubscriber(ObjectType::Table, 50554, 'OnAfterInsertEvent', '', true, false)]
    local procedure AutMixedInsert(var Rec: Record "NB Ms Mixed Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutMixed');
    end;
}

// A subscriber by name whose codeunit id (50560) is above the dependency app's (50531): the order between the apps is the
// apps', not the ids'.
codeunit 50560 "NB Aut Ms High"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Ms Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AutHigh(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutHigh');
    end;
}

// Cells added in round 2 (corpus PR 2079, 30ac21666): OnBeforeDeleteEvent with Skip flags true, true (:849, :866) and OnBeforeModifyEvent
// with mixed flags (:902, :914), both by id on a table of Microsoft's.
codeunit 50508 "NB Aut Ms Round2"
{
    [EventSubscriber(ObjectType::Table, 50557, 'OnBeforeDeleteEvent', '', true, true)]
    local procedure AutBeforeDelete(var Rec: Record "NB Ms Del Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBeforeDelete');
    end;

    [EventSubscriber(ObjectType::Table, 50558, 'OnBeforeModifyEvent', '', true, false)]
    local procedure AutMixModify(var Rec: Record "NB Ms MixMod Row"; var xRec: Record "NB Ms MixMod Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutMixModify');
    end;
}

// Round 3: the app under test, by id, on the dependency app's table 50520 (SbiMsTableTests.al, commit afff8fe04 :1506-:1681).
codeunit 50511 "NB Aut Pub Round3"
{
    [EventSubscriber(ObjectType::Table, 50527, 'OnBeforeDeleteEvent', '', true, true)]
    local procedure AutPubBeforeDelete(var Rec: Record "NB Pub Del Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBD');
    end;

    [EventSubscriber(ObjectType::Table, 50520, 'OnBeforeModifyEvent', '', false, true)]
    local procedure AutPubMixModify(var Rec: Record "NB Pub Row"; var xRec: Record "NB Pub Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutMix');
    end;
}

// Mixed Skip flags on OnAfterInsertEvent of a dependency app's table: not measured.
codeunit 50512 "NB Aut Pub Mixed Insert"
{
    [EventSubscriber(ObjectType::Table, 50524, 'OnAfterInsertEvent', '', true, false)]
    local procedure AutPubMixedInsert(var Rec: Record "NB Pub Mixed Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutPubMixed');
    end;
}

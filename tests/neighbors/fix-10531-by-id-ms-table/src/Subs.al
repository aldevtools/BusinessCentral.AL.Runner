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
    [EventSubscriber(ObjectType::Table, 50550, 'OnAfterInsertEvent', '', true, true)]
    local procedure AutSkipInsert(var Rec: Record "NB Ms Row"; RunTrigger: Boolean)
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
    [EventSubscriber(ObjectType::Table, 50551, 'OnBeforeModifyEvent', '', false, false)]
    local procedure AutBeforeModify(var Rec: Record "NB Ms Other Row"; var xRec: Record "NB Ms Other Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('AutBeforeModify');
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

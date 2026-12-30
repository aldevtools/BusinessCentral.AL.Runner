// A second dependency app: its login subscriber changes a holder of the first one.
codeunit 60930 "PL Login Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Two: Codeunit "PL Two Logins";
    begin
        Two.Fill('two');
    end;
}

// Changes holders of the first app by other ways than its login subscriber.
codeunit 60931 "PL Other Ways Two"
{
    [EventSubscriber(ObjectType::Table, Database::"PL Tab", 'OnAfterModifyEvent', '', false, false)]
    local procedure Modified(var Rec: Record "PL Tab"; var xRec: Record "PL Tab"; RunTrigger: Boolean)
    var
        ByModify: Codeunit "PL By Modify";
    begin
        ByModify.Change();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PL Login", 'OnPartnerLogged', '', false, false)]
    local procedure Logged()
    var
        ByEvent: Codeunit "PL By Event";
    begin
        ByEvent.Change();
    end;

    // Runs only in the second run: the first one runs the apps under test's own subscribers of this event alone.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        ByCompleted: Codeunit "PL By Completed";
    begin
        ByCompleted.Add('completed');
    end;
}

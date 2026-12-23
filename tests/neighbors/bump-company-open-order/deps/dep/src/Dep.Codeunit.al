// The dependency app: the log both apps write to, and its own Company Triggers subscribers with codeunit ids above this
// app's (the id order and the dependency order disagree: the dependency app is first in BC's order for apps under test).
codeunit 50300 "NB COO Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    begin
        exit(Entries);
    end;
}

codeunit 50390 "NB COO Dep Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('dep-open');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('dep-completed');
    end;
}

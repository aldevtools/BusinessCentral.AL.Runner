// The dependency app: Company Triggers subscribers that run in the install session of the app under test.
table 50090 "NB CT Dep Open"
{
    fields { field(1; K; Code[10]) { } }
}

table 50091 "NB CT Dep Shared"
{
    fields { field(1; K; Code[10]) { } }
}

table 50092 "NB CT Dep Completed"
{
    fields { field(1; K; Code[10]) { } }
}

codeunit 50093 "NB CT Dep Subs"
{
    // Read only by the main app's per-company install routine and by a test.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        R: Record "NB CT Dep Open";
    begin
        R.K := 'OPEN';
        if R.Insert() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        R: Record "NB CT Dep Completed";
    begin
        R.K := 'DONE';
        if R.Insert() then;
    end;
}

// Writes the table the main app's OnCompanyOpen subscriber reads.
codeunit 50094 "NB CT Dep Shared Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        S: Record "NB CT Dep Shared";
    begin
        S.K := 'DEP';
        if S.Insert() then;
    end;
}

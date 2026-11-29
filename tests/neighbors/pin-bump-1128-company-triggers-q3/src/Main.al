// The app under test: its own Company Triggers subscribers and per-company install routine.
table 50070 "NB CT Install Log"
{
    fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } }
}

table 50071 "NB CT Open Log"
{
    fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } }
}

table 50072 "NB CT Same App"
{
    fields { field(1; K; Code[10]) { } }
}

table 50073 "NB CT Same App Log"
{
    fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } }
}

table 50074 "NB CT Other"
{
    fields { field(1; K; Code[10]) { } }
}

table 50075 "NB CT Open Completed Log"
{
    fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } }
}

codeunit 50076 "NB CT Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Dep: Record "NB CT Dep Open";
        L: Record "NB CT Install Log";
    begin
        L.K := 'INST';
        L.Seen := Dep.Get('OPEN');
        if L.Insert() then;
    end;
}

// Reads the table the dependency app's OnCompanyOpen subscriber writes: one event, two apps, a shared table.
codeunit 50077 "NB CT Main Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        S: Record "NB CT Dep Shared";
        L: Record "NB CT Open Log";
    begin
        L.K := 'OPEN';
        L.Seen := S.Get('DEP');
        if L.Insert() then;
    end;
}

// Two subscribers of this app to one event share a table: their order inside one app is ascending codeunit id.
codeunit 50078 "NB CT Same A"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        R: Record "NB CT Same App";
    begin
        R.K := 'A';
        if R.Insert() then;
    end;
}

codeunit 50079 "NB CT Same B"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        R: Record "NB CT Same App";
        L: Record "NB CT Same App Log";
    begin
        L.K := 'B';
        L.Seen := R.Get('A');
        if L.Insert() then;
    end;
}

// Reads at OnCompanyOpen what the dependency app writes at OnCompanyOpenCompleted: two events, no shared event.
codeunit 50080 "NB CT Main Open Reads Completed"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        R: Record "NB CT Dep Completed";
        L: Record "NB CT Open Completed Log";
    begin
        L.K := 'OPEN';
        L.Seen := R.Get('DONE');
        if L.Insert() then;
    end;
}

// A dependency app of its own: its Company Triggers subscriber writes an ordinary table and, also the
// table that System Application's System Initialization writes only for a session with a client.
table 50350 "N10774 Dep Row"
{
    fields { field(1; Id; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50350 "N10774 Dep Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Row: Record "N10774 Dep Row";
        Values: Record "Signup Context Values";
    begin
        // Every run of the subscriber adds a row: how many rows the tests see depends on how many install sessions ran it.
        Values.Init();
        Values."Primary Key" := CopyStr(Format(Values.Count() + 1), 1, MaxStrLen(Values."Primary Key"));
        Values.Insert();
        Row.Id := CopyStr(Format(Row.Count() + 1), 1, MaxStrLen(Row.Id));
        Row.Insert();
    end;
}

// Per-company install code: the dependency app has an install session of its own, which raises the Company Triggers.
codeunit 50351 "N10774 Dep Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

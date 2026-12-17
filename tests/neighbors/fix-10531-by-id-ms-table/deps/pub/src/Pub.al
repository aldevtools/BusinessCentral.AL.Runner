// A partner publisher app: a table, a codeunit with an event, and the log every subscriber writes to.
table 50520 "NB Pub Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50521 "NB Pub Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Clear()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Text(): Text
    begin
        exit(Entries);
    end;

    procedure Has(Entry: Text): Boolean
    begin
        exit(Entries.Contains(Entry + ';'));
    end;
}

codeunit 50522 "NB Pub Events"
{
    procedure Raise()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}

table 50524 "NB Pub Mixed Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50527 "NB Pub Del Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50525 "NB Pub Own Mixed Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// Round 3 (corpus PR 2079, commit afff8fe04): this app's own table 50520 by id, the app under test subscribes too (NB Aut Pub Round3).
codeunit 50523 "NB Pub Own Subs"
{
    [EventSubscriber(ObjectType::Table, 50520, 'OnAfterModifyEvent', '', false, false)]
    local procedure PubModify(var Rec: Record "NB Pub Row"; var xRec: Record "NB Pub Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('PubModify');
    end;

    [EventSubscriber(ObjectType::Table, 50527, 'OnBeforeDeleteEvent', '', true, true)]
    local procedure PubBeforeDelete(var Rec: Record "NB Pub Del Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('PubBD');
    end;

    [EventSubscriber(ObjectType::Table, 50520, 'OnBeforeModifyEvent', '', true, false)]
    local procedure PubMixModify(var Rec: Record "NB Pub Row"; var xRec: Record "NB Pub Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('PubMix');
    end;
}

// Mixed Skip flags on OnAfterInsertEvent of its own table: not measured.
codeunit 50526 "NB Pub Own Mixed Insert"
{
    [EventSubscriber(ObjectType::Table, 50525, 'OnAfterInsertEvent', '', true, false)]
    local procedure PubMixedInsert(var Rec: Record "NB Pub Own Mixed Row"; RunTrigger: Boolean)
    var
        L: Codeunit "NB Pub Log";
    begin
        L.Add('PubMixedInsert');
    end;
}

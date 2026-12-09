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

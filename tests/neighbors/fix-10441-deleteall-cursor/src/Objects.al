// The log of the neighbors: what each row's OnDelete or delete subscriber saw.
codeunit 70800 "NDC Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

// Its own OnDelete logs the row and Rec's filters, then (Mode 1) sets Rec's view to its own row, which ends a
// DeleteAll(true) of AL code on a Record variable (corpus PR 2032 DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop).
table 70801 "NDC Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Mode; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "NDC Log";
    begin
        Log.Add(Format("Entry No."));
        if Mode = 1 then
            SetRange("Entry No.", "Entry No.");
    end;
}

// No trigger; its delete subscribers log the row and (Mode 1) set Rec's view to its own row.
table 70802 "NDC Evt"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Mode; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 70803 "NDC Evt Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NDC Evt", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDelete(var Rec: Record "NDC Evt"; RunTrigger: Boolean)
    var
        Log: Codeunit "NDC Log";
    begin
        Log.Add(Format(Rec."Entry No."));
        if Rec.Mode = 1 then
            Rec.SetRange("Entry No.", Rec."Entry No.");
    end;
}

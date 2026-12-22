// Review round 5 of the xRec of Insert and Delete (`records/insert_delete_xrec.rs`): a served xRec flags a test only where the
// test can read the part that differs from main's xRec. Tables and extensions are in the app under test (a measured placement).

// No procedure names xRec; OnDelete reads only xRec's fields; OnModify names xRec, so the table's code names xRec.
table 51900 "NR5 Quiet"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnModify()
    begin
        LastXName := xRec.Name;
    end;

    trigger OnDelete()
    begin
        LastXName := xRec.Name;
        DeletedXNames += xRec.Name + ';';
    end;

    procedure GetName(): Text
    begin
        exit(Name);
    end;

    procedure GetDeletedXNames(): Text
    begin
        exit(DeletedXNames);
    end;

    var
        LastXName: Text;
        DeletedXNames: Text;
}

tableextension 51901 "NR5 Quiet Ext" extends "NR5 Quiet"
{
    trigger OnInsert()
    begin
        Inserted += 1;
    end;

    var
        Inserted: Integer;
}

// A procedure reads xRec; OnDelete reads xRec's filters.
table 51902 "NR5 Reader"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
    trigger OnDelete()
    begin
        XFilters += xRec.GetFilters() + ';';
    end;

    procedure ReadXName(): Text
    begin
        exit(xRec.Name);
    end;

    var
        XFilters: Text;
}

tableextension 51903 "NR5 Reader Ext" extends "NR5 Reader"
{
    trigger OnInsert()
    begin
        Inserted += 1;
    end;

    var
        Inserted: Integer;
}

codeunit 51904 "NR5 Subs"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NR5 Quiet", 'OnBeforeInsertEvent', '', false, false)]
    local procedure QuietBeforeInsert(var Rec: Record "NR5 Quiet"; RunTrigger: Boolean)
    begin
        Seen := Rec.GetName();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR5 Reader", 'OnBeforeInsertEvent', '', false, false)]
    local procedure ReaderBeforeInsert(var Rec: Record "NR5 Reader"; RunTrigger: Boolean)
    begin
        Seen := Rec.ReadXName();
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;

    var
        Seen: Text;
}

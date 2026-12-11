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

// Its own OnDelete logs the row, then (Mode 1) sets Rec's view to its own row, which ends a DeleteAll(true) of AL code on
// a Record variable (corpus PR 2032 at 6acb0cd2 DeleteAllRowViewTests.al:383 DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop),
// (Mode 2) sets Rec's load fields to Mode (an Integer field), (Mode 3) narrows Rec's view to rows 1, 4 and 5, or (Mode 4)
// sets it to row 3.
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
        if Mode = 2 then
            SetLoadFields(Mode);
        if Mode = 3 then
            SetFilter("Entry No.", '1|4..5');
        if Mode = 4 then
            SetRange("Entry No.", 3);
    end;
}

// Its own OnDelete changes Note, then validates Aux, whose OnValidate logs xRec's Note and filters (the shape of corpus PR
// 2010 XRecOwnValidateTests.al T0_DeleteAll_Range). The Global Triggers' OnDatabaseDelete is on for it ("NDC Global").
table 70802 "NDC Own"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "NDC Log";
            begin
                Log.Add(xRec.Note + '/' + xRec.GetFilters());
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    begin
        Note := 'TRIG';
        Validate(Aux, 7);
    end;
}

codeunit 70803 "NDC Global"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NDC Own" then
            OnDatabaseDelete := true;
    end;
}

// The table of the round-3 cells' shape with a delete event subscriber ("NDC Evt Subs"): its own OnDelete logs the row
// and (Mode 1) sets Rec's view to its own row. In another company no cell measures a subscriber.
table 70805 "NDC Evt Row"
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

// OnBeforeDeleteEvent subscribers that do nothing to Rec, on "NDC Evt Row" and "NDC TT Evt Row".
codeunit 70806 "NDC Evt Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NDC Evt Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure EvtRowBeforeDelete(var Rec: Record "NDC Evt Row"; RunTrigger: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NDC TT Evt Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure TTEvtRowBeforeDelete(var Rec: Record "NDC TT Evt Row"; RunTrigger: Boolean)
    begin
    end;
}

// TableType = Temporary, its own OnDelete as "NDC Row"'s: the shape of corpus PR 2032 DeleteAllRowViewTests.al
// DeleteAllTrue_TableTypeTemporary_* (:1899-1976 at 6acb0cd2).
table 70807 "NDC TT Row"
{
    TableType = Temporary;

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

// Its own OnDelete logs the row and Rec's filters, and from the second row on whether Grp is loaded, then reads Mode, which
// row 1 (Mode 1) leaves out of the load fields it sets (SetLoadFields(Note)).
table 70808 "NDC Load Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Mode; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; Grp; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Log: Codeunit "NDC Log";
        Line: Text;
    begin
        Line := Format("Entry No.") + ' ' + GetFilters();
        if "Entry No." > 1 then
            Line += ' ' + Format(AreFieldsLoaded(Grp));
        Log.Add(Line);
        if Mode = 1 then
            SetLoadFields(Note);
    end;
}

// "NDC TT Row" with a delete event subscriber ("NDC Evt Subs"), which no cell measures on a TableType = Temporary table.
table 70809 "NDC TT Evt Row"
{
    TableType = Temporary;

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

// "NDC Row" with DataPerCompany = false: one set of rows for every company, which no cell measures after ChangeCompany.
table 70810 "NDC Shared Row"
{
    DataPerCompany = false;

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

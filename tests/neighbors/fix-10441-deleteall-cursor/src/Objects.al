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
// a Record variable (corpus PR 2032 DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop), (Mode 2) sets Rec's load
// fields, or (Mode 3) narrows Rec's view to rows 1, 4 and 5.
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

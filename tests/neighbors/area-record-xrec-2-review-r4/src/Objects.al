// The table of record/validate/XRecTableProcThroughCodeunit.al in small, with its field Note (4, Text[30], :84): Value's
// OnValidate calls a local procedure, which calls a codeunit, which calls a procedure of the table that reads xRec (way 3).
table 50400 "XR4 Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer)
        {
            trigger OnValidate()
            begin
                CallMover();
            end;
        }
        field(3; Seen; Integer) { }
        field(4; Note; Text[30]) { }
        field(5; Extra; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    procedure ReadXRec()
    begin
        Rec.Seen := xRec.Value;
    end;

    local procedure CallMover()
    var
        Mover: Codeunit "XR4 Mover";
    begin
        Mover.ReadXRec(Rec);
    end;
}

codeunit 50401 "XR4 Mover"
{
    procedure ReadXRec(var Item: Record "XR4 Item")
    begin
        Item.ReadXRec();
    end;
}

codeunit 50402 "XR4 Lib"
{
    // The row T1 with Value 10, inserted by Item itself after a DeleteAll (the corpus's AfterInsert, :336-345).
    procedure AfterInsert(var Item: Record "XR4 Item")
    begin
        Item.DeleteAll();
        Item.Init();
        Item."No." := 'T1';
        Item.Value := 10;
        Item.Insert(false);
    end;

    procedure Expect(Seen: Integer; Want: Integer)
    begin
        if Seen <> Want then
            Error('seen=%1', Seen);
    end;
}

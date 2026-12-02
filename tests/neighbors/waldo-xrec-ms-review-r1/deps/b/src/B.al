// Extensions of app B: one per table, each logs its tag with xRec.Name.

tableextension 60100 "NXR B Hdr" extends "NXR Hdr"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('B=' + xRec.Name);
    end;
}

tableextension 60101 "NXR B Line" extends "NXR Line"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('B=' + xRec.Name);
    end;
}

tableextension 60102 "NXR B Item" extends "NXR Item"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        if Rec.IsTemporary() then
            Error('temporary');
        Log.Add('B=' + xRec.Name);
    end;
}


// Stand-in, in this partner app, of a table id of corpus PR 1829 (23, Vendor): no Base Application table (orchestrator
// note on the review of PR 9999: a gate reads Base Application's objects by app id).
table 23 "NXR Partner Vendor"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

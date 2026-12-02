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


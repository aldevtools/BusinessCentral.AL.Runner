// Extensions of app C: one per table, each logs its tag with xRec.Name.

tableextension 60200 "NXR C Hdr" extends "NXR Hdr"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('C=' + xRec.Name);
    end;
}

tableextension 60201 "NXR C Line" extends "NXR Line"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('C=' + xRec.Name);
    end;
}

tableextension 60202 "NXR C Item" extends "NXR Item"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('C=' + xRec.Name);
    end;
}


tableextension 60203 "NXR C Partner Vendor" extends "NXR Partner Vendor"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        if Rec.IsTemporary() then
            Error('temporary');
        Log.Add('C=' + xRec.Name);
    end;
}

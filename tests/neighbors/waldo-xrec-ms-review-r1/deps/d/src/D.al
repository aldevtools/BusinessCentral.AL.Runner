// Extensions of app D: one per table, each logs its tag with xRec.Name.

tableextension 60300 "NXR D Hdr" extends "NXR Hdr"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('D=' + xRec.Name);
    end;
}

tableextension 60301 "NXR D Line" extends "NXR Line"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('D=' + xRec.Name);
    end;
}

tableextension 60302 "NXR D Item" extends "NXR Item"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('D=' + xRec.Name);
    end;
}


// The main app's extensions. On "NXR Hdr" two of them declare OnAfterInsert (review of PR 9995 r1, H1); on "NXR Line" two
// declare different triggers; on "NXR Item" one.

tableextension 50001 "NXR M1 Hdr" extends "NXR Hdr"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M1=' + xRec.Name);
    end;
}

tableextension 50002 "NXR M2 Hdr" extends "NXR Hdr"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M2=' + xRec.Name);
    end;
}

tableextension 50003 "NXR M1 Line" extends "NXR Line"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M1=' + xRec.Name);
    end;
}

tableextension 50004 "NXR M2 Line" extends "NXR Line"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M2=' + xRec.Name);
    end;
}

tableextension 50005 "NXR M Item" extends "NXR Item"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M=' + xRec.Name);
    end;
}

tableextension 50006 "NXR M Partner Vendor" extends "NXR Partner Vendor"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M=' + xRec.Name);
    end;
}

// One extension on the stand-in Customer (table 18 of NXR A, not Base Application's app id).
tableextension 50009 "NXR M Customer" extends "NXR Customer"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NXR Log";
    begin
        Log.Add('M=' + xRec.Name);
    end;
}

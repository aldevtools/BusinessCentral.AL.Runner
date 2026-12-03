// Table extensions of the neighbor: see src/Tests.al for the shapes.
tableextension 50500 "NB M Many M1" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD');
    end;

}

tableextension 50501 "NB M Many M2" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD');
    end;

}

tableextension 50502 "NB M OnIns M1" extends "NB ETO OnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.I');
    end;

}

tableextension 50503 "NB M Partial M1" extends "NB ETO Partial"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;

}

tableextension 50504 "NB M Partial M2" extends "NB ETO Partial"
{
    fields
    {
        field(50504; "M2 Note"; Text[10]) { }
    }
}

tableextension 50505 "NB M FourInApp M1" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;

}

tableextension 50506 "NB M FourInApp M2" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.BI');
    end;

}

tableextension 50507 "NB M FourInApp M3" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.BI');
    end;

}

tableextension 50508 "NB M FourInApp M4" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M4.BI');
    end;

}

tableextension 50509 "NB M Mixed M1" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;

}

tableextension 50510 "NB M Mixed M2" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.BI');
    end;

}

tableextension 50511 "NB M XRec M1" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AI=' + xRec.Name);
    end;

}

tableextension 50512 "NB M XRec M2" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AI=' + xRec.Name);
    end;

}

tableextension 50513 "NB M XRecOnIns M1" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AI=' + xRec.Name);
    end;

}

tableextension 50514 "NB M XRecOnIns M2" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AI=' + xRec.Name);
    end;

}

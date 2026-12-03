// Table extensions of the neighbor: see src/Tests.al for the shapes.
tableextension 50400 "NB D Many D1" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD');
    end;

}

tableextension 50401 "NB D Many D2" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD');
    end;

}

tableextension 50402 "NB D OnIns D1" extends "NB ETO OnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.I');
    end;

}

tableextension 50403 "NB D Partial D1" extends "NB ETO Partial"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50404 "NB D NameOrder D1" extends "NB ETO NameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50405 "NB D FourInApp D1" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50406 "NB D TwoApps D1" extends "NB ETO TwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50407 "NB D TwoApps D2" extends "NB ETO TwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;

}

tableextension 50408 "NB D Mixed D1" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50409 "NB D Mixed D2" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;

}

tableextension 50410 "NB D XRec D1" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AI=' + xRec.Name);
    end;

}

tableextension 50411 "NB D XRec D2" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AI=' + xRec.Name);
    end;

}

tableextension 50412 "NB D XRecOnIns D1" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AI=' + xRec.Name);
    end;

}

tableextension 50413 "NB D XRecOnIns D2" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AI=' + xRec.Name);
    end;

}

tableextension 50414 "NB D SameOrder D1" extends "NB ETO SameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

}

tableextension 50415 "NB D SameOrder D2" extends "NB ETO SameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;

}

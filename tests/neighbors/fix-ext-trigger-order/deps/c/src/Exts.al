// Table extensions of the neighbor: see src/Tests.al for the shapes.
tableextension 50300 "NB C Many C1" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD');
    end;

}

tableextension 50301 "NB C Many C2" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AD');
    end;

}

tableextension 50302 "NB C OnIns C1" extends "NB ETO OnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.I');
    end;

}

tableextension 50303 "NB C Partial C1" extends "NB ETO Partial"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

}

tableextension 50304 "NB C NameOrder C1" extends "NB ETO NameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

}

tableextension 50305 "NB C FourInApp C1" extends "NB ETO FourInApp"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

}

tableextension 50306 "NB C TwoApps C1" extends "NB ETO TwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

}

tableextension 50307 "NB C TwoApps C2" extends "NB ETO TwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;

}

tableextension 50308 "NB C Mixed C1" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

}

tableextension 50309 "NB C XRec C1" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AI=' + xRec.Name);
    end;

}

tableextension 50310 "NB C XRec C2" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AI=' + xRec.Name);
    end;

}

tableextension 50311 "NB C XRecOnIns C1" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AI=' + xRec.Name);
    end;

}

tableextension 50312 "NB C XRecOnIns C2" extends "NB ETO XRecOnIns"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AI=' + xRec.Name);
    end;

}

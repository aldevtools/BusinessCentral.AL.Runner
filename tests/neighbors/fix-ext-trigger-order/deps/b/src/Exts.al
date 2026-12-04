// Table extensions of the neighbor: see src/Tests.al for the shapes.
tableextension 50200 "NB B Many B1" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD');
    end;

}

tableextension 50201 "NB B Many B2" extends "NB ETO Many"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AI');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AD');
    end;

}

tableextension 50202 "NB B OnIns B1" extends "NB ETO OnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.I');
    end;

}

tableextension 50203 "NB B OnIns B2" extends "NB ETO OnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.I');
    end;

}

tableextension 50204 "NB B Partial B1" extends "NB ETO Partial"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

}

tableextension 50205 "NB B Partial B2" extends "NB ETO Partial"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;

}

tableextension 50206 "NB B NameOrder Zeta" extends "NB ETO NameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

}

tableextension 50207 "NB B NameOrder Alpha" extends "NB ETO NameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;

}

tableextension 50208 "NB B Mixed B1" extends "NB ETO Mixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

}

tableextension 50209 "NB B XRec B1" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AI=' + xRec.Name);
    end;

}

tableextension 50210 "NB B XRec B2" extends "NB ETO XRec"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AI=' + xRec.Name);
    end;

}

tableextension 50211 "NB B XRecOnIns B1" extends "NB ETO XRecOnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.I');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AI=' + xRec.Name);
    end;

}

tableextension 50212 "NB B XRecOnIns B2" extends "NB ETO XRecOnIns"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.I');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AI=' + xRec.Name);
    end;

}

tableextension 50213 "NB B SameOrder B1" extends "NB ETO SameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

}

tableextension 50214 "NB B SameOrder B2" extends "NB ETO SameOrder"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;

}

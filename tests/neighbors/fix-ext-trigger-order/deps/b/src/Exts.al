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

tableextension 50215 "NB B ThreeApps B1" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;
}

tableextension 50216 "NB B ThreeApps B2" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;
}

tableextension 50217 "NB B OneInMain B1" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;
}

tableextension 50218 "NB B OneInMain B2" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;
}

tableextension 50460 "NB B Interleaved B1" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;
}

tableextension 50462 "NB B Interleaved B2" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.BI');
    end;
}

tableextension 50219 "NB B XOneEach B1" extends "NB ETO XOneEach"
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
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50220 "NB B XMixed B1" extends "NB ETO XMixed"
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
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50221 "NB B XOneDeclares B1" extends "NB ETO XOneDeclares"
{
}

tableextension 50222 "NB B XOneDeclares B2" extends "NB ETO XOneDeclares"
{
}

tableextension 50223 "NB B XOnePerAppOnIns B1" extends "NB ETO XOnePerAppOnIns"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.BI');
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.I');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.D');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50224 "NB B XOnePerAppOnIns B2" extends "NB ETO XOnePerAppOnIns"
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
        Log.Add('B2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AD=' + xRec.Name);
    end;
}

tableextension 50225 "NB B XThreeApps B1" extends "NB ETO XThreeApps"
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
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50226 "NB B XThreeApps B2" extends "NB ETO XThreeApps"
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
        Log.Add('B2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AD=' + xRec.Name);
    end;
}

tableextension 50227 "NB B XFourInMain B1" extends "NB ETO XFourInMain"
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
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50228 "NB B XBDMain B1" extends "NB ETO XBDMain"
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
        Log.Add('B1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.AD=' + xRec.Name);
    end;
}

tableextension 50229 "NB B XBDMain B2" extends "NB ETO XBDMain"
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
        Log.Add('B2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.AD=' + xRec.Name);
    end;
}

tableextension 50230 "NB B XSameAppB B1" extends "NB ETO XSameAppB"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B1.I=' + xRec.Name);
    end;
}

tableextension 50231 "NB B XSameAppB B2" extends "NB ETO XSameAppB"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('B2.I=' + xRec.Name);
    end;
}

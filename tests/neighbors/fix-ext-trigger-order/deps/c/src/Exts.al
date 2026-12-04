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

tableextension 50313 "NB C ThreeApps C1" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;
}

tableextension 50314 "NB C ThreeApps C2" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;
}

tableextension 50315 "NB C ThreeAppsMain C1" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;
}

tableextension 50316 "NB C ThreeAppsMain C2" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;
}

tableextension 50317 "NB C OneInMain C1" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;
}

tableextension 50318 "NB C OneInMain C2" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;
}

tableextension 50319 "NB C Interleaved C1" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;
}

tableextension 50320 "NB C Interleaved C2" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.BI');
    end;
}

tableextension 50321 "NB C XOneEach C1" extends "NB ETO XOneEach"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50322 "NB C XMixed C1" extends "NB ETO XMixed"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50323 "NB C XOneDeclares C1" extends "NB ETO XOneDeclares"
{
}

tableextension 50324 "NB C XOneDeclares C2" extends "NB ETO XOneDeclares"
{
}

tableextension 50325 "NB C XOnePerAppOnIns C1" extends "NB ETO XOnePerAppOnIns"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.BI');
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.I');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.D');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50326 "NB C XOnePerAppOnIns C2" extends "NB ETO XOnePerAppOnIns"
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
        Log.Add('C2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AD=' + xRec.Name);
    end;
}

tableextension 50327 "NB C XThreeApps C1" extends "NB ETO XThreeApps"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50328 "NB C XThreeApps C2" extends "NB ETO XThreeApps"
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
        Log.Add('C2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AD=' + xRec.Name);
    end;
}

tableextension 50329 "NB C XThreeAppsMain C1" extends "NB ETO XThreeAppsMain"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50330 "NB C XThreeAppsMain C2" extends "NB ETO XThreeAppsMain"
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
        Log.Add('C2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AD=' + xRec.Name);
    end;
}

tableextension 50331 "NB C XFourInMain C1" extends "NB ETO XFourInMain"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50332 "NB C XTwoApps C1" extends "NB ETO XTwoApps"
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
        Log.Add('C1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C1.AD=' + xRec.Name);
    end;
}

tableextension 50333 "NB C XTwoApps C2" extends "NB ETO XTwoApps"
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
        Log.Add('C2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C2.AD=' + xRec.Name);
    end;
}

tableextension 50334 "NB C XTwoApps C3" extends "NB ETO XTwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C3.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C3.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('C3.AD=' + xRec.Name);
    end;
}

tableextension 50335 "NB C XSameAppB C1" extends "NB ETO XSameAppB"
{
    trigger OnInsert()
    begin
    end;
}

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

tableextension 50515 "NB M ThreeAppsMain M1" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;
}

tableextension 50516 "NB M ThreeAppsMain M2" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.BI');
    end;
}

tableextension 50517 "NB M OneInMain M1" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;
}

tableextension 50518 "NB M Interleaved M1" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;
}

tableextension 50519 "NB M Interleaved M2" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.BI');
    end;
}

tableextension 50520 "NB M XOneEach M1" extends "NB ETO XOneEach"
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
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50521 "NB M XOneEach M2" extends "NB ETO XOneEach"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50522 "NB M XMixed M1" extends "NB ETO XMixed"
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
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50523 "NB M XMixed M2" extends "NB ETO XMixed"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50524 "NB M XMixed M3" extends "NB ETO XMixed"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.AD=' + xRec.Name);
    end;
}

tableextension 50525 "NB M XOneDeclares M1" extends "NB ETO XOneDeclares"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50526 "NB M XOneDeclares M2" extends "NB ETO XOneDeclares"
{
}

tableextension 50527 "NB M XOnePerAppOnIns M1" extends "NB ETO XOnePerAppOnIns"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.BI');
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.I');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.D');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50528 "NB M XOnePerAppOnIns M2" extends "NB ETO XOnePerAppOnIns"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50529 "NB M XThreeAppsMain M1" extends "NB ETO XThreeAppsMain"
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
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50530 "NB M XThreeAppsMain M2" extends "NB ETO XThreeAppsMain"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50531 "NB M XFourInMain M1" extends "NB ETO XFourInMain"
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
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50532 "NB M XFourInMain M2" extends "NB ETO XFourInMain"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50533 "NB M XFourInMain M3" extends "NB ETO XFourInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M3.AD=' + xRec.Name);
    end;
}

tableextension 50534 "NB M XFourInMain M4" extends "NB ETO XFourInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M4.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M4.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M4.AD=' + xRec.Name);
    end;
}

tableextension 50535 "NB M XBDMain M1" extends "NB ETO XBDMain"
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
        Log.Add('M1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M1.AD=' + xRec.Name);
    end;
}

tableextension 50536 "NB M XBDMain M2" extends "NB ETO XBDMain"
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
        Log.Add('M2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('M2.AD=' + xRec.Name);
    end;
}

tableextension 50537 "NB M XSameAppB M1" extends "NB ETO XSameAppB"
{
    trigger OnInsert()
    begin
    end;
}

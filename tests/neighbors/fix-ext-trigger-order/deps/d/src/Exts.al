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

tableextension 50416 "NB D ThreeApps D1" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;
}

tableextension 50417 "NB D ThreeApps D2" extends "NB ETO ThreeApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;
}

tableextension 50418 "NB D ThreeAppsMain D1" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;
}

tableextension 50419 "NB D ThreeAppsMain D2" extends "NB ETO ThreeAppsMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;
}

tableextension 50420 "NB D OneInMain D1" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;
}

tableextension 50421 "NB D OneInMain D2" extends "NB ETO OneInMain"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;
}

tableextension 50461 "NB D Interleaved D1" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;
}

tableextension 50463 "NB D Interleaved D2" extends "NB ETO Interleaved"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.BI');
    end;
}

tableextension 50422 "NB D XOneEach D1" extends "NB ETO XOneEach"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50423 "NB D XMixed D1" extends "NB ETO XMixed"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50424 "NB D XMixed D2" extends "NB ETO XMixed"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50425 "NB D XOneDeclares D1" extends "NB ETO XOneDeclares"
{
}

tableextension 50426 "NB D XOneDeclares D2" extends "NB ETO XOneDeclares"
{
}

tableextension 50427 "NB D XOnePerAppOnIns D1" extends "NB ETO XOnePerAppOnIns"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.BI');
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.I');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.D');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50428 "NB D XOnePerAppOnIns D2" extends "NB ETO XOnePerAppOnIns"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50429 "NB D XThreeApps D1" extends "NB ETO XThreeApps"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50430 "NB D XThreeApps D2" extends "NB ETO XThreeApps"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50431 "NB D XThreeAppsMain D1" extends "NB ETO XThreeAppsMain"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50432 "NB D XThreeAppsMain D2" extends "NB ETO XThreeAppsMain"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50433 "NB D XFourInMain D1" extends "NB ETO XFourInMain"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50434 "NB D XBDMain D1" extends "NB ETO XBDMain"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50435 "NB D XBDMain D2" extends "NB ETO XBDMain"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50436 "NB D XTwoApps D1" extends "NB ETO XTwoApps"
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
        Log.Add('D1.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D1.AD=' + xRec.Name);
    end;
}

tableextension 50437 "NB D XTwoApps D2" extends "NB ETO XTwoApps"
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
        Log.Add('D2.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D2.AD=' + xRec.Name);
    end;
}

tableextension 50438 "NB D XTwoApps D3" extends "NB ETO XTwoApps"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D3.BI');
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D3.AI=' + xRec.Name);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NB ETO Log";
    begin
        Log.Add('D3.AD=' + xRec.Name);
    end;
}

tableextension 50439 "NB D XSameAppB D1" extends "NB ETO XSameAppB"
{
    trigger OnInsert()
    begin
    end;
}

// A shape of review round 2 per test. Most tests end with Error(<what ran>), so the two binaries are compared by the
// message. The local extension and protected base `Activate` cells are in the round 1 app.
codeunit 65361 "OPR2 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "OPR2 Log";

    local procedure Seed(Rows: Boolean)
    var
        R: Record "OPR2 Row";
    begin
        Log.Take();
        R.DeleteAll();
        if Rows then begin
            R.PK := 1;
            R.Insert();
        end;
    end;

    local procedure Records(Own: Integer; Which: Integer)
    var
        P0: TestPage "OPR2 M0";
        P1: TestPage "OPR2 M1";
        P2: TestPage "OPR2 M2";
        P3: TestPage "OPR2 M3";
    begin
        Seed(true);
        Log.SetWhich(Which);
        case Own of
            0: begin P0.OpenView(); P0.Go.Invoke(); end;
            1: begin P1.OpenView(); P1.Go.Invoke(); end;
            2: begin P2.OpenView(); P2.Go.Invoke(); end;
            3: begin P3.OpenView(); P3.Go.Invoke(); end;
        end;
        Error('%1', Log.Take());
    end;

    // <method>_Own<k>_Arg<k>: 0 Row, 1 Row temporary, 2 Other, 3 Other temporary.
    [Test]
    procedure SetTableView_Own0_Arg0() begin Records(0, 0); end;
    [Test]
    procedure SetTableView_Own0_Arg1() begin Records(0, 1); end;
    [Test]
    procedure SetTableView_Own0_Arg2() begin Records(0, 2); end;
    [Test]
    procedure SetTableView_Own0_Arg3() begin Records(0, 3); end;
    [Test]
    procedure SetTableView_Own1_Arg0() begin Records(1, 0); end;
    [Test]
    procedure SetTableView_Own1_Arg1() begin Records(1, 1); end;
    [Test]
    procedure SetTableView_Own2_Arg0() begin Records(2, 0); end;
    [Test]
    procedure SetTableView_Own2_Arg2() begin Records(2, 2); end;
    [Test]
    procedure SetTableView_Own3_Arg3() begin Records(3, 3); end;
    [Test]
    procedure SetRecord_Own0_Arg0() begin Records(0, 10); end;
    [Test]
    procedure SetRecord_Own0_Arg1() begin Records(0, 11); end;
    [Test]
    procedure SetRecord_Own0_Arg2() begin Records(0, 12); end;
    [Test]
    procedure SetRecord_Own0_Arg3() begin Records(0, 13); end;
    [Test]
    procedure SetRecord_Own1_Arg0() begin Records(1, 10); end;
    [Test]
    procedure SetRecord_Own1_Arg1() begin Records(1, 11); end;
    [Test]
    procedure SetRecord_Own2_Arg0() begin Records(2, 10); end;
    [Test]
    procedure SetRecord_Own2_Arg2() begin Records(2, 12); end;
    [Test]
    procedure SetRecord_Own3_Arg3() begin Records(3, 13); end;
    [Test]
    procedure GetRecord_Own0_Arg0() begin Records(0, 20); end;
    [Test]
    procedure GetRecord_Own0_Arg1() begin Records(0, 21); end;
    [Test]
    procedure GetRecord_Own0_Arg2() begin Records(0, 22); end;
    [Test]
    procedure GetRecord_Own0_Arg3() begin Records(0, 23); end;
    [Test]
    procedure GetRecord_Own1_Arg0() begin Records(1, 20); end;
    [Test]
    procedure GetRecord_Own1_Arg1() begin Records(1, 21); end;
    [Test]
    procedure GetRecord_Own2_Arg0() begin Records(2, 20); end;
    [Test]
    procedure GetRecord_Own2_Arg2() begin Records(2, 22); end;
    [Test]
    procedure GetRecord_Own3_Arg3() begin Records(3, 23); end;

    local procedure Global(Which: Integer)
    var
        P: TestPage "OPR2 Glob";
    begin
        Seed(true);
        Log.SetWhich(Which);
        P.OpenView();
        P.Go.Invoke();
        Error('%1', Log.Take());
    end;

    [Test]
    procedure GetRecord_GlobalArgument() begin Global(0); end;
    [Test]
    procedure GetRecord_ParameterArgument() begin Global(1); end;

    [Test]
    procedure GetRecord_OwnOfAnotherCountOnly()
    var
        P: TestPage "OPR2 Zero";
    begin
        Seed(true);
        P.OpenView();
        P.Go.Invoke();
        Error('%1', Log.Take());
    end;

    // These two pass where the selection is right, so their marks are compared.
    [Test]
    procedure Selection_ZeroParameterOwnOnly()
    var
        P: TestPage "OPR2 L0";
        Got: Text;
    begin
        Seed(true);
        P.OpenView();
        P.First();
        P.Go.Invoke();
        Got := Log.Take();
        if Got <> '1 PK: 1;' then
            Error('%1', Got);
    end;

    [Test]
    procedure Selection_ZeroAndOneParameterOwn()
    var
        P: TestPage "OPR2 L01";
        Got: Text;
    begin
        Seed(true);
        P.OpenView();
        P.First();
        P.Go.Invoke();
        Got := Log.Take();
        if Got <> '1 PK: 1;' then
            Error('%1', Got);
    end;

    [Test]
    procedure Activate_ExtensionPublic()
    var
        P: TestPage "OPR2 APub";
    begin
        Seed(true);
        P.OpenView();
        P.Go.Invoke();
        Error('%1', Log.Take());
    end;

    [Test]
    procedure Activate_ExtensionInternal()
    var
        P: TestPage "OPR2 AInt";
    begin
        Seed(true);
        P.OpenView();
        P.Go.Invoke();
        Error('%1', Log.Take());
    end;

    [Test]
    procedure Activate_BasePagePublic()
    var
        P: TestPage "OPR2 BPub";
    begin
        Seed(true);
        P.OpenView();
        P.Go.Invoke();
        Error('%1', Log.Take());
    end;

    [Test]
    procedure Activate_HostedPart()
    var
        H: TestPage "OPR2 Host";
    begin
        Seed(true);
        H.OpenView();
        H.P.Go.Invoke();
        Error('%1', Log.Take());
    end;
}

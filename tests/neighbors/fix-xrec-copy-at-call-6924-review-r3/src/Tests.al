// Runs first (lowest id): main refuses tests of "RV3 Tests", which would mark this one as run after a refused step.
codeunit 52906 "RV3 NoExt Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV3 Log";

    [Test]
    procedure NoExt_Ins_FilterGroup2()
    var
        P: Record "RV3 Plain";
    begin
        P.DeleteAll();
        Log.Reset('fg');
        P.Init();
        P.K := 'A';
        P.V := 'buf';
        P.Insert(true);
        if Log.Get() <> 'F2=V: b;G2=2;F0=V: a;G0=0;' then
            Error('%1', Log.Get());
    end;
}

codeunit 52907 "RV3 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV3 Log";

    local procedure Check(Exp: Text)
    begin
        if Log.Get() <> Exp then
            Error('%1', Log.Get());
    end;

    local procedure Ins(Mode: Text)
    var
        R: Record "RV3 Row";
    begin
        R.DeleteAll();
        Log.Reset(Mode);
        R.Init();
        R.K := 'A';
        R.V := 'buf';
        R.Insert(true);
    end;

    local procedure Seed(var R: Record "RV3 Row")
    begin
        R.DeleteAll();
        Log.Reset('');
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
    end;

    local procedure Del(Mode: Text)
    var
        R: Record "RV3 Row";
    begin
        Seed(R);
        Log.Reset(Mode);
        R.Get('A');
        R.Delete(true);
    end;

    [Test]
    procedure Ins_TabI_FilterGroup2()
    begin
        Ins('fg');
        Check('F2=V: b;G2=2;F0=V: a;G0=0;');
    end;

    [Test]
    procedure Ins_ExtBI_FilterGroup2()
    begin
        Ins('efg');
        Check('F2=V: b;G2=2;F0=V: a;G0=0;');
    end;

    [Test]
    procedure Del_TabD_FilterGroup2()
    begin
        Del('fg');
        Check('F2=V: b;G2=2;F0=V: a;G0=0;');
    end;

    [Test]
    procedure Del_ExtBD_FilterGroup2()
    begin
        Del('efg');
        Check('F2=V: b;G2=2;F0=V: a;G0=0;');
    end;

    [Test]
    procedure Mod_FilterGroup2()
    var
        R: Record "RV3 Row";
    begin
        Seed(R);
        Log.Reset('fg');
        R.Get('A');
        R.V := 'buf';
        R.Modify(true);
        Check('F2=V: b;G2=2;F0=V: a;G0=0;');
    end;
}

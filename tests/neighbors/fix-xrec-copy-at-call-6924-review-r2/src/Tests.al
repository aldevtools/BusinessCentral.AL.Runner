// Runs first (lowest id): main refuses tests of "RV2 Tests", which would mark this one as run after a refused step.
codeunit 52804 "RV2 NoExt Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV2 Log";

    [Test]
    procedure NoExt_Ins_SubSetCurrentKeyThenSetRange()
    var
        P: Record "RV2 Plain";
    begin
        P.DeleteAll();
        Log.Reset('sub');
        P.Init();
        P.K := 'A';
        P.V := 'buf';
        P.Insert(true);
        if Log.Get() <> 'TI=V: b;' then
            Error('%1', Log.Get());
    end;
}

codeunit 52806 "RV2 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV2 Log";

    local procedure Check(Exp: Text)
    begin
        if Log.Get() <> Exp then
            Error('%1', Log.Get());
    end;

    local procedure Ins(Mode: Text; Exp: Text)
    var
        R: Record "RV2 Row";
    begin
        R.DeleteAll();
        Log.Reset(Mode);
        R.Init();
        R.K := 'A';
        R.V := 'buf';
        R.Insert(true);
        Check(Exp);
    end;

    local procedure Del(Mode: Text; Exp: Text)
    var
        R: Record "RV2 Row";
    begin
        R.DeleteAll();
        Log.Reset('');
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        Log.Reset(Mode);
        R.Get('A');
        R.Delete(true);
        Check(Exp);
    end;

    local procedure Modi(Mode: Text; Exp: Text)
    var
        R: Record "RV2 Row";
    begin
        R.DeleteAll();
        Log.Reset('');
        R.Init();
        R.K := 'A';
        R.V := 'sto';
        R.Insert();
        Log.Reset(Mode);
        R.Get('A');
        R.V := 'buf';
        R.Modify(true);
        Check(Exp);
    end;

    [Test]
    procedure Ins_ExtBI_SetCurrentKeyThenSetRange()
    begin
        Ins('sck', 'EB=V: b;TI=V: b;EI=V: b;');
    end;

    [Test]
    procedure Ins_ExtBI_SetRangeOnly()
    begin
        Ins('plain', 'EB=V: b;TI=V: b;EI=V: b;');
    end;

    [Test]
    procedure Ins_TabI_LockTableThenSetRange()
    begin
        Ins('locktable', 'EB=;TI=V: b;EI=V: b;');
    end;

    [Test]
    procedure Ins_TabI_FilterGroup2()
    begin
        Ins('fg', 'EB=;TI=V: a;EI=V: a;');
    end;

    [Test]
    procedure Del_ExtBD_SetCurrentKeyThenSetRange()
    begin
        Del('sck', 'EBD=V: b;TD=V: b;ED=V: b;');
    end;

    [Test]
    procedure Mod_SetCurrentKey()
    begin
        Modi('m_sck', 'Fa=V: a;F2=V: b;');
    end;

    [Test]
    procedure Mod_Reset()
    begin
        Modi('m_reset', 'Fa=;F2=V: b;');
    end;

    [Test]
    procedure Mod_FilterGroup2()
    begin
        Modi('m_fg', 'Fa=V: a;F2=V: b;');
    end;

    [Test]
    procedure Mod_SetFilter()
    begin
        Modi('m_setfilter', 'Fa=V: s*;F2=V: b;');
    end;

    [Test]
    procedure Mod_CopyFilters()
    begin
        Modi('m_copyfilters', 'Fa=K: K1;F2=K: K1, V: b;');
    end;
}

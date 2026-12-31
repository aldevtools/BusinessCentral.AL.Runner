// Cells of the measured app of corpus PR 3103 (same names). Args: Rep, Init, Pre, Variable, Session, Region, Static.
codeunit 50152 "N Unit Tests"
{
    Subtype = Test;

    var
        A: Codeunit "N Run";

    [Test] procedure T_none() begin A.English(A.Go(1, 0, 0, 0, 1033, '', false)); end;
    [Test] procedure T_static_none() begin A.English(A.Go(1, 0, 0, 0, 1033, '', true)); end;
    [Test] procedure T_var1() begin A.German(A.Go(1, 0, 0, 1031, 1033, '', false)); end;
    [Test] procedure T_sess1() begin A.German(A.Go(1, 0, 0, 0, 1031, '', false)); end;
    [Test] procedure T_var3() begin A.German(A.Go(1, 0, 0, 3079, 1033, '', false)); end;
    [Test] procedure T_sess3() begin A.German(A.Go(1, 0, 0, 0, 3079, '', false)); end;
    [Test] procedure T_init1() begin A.German(A.Go(1, 1031, 0, 0, 1033, '', false)); end;
    [Test] procedure T_pre1() begin A.German(A.Go(1, 0, 1031, 0, 1033, '', false)); end;
    [Test] procedure T_pre1_rde() begin A.German(A.Go(1, 0, 1031, 0, 1033, 'de-DE', false)); end;
    [Test] procedure T_pre1033_init1() begin A.English(A.Go(1, 0, 1033, 0, 1033, '', false)); end;
    [Test] procedure S_st_sess1() begin A.German(A.Go(1, 0, 0, 0, 1031, '', true)); end;
    [Test] procedure S_st_sess3() begin A.German(A.Go(1, 0, 0, 0, 3079, '', true)); end;
    [Test] procedure X_extpl_sess1() begin A.Has(A.Go(5, 0, 0, 0, 1031, '', false), 'RxCaption', 'RxCap-DE'); end;
}

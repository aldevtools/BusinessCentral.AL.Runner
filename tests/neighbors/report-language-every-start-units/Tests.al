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
    // ObjectId outside a report run keeps main's answer.
    [Test] procedure T_none_outside() begin A.Outside(0, 1033, 'Report TxtCap|Report TxtCap'); end;
    [Test] procedure T_sess1_outside() begin A.Outside(0, 1031, 'Report TxtCap|Report TxtCap'); end;
    [Test] procedure T_sess3_outside() begin A.Outside(0, 3079, 'Report TxtCap|Report TxtCap'); end;
    [Test] procedure T_var1_outside() begin A.Outside(1031, 1033, 'Report TxtCap|Report TxtCap'); end;

    // Not measured: these keep main's answer (the first three are refused; the fourth reads the source text).
    [Test] procedure S_st_sess1_init3() begin A.Go(1, 3079, 0, 0, 1031, '', true); end;
    [Test] procedure S_st_sess3_init1() begin A.Go(1, 1031, 0, 0, 3079, '', true); end;
    [Test] procedure S_va_sess1_init3() begin A.Go(1, 3079, 0, 0, 1031, '', false); end;
    [Test] procedure X_extpl_sess1_pre1033() begin A.Has(A.Go(5, 0, 1033, 0, 1031, '', false), 'RxCaption', 'RxCap'); end;
    [Test] procedure T_sess1036_outside() begin A.Outside(0, 1036, 'Report TxtCap'); end;
}

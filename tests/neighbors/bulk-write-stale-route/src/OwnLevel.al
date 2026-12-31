// The writing variable's own ReadIsolation set after the Get, one test per level, table, buffer and write (local BC).
// Name: P = BWS Plain (one statement), S = BWS Watched (row by row); UL, RR, RC, RU = the level; Own = no Commit after the
// Insert, Com = committed; M = Modify, D = Delete. S_*_Com_*: main and head write, Business Central raises (issue 12686).
codeunit 61008 "BWS OwnLevel Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stale: Label 'Sorry, we just updated this page. Reopen it, and try again.', Locked = true;
        Changed: Label 'The changes to the ', Locked = true;

    local procedure RunP(Level: Text; Own: Boolean; Del: Boolean)
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        V.DeleteAll();
        Commit();
        V.Id := 'a';
        V.Qty := 5;
        V.Insert();
        if not Own then
            Commit();
        V.Get('a');
        case Level of
            'UL':
                V.ReadIsolation := IsolationLevel::UpdLock;
            'RR':
                V.ReadIsolation := IsolationLevel::RepeatableRead;
            'RC':
                V.ReadIsolation := IsolationLevel::ReadCommitted;
            'RU':
                V.ReadIsolation := IsolationLevel::ReadUncommitted;
        end;
        B.SetRange(Id, 'a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        if Own and Del then
            V.Delete()
        else begin
            if Del then
                asserterror V.Delete()
            else
                asserterror V.Modify();
            Expect(Stale);
        end;
    end;

    local procedure RunS(Level: Text; Own: Boolean; Del: Boolean)
    var
        V: Record "BWS Watched";
        B: Record "BWS Watched";
    begin
        V.DeleteAll();
        Commit();
        V.Id := 'a';
        V.Qty := 5;
        V.Insert();
        if not Own then
            Commit();
        V.Get('a');
        case Level of
            'UL':
                V.ReadIsolation := IsolationLevel::UpdLock;
            'RR':
                V.ReadIsolation := IsolationLevel::RepeatableRead;
            'RC':
                V.ReadIsolation := IsolationLevel::ReadCommitted;
            'RU':
                V.ReadIsolation := IsolationLevel::ReadUncommitted;
        end;
        B.SetRange(Id, 'a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        if not Own then begin
            if Del then
                asserterror V.Delete()
            else
                asserterror V.Modify();
            Expect(Changed);
        end else
            if Del then
                V.Delete()
            else
                V.Modify();
    end;

    local procedure Expect(Start: Text)
    begin
        if CopyStr(GetLastErrorText(), 1, StrLen(Start)) <> Start then
            Error('expected %1, got %2', Start, GetLastErrorText());
    end;

    [Test] procedure P_UL_Own_M() begin RunP('UL', true, false); end;
    [Test] procedure P_UL_Own_D() begin RunP('UL', true, true); end;
    [Test] procedure P_UL_Com_M() begin RunP('UL', false, false); end;
    [Test] procedure P_UL_Com_D() begin RunP('UL', false, true); end;
    [Test] procedure P_RR_Own_M() begin RunP('RR', true, false); end;
    [Test] procedure P_RR_Own_D() begin RunP('RR', true, true); end;
    [Test] procedure P_RR_Com_M() begin RunP('RR', false, false); end;
    [Test] procedure P_RR_Com_D() begin RunP('RR', false, true); end;
    [Test] procedure P_RC_Own_M() begin RunP('RC', true, false); end;
    [Test] procedure P_RC_Own_D() begin RunP('RC', true, true); end;
    [Test] procedure P_RC_Com_M() begin RunP('RC', false, false); end;
    [Test] procedure P_RC_Com_D() begin RunP('RC', false, true); end;
    [Test] procedure P_RU_Own_M() begin RunP('RU', true, false); end;
    [Test] procedure P_RU_Own_D() begin RunP('RU', true, true); end;
    [Test] procedure P_RU_Com_M() begin RunP('RU', false, false); end;
    [Test] procedure P_RU_Com_D() begin RunP('RU', false, true); end;
    [Test] procedure S_UL_Own_M() begin RunS('UL', true, false); end;
    [Test] procedure S_UL_Own_D() begin RunS('UL', true, true); end;
    [Test] procedure S_UL_Com_M() begin RunS('UL', false, false); end;
    [Test] procedure S_UL_Com_D() begin RunS('UL', false, true); end;
    [Test] procedure S_RR_Own_M() begin RunS('RR', true, false); end;
    [Test] procedure S_RR_Own_D() begin RunS('RR', true, true); end;
    [Test] procedure S_RR_Com_M() begin RunS('RR', false, false); end;
    [Test] procedure S_RR_Com_D() begin RunS('RR', false, true); end;
    [Test] procedure S_RC_Own_M() begin RunS('RC', true, false); end;
    [Test] procedure S_RC_Own_D() begin RunS('RC', true, true); end;
    [Test] procedure S_RC_Com_M() begin RunS('RC', false, false); end;
    [Test] procedure S_RC_Com_D() begin RunS('RC', false, true); end;
    [Test] procedure S_RU_Own_M() begin RunS('RU', true, false); end;
    [Test] procedure S_RU_Own_D() begin RunS('RU', true, true); end;
    [Test] procedure S_RU_Com_M() begin RunS('RU', false, false); end;
    [Test] procedure S_RU_Com_D() begin RunS('RU', false, true); end;
}

codeunit 50105 "D Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Site: Text; W: Integer; Pk: Boolean; S: Integer; St: Integer; Rn: Boolean; G: Boolean)
    var
        T: Record "D Row";
        Mode: Codeunit "D Mode";
        Sub: Codeunit "D Sub";
        Ok: Boolean;
        Msg: Text;
        Out: Text;
    begin
        T.DeleteAll(false);
        T.K := 'K1';
        T.A := 'a1';
        T.Insert(false);
        Mode.Arm(Site, W, Pk, S, St, Rn, G);
        Commit();
        ClearLastError();
        if Site = 'S' then
            BindSubscription(Sub);
        Ok := Codeunit.Run(Codeunit::"D Worker");
        if Site = 'S' then
            UnbindSubscription(Sub);
        Msg := GetLastErrorText();
        if Msg.Contains('System ID=') then
            Msg := 'SYSID ' + CopyStr(Msg, 1, 40)
        else
            if Msg.Contains('already exists') then
                Msg := 'KEY ' + CopyStr(Msg, StrLen(Msg) - 20);
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(Msg, 1, 90) + '|' + Mode.All() + '|db ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + '/' + T.A + ';';
            until T.Next() = 0;
        Error(Out);
    end;

    [Test]
    procedure O_T1_Ps_Is_S1()
    begin
        Go('T', 1, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Is_S1_G()
    begin
        Go('T', 1, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_T1_Ps_Is_S2()
    begin
        Go('T', 1, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Is_S2_G()
    begin
        Go('T', 1, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_T1_Ps_Is_S3()
    begin
        Go('T', 1, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Is_S3_G()
    begin
        Go('T', 1, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_T1_Ps_Is_S4()
    begin
        Go('T', 1, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Is_S4_G()
    begin
        Go('T', 1, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_T1_Ps_Is_S5()
    begin
        Go('T', 1, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Is_S5_G()
    begin
        Go('T', 1, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_T1_Ps_Id_S1()
    begin
        Go('T', 1, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Id_S2()
    begin
        Go('T', 1, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Id_S3()
    begin
        Go('T', 1, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Id_S4()
    begin
        Go('T', 1, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Id_S5()
    begin
        Go('T', 1, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Ie_S1()
    begin
        Go('T', 1, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Ie_S2()
    begin
        Go('T', 1, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Ie_S3()
    begin
        Go('T', 1, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Ie_S4()
    begin
        Go('T', 1, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_T1_Ps_Ie_S5()
    begin
        Go('T', 1, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S1()
    begin
        Go('T', 1, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S1_G()
    begin
        Go('T', 1, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_T1_Pd_Is_S2()
    begin
        Go('T', 1, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S2_G()
    begin
        Go('T', 1, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_T1_Pd_Is_S3()
    begin
        Go('T', 1, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S3_G()
    begin
        Go('T', 1, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_T1_Pd_Is_S4()
    begin
        Go('T', 1, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S4_G()
    begin
        Go('T', 1, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_T1_Pd_Is_S5()
    begin
        Go('T', 1, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Is_S5_G()
    begin
        Go('T', 1, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_T1_Pd_Id_S1()
    begin
        Go('T', 1, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Id_S2()
    begin
        Go('T', 1, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Id_S3()
    begin
        Go('T', 1, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Id_S4()
    begin
        Go('T', 1, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Id_S5()
    begin
        Go('T', 1, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Ie_S1()
    begin
        Go('T', 1, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Ie_S2()
    begin
        Go('T', 1, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Ie_S3()
    begin
        Go('T', 1, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Ie_S4()
    begin
        Go('T', 1, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_T1_Pd_Ie_S5()
    begin
        Go('T', 1, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S1()
    begin
        Go('T', 2, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S1_G()
    begin
        Go('T', 2, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_T2_Ps_Is_S2()
    begin
        Go('T', 2, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S2_G()
    begin
        Go('T', 2, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_T2_Ps_Is_S3()
    begin
        Go('T', 2, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S3_G()
    begin
        Go('T', 2, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_T2_Ps_Is_S4()
    begin
        Go('T', 2, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S4_G()
    begin
        Go('T', 2, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_T2_Ps_Is_S5()
    begin
        Go('T', 2, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Is_S5_G()
    begin
        Go('T', 2, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_T2_Ps_Id_S1()
    begin
        Go('T', 2, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Id_S2()
    begin
        Go('T', 2, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Id_S3()
    begin
        Go('T', 2, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Id_S4()
    begin
        Go('T', 2, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Id_S5()
    begin
        Go('T', 2, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Ie_S1()
    begin
        Go('T', 2, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Ie_S2()
    begin
        Go('T', 2, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Ie_S3()
    begin
        Go('T', 2, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Ie_S4()
    begin
        Go('T', 2, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_T2_Ps_Ie_S5()
    begin
        Go('T', 2, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S1()
    begin
        Go('T', 2, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S1_G()
    begin
        Go('T', 2, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_T2_Pd_Is_S2()
    begin
        Go('T', 2, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S2_G()
    begin
        Go('T', 2, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_T2_Pd_Is_S3()
    begin
        Go('T', 2, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S3_G()
    begin
        Go('T', 2, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_T2_Pd_Is_S4()
    begin
        Go('T', 2, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S4_G()
    begin
        Go('T', 2, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_T2_Pd_Is_S5()
    begin
        Go('T', 2, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Is_S5_G()
    begin
        Go('T', 2, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_T2_Pd_Id_S1()
    begin
        Go('T', 2, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Id_S2()
    begin
        Go('T', 2, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Id_S3()
    begin
        Go('T', 2, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Id_S4()
    begin
        Go('T', 2, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Id_S5()
    begin
        Go('T', 2, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Ie_S1()
    begin
        Go('T', 2, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Ie_S2()
    begin
        Go('T', 2, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Ie_S3()
    begin
        Go('T', 2, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Ie_S4()
    begin
        Go('T', 2, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_T2_Pd_Ie_S5()
    begin
        Go('T', 2, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S1()
    begin
        Go('T', 3, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S1_G()
    begin
        Go('T', 3, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_T3_Ps_Is_S2()
    begin
        Go('T', 3, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S2_G()
    begin
        Go('T', 3, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_T3_Ps_Is_S3()
    begin
        Go('T', 3, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S3_G()
    begin
        Go('T', 3, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_T3_Ps_Is_S4()
    begin
        Go('T', 3, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S4_G()
    begin
        Go('T', 3, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_T3_Ps_Is_S5()
    begin
        Go('T', 3, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Is_S5_G()
    begin
        Go('T', 3, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_T3_Ps_Id_S1()
    begin
        Go('T', 3, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Id_S2()
    begin
        Go('T', 3, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Id_S3()
    begin
        Go('T', 3, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Id_S4()
    begin
        Go('T', 3, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Id_S5()
    begin
        Go('T', 3, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Ie_S1()
    begin
        Go('T', 3, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Ie_S2()
    begin
        Go('T', 3, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Ie_S3()
    begin
        Go('T', 3, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Ie_S4()
    begin
        Go('T', 3, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_T3_Ps_Ie_S5()
    begin
        Go('T', 3, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S1()
    begin
        Go('T', 3, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S1_G()
    begin
        Go('T', 3, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_T3_Pd_Is_S2()
    begin
        Go('T', 3, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S2_G()
    begin
        Go('T', 3, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_T3_Pd_Is_S3()
    begin
        Go('T', 3, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S3_G()
    begin
        Go('T', 3, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_T3_Pd_Is_S4()
    begin
        Go('T', 3, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S4_G()
    begin
        Go('T', 3, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_T3_Pd_Is_S5()
    begin
        Go('T', 3, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Is_S5_G()
    begin
        Go('T', 3, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_T3_Pd_Id_S1()
    begin
        Go('T', 3, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Id_S2()
    begin
        Go('T', 3, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Id_S3()
    begin
        Go('T', 3, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Id_S4()
    begin
        Go('T', 3, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Id_S5()
    begin
        Go('T', 3, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Ie_S1()
    begin
        Go('T', 3, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Ie_S2()
    begin
        Go('T', 3, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Ie_S3()
    begin
        Go('T', 3, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Ie_S4()
    begin
        Go('T', 3, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_T3_Pd_Ie_S5()
    begin
        Go('T', 3, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S1()
    begin
        Go('T', 4, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S1_G()
    begin
        Go('T', 4, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_T4_Ps_Is_S2()
    begin
        Go('T', 4, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S2_G()
    begin
        Go('T', 4, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_T4_Ps_Is_S3()
    begin
        Go('T', 4, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S3_G()
    begin
        Go('T', 4, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_T4_Ps_Is_S4()
    begin
        Go('T', 4, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S4_G()
    begin
        Go('T', 4, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_T4_Ps_Is_S5()
    begin
        Go('T', 4, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Is_S5_G()
    begin
        Go('T', 4, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_T4_Ps_Id_S1()
    begin
        Go('T', 4, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Id_S2()
    begin
        Go('T', 4, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Id_S3()
    begin
        Go('T', 4, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Id_S4()
    begin
        Go('T', 4, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Id_S5()
    begin
        Go('T', 4, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Ie_S1()
    begin
        Go('T', 4, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Ie_S2()
    begin
        Go('T', 4, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Ie_S3()
    begin
        Go('T', 4, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Ie_S4()
    begin
        Go('T', 4, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_T4_Ps_Ie_S5()
    begin
        Go('T', 4, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S1()
    begin
        Go('T', 4, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S1_G()
    begin
        Go('T', 4, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_T4_Pd_Is_S2()
    begin
        Go('T', 4, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S2_G()
    begin
        Go('T', 4, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_T4_Pd_Is_S3()
    begin
        Go('T', 4, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S3_G()
    begin
        Go('T', 4, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_T4_Pd_Is_S4()
    begin
        Go('T', 4, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S4_G()
    begin
        Go('T', 4, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_T4_Pd_Is_S5()
    begin
        Go('T', 4, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Is_S5_G()
    begin
        Go('T', 4, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_T4_Pd_Id_S1()
    begin
        Go('T', 4, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Id_S2()
    begin
        Go('T', 4, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Id_S3()
    begin
        Go('T', 4, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Id_S4()
    begin
        Go('T', 4, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Id_S5()
    begin
        Go('T', 4, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Ie_S1()
    begin
        Go('T', 4, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Ie_S2()
    begin
        Go('T', 4, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Ie_S3()
    begin
        Go('T', 4, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Ie_S4()
    begin
        Go('T', 4, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_T4_Pd_Ie_S5()
    begin
        Go('T', 4, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S1()
    begin
        Go('E', 1, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S1_G()
    begin
        Go('E', 1, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_E1_Ps_Is_S2()
    begin
        Go('E', 1, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S2_G()
    begin
        Go('E', 1, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_E1_Ps_Is_S3()
    begin
        Go('E', 1, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S3_G()
    begin
        Go('E', 1, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_E1_Ps_Is_S4()
    begin
        Go('E', 1, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S4_G()
    begin
        Go('E', 1, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_E1_Ps_Is_S5()
    begin
        Go('E', 1, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Is_S5_G()
    begin
        Go('E', 1, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_E1_Ps_Id_S1()
    begin
        Go('E', 1, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Id_S2()
    begin
        Go('E', 1, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Id_S3()
    begin
        Go('E', 1, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Id_S4()
    begin
        Go('E', 1, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Id_S5()
    begin
        Go('E', 1, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Ie_S1()
    begin
        Go('E', 1, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Ie_S2()
    begin
        Go('E', 1, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Ie_S3()
    begin
        Go('E', 1, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Ie_S4()
    begin
        Go('E', 1, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_E1_Ps_Ie_S5()
    begin
        Go('E', 1, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S1()
    begin
        Go('E', 1, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S1_G()
    begin
        Go('E', 1, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_E1_Pd_Is_S2()
    begin
        Go('E', 1, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S2_G()
    begin
        Go('E', 1, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_E1_Pd_Is_S3()
    begin
        Go('E', 1, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S3_G()
    begin
        Go('E', 1, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_E1_Pd_Is_S4()
    begin
        Go('E', 1, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S4_G()
    begin
        Go('E', 1, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_E1_Pd_Is_S5()
    begin
        Go('E', 1, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Is_S5_G()
    begin
        Go('E', 1, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_E1_Pd_Id_S1()
    begin
        Go('E', 1, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Id_S2()
    begin
        Go('E', 1, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Id_S3()
    begin
        Go('E', 1, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Id_S4()
    begin
        Go('E', 1, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Id_S5()
    begin
        Go('E', 1, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Ie_S1()
    begin
        Go('E', 1, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Ie_S2()
    begin
        Go('E', 1, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Ie_S3()
    begin
        Go('E', 1, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Ie_S4()
    begin
        Go('E', 1, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_E1_Pd_Ie_S5()
    begin
        Go('E', 1, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S1()
    begin
        Go('E', 2, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S1_G()
    begin
        Go('E', 2, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_E2_Ps_Is_S2()
    begin
        Go('E', 2, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S2_G()
    begin
        Go('E', 2, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_E2_Ps_Is_S3()
    begin
        Go('E', 2, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S3_G()
    begin
        Go('E', 2, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_E2_Ps_Is_S4()
    begin
        Go('E', 2, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S4_G()
    begin
        Go('E', 2, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_E2_Ps_Is_S5()
    begin
        Go('E', 2, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Is_S5_G()
    begin
        Go('E', 2, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_E2_Ps_Id_S1()
    begin
        Go('E', 2, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Id_S2()
    begin
        Go('E', 2, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Id_S3()
    begin
        Go('E', 2, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Id_S4()
    begin
        Go('E', 2, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Id_S5()
    begin
        Go('E', 2, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Ie_S1()
    begin
        Go('E', 2, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Ie_S2()
    begin
        Go('E', 2, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Ie_S3()
    begin
        Go('E', 2, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Ie_S4()
    begin
        Go('E', 2, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_E2_Ps_Ie_S5()
    begin
        Go('E', 2, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S1()
    begin
        Go('E', 2, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S1_G()
    begin
        Go('E', 2, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_E2_Pd_Is_S2()
    begin
        Go('E', 2, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S2_G()
    begin
        Go('E', 2, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_E2_Pd_Is_S3()
    begin
        Go('E', 2, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S3_G()
    begin
        Go('E', 2, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_E2_Pd_Is_S4()
    begin
        Go('E', 2, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S4_G()
    begin
        Go('E', 2, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_E2_Pd_Is_S5()
    begin
        Go('E', 2, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Is_S5_G()
    begin
        Go('E', 2, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_E2_Pd_Id_S1()
    begin
        Go('E', 2, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Id_S2()
    begin
        Go('E', 2, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Id_S3()
    begin
        Go('E', 2, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Id_S4()
    begin
        Go('E', 2, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Id_S5()
    begin
        Go('E', 2, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Ie_S1()
    begin
        Go('E', 2, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Ie_S2()
    begin
        Go('E', 2, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Ie_S3()
    begin
        Go('E', 2, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Ie_S4()
    begin
        Go('E', 2, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_E2_Pd_Ie_S5()
    begin
        Go('E', 2, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S1()
    begin
        Go('E', 3, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S1_G()
    begin
        Go('E', 3, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_E3_Ps_Is_S2()
    begin
        Go('E', 3, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S2_G()
    begin
        Go('E', 3, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_E3_Ps_Is_S3()
    begin
        Go('E', 3, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S3_G()
    begin
        Go('E', 3, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_E3_Ps_Is_S4()
    begin
        Go('E', 3, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S4_G()
    begin
        Go('E', 3, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_E3_Ps_Is_S5()
    begin
        Go('E', 3, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Is_S5_G()
    begin
        Go('E', 3, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_E3_Ps_Id_S1()
    begin
        Go('E', 3, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Id_S2()
    begin
        Go('E', 3, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Id_S3()
    begin
        Go('E', 3, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Id_S4()
    begin
        Go('E', 3, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Id_S5()
    begin
        Go('E', 3, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Ie_S1()
    begin
        Go('E', 3, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Ie_S2()
    begin
        Go('E', 3, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Ie_S3()
    begin
        Go('E', 3, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Ie_S4()
    begin
        Go('E', 3, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_E3_Ps_Ie_S5()
    begin
        Go('E', 3, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S1()
    begin
        Go('E', 3, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S1_G()
    begin
        Go('E', 3, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_E3_Pd_Is_S2()
    begin
        Go('E', 3, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S2_G()
    begin
        Go('E', 3, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_E3_Pd_Is_S3()
    begin
        Go('E', 3, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S3_G()
    begin
        Go('E', 3, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_E3_Pd_Is_S4()
    begin
        Go('E', 3, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S4_G()
    begin
        Go('E', 3, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_E3_Pd_Is_S5()
    begin
        Go('E', 3, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Is_S5_G()
    begin
        Go('E', 3, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_E3_Pd_Id_S1()
    begin
        Go('E', 3, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Id_S2()
    begin
        Go('E', 3, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Id_S3()
    begin
        Go('E', 3, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Id_S4()
    begin
        Go('E', 3, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Id_S5()
    begin
        Go('E', 3, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Ie_S1()
    begin
        Go('E', 3, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Ie_S2()
    begin
        Go('E', 3, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Ie_S3()
    begin
        Go('E', 3, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Ie_S4()
    begin
        Go('E', 3, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_E3_Pd_Ie_S5()
    begin
        Go('E', 3, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S1()
    begin
        Go('E', 4, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S1_G()
    begin
        Go('E', 4, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_E4_Ps_Is_S2()
    begin
        Go('E', 4, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S2_G()
    begin
        Go('E', 4, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_E4_Ps_Is_S3()
    begin
        Go('E', 4, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S3_G()
    begin
        Go('E', 4, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_E4_Ps_Is_S4()
    begin
        Go('E', 4, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S4_G()
    begin
        Go('E', 4, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_E4_Ps_Is_S5()
    begin
        Go('E', 4, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Is_S5_G()
    begin
        Go('E', 4, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_E4_Ps_Id_S1()
    begin
        Go('E', 4, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Id_S2()
    begin
        Go('E', 4, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Id_S3()
    begin
        Go('E', 4, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Id_S4()
    begin
        Go('E', 4, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Id_S5()
    begin
        Go('E', 4, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Ie_S1()
    begin
        Go('E', 4, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Ie_S2()
    begin
        Go('E', 4, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Ie_S3()
    begin
        Go('E', 4, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Ie_S4()
    begin
        Go('E', 4, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_E4_Ps_Ie_S5()
    begin
        Go('E', 4, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S1()
    begin
        Go('E', 4, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S1_G()
    begin
        Go('E', 4, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_E4_Pd_Is_S2()
    begin
        Go('E', 4, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S2_G()
    begin
        Go('E', 4, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_E4_Pd_Is_S3()
    begin
        Go('E', 4, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S3_G()
    begin
        Go('E', 4, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_E4_Pd_Is_S4()
    begin
        Go('E', 4, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S4_G()
    begin
        Go('E', 4, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_E4_Pd_Is_S5()
    begin
        Go('E', 4, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Is_S5_G()
    begin
        Go('E', 4, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_E4_Pd_Id_S1()
    begin
        Go('E', 4, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Id_S2()
    begin
        Go('E', 4, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Id_S3()
    begin
        Go('E', 4, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Id_S4()
    begin
        Go('E', 4, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Id_S5()
    begin
        Go('E', 4, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Ie_S1()
    begin
        Go('E', 4, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Ie_S2()
    begin
        Go('E', 4, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Ie_S3()
    begin
        Go('E', 4, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Ie_S4()
    begin
        Go('E', 4, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_E4_Pd_Ie_S5()
    begin
        Go('E', 4, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S1()
    begin
        Go('S', 1, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S1_G()
    begin
        Go('S', 1, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_S1_Ps_Is_S2()
    begin
        Go('S', 1, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S2_G()
    begin
        Go('S', 1, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_S1_Ps_Is_S3()
    begin
        Go('S', 1, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S3_G()
    begin
        Go('S', 1, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_S1_Ps_Is_S4()
    begin
        Go('S', 1, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S4_G()
    begin
        Go('S', 1, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_S1_Ps_Is_S5()
    begin
        Go('S', 1, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Is_S5_G()
    begin
        Go('S', 1, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_S1_Ps_Id_S1()
    begin
        Go('S', 1, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Id_S2()
    begin
        Go('S', 1, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Id_S3()
    begin
        Go('S', 1, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Id_S4()
    begin
        Go('S', 1, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Id_S5()
    begin
        Go('S', 1, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Ie_S1()
    begin
        Go('S', 1, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Ie_S2()
    begin
        Go('S', 1, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Ie_S3()
    begin
        Go('S', 1, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Ie_S4()
    begin
        Go('S', 1, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_S1_Ps_Ie_S5()
    begin
        Go('S', 1, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S1()
    begin
        Go('S', 1, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S1_G()
    begin
        Go('S', 1, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_S1_Pd_Is_S2()
    begin
        Go('S', 1, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S2_G()
    begin
        Go('S', 1, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_S1_Pd_Is_S3()
    begin
        Go('S', 1, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S3_G()
    begin
        Go('S', 1, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_S1_Pd_Is_S4()
    begin
        Go('S', 1, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S4_G()
    begin
        Go('S', 1, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_S1_Pd_Is_S5()
    begin
        Go('S', 1, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Is_S5_G()
    begin
        Go('S', 1, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_S1_Pd_Id_S1()
    begin
        Go('S', 1, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Id_S2()
    begin
        Go('S', 1, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Id_S3()
    begin
        Go('S', 1, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Id_S4()
    begin
        Go('S', 1, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Id_S5()
    begin
        Go('S', 1, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Ie_S1()
    begin
        Go('S', 1, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Ie_S2()
    begin
        Go('S', 1, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Ie_S3()
    begin
        Go('S', 1, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Ie_S4()
    begin
        Go('S', 1, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_S1_Pd_Ie_S5()
    begin
        Go('S', 1, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S1()
    begin
        Go('S', 2, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S1_G()
    begin
        Go('S', 2, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_S2_Ps_Is_S2()
    begin
        Go('S', 2, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S2_G()
    begin
        Go('S', 2, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_S2_Ps_Is_S3()
    begin
        Go('S', 2, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S3_G()
    begin
        Go('S', 2, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_S2_Ps_Is_S4()
    begin
        Go('S', 2, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S4_G()
    begin
        Go('S', 2, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_S2_Ps_Is_S5()
    begin
        Go('S', 2, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Is_S5_G()
    begin
        Go('S', 2, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_S2_Ps_Id_S1()
    begin
        Go('S', 2, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Id_S2()
    begin
        Go('S', 2, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Id_S3()
    begin
        Go('S', 2, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Id_S4()
    begin
        Go('S', 2, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Id_S5()
    begin
        Go('S', 2, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Ie_S1()
    begin
        Go('S', 2, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Ie_S2()
    begin
        Go('S', 2, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Ie_S3()
    begin
        Go('S', 2, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Ie_S4()
    begin
        Go('S', 2, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_S2_Ps_Ie_S5()
    begin
        Go('S', 2, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S1()
    begin
        Go('S', 2, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S1_G()
    begin
        Go('S', 2, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_S2_Pd_Is_S2()
    begin
        Go('S', 2, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S2_G()
    begin
        Go('S', 2, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_S2_Pd_Is_S3()
    begin
        Go('S', 2, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S3_G()
    begin
        Go('S', 2, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_S2_Pd_Is_S4()
    begin
        Go('S', 2, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S4_G()
    begin
        Go('S', 2, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_S2_Pd_Is_S5()
    begin
        Go('S', 2, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Is_S5_G()
    begin
        Go('S', 2, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_S2_Pd_Id_S1()
    begin
        Go('S', 2, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Id_S2()
    begin
        Go('S', 2, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Id_S3()
    begin
        Go('S', 2, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Id_S4()
    begin
        Go('S', 2, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Id_S5()
    begin
        Go('S', 2, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Ie_S1()
    begin
        Go('S', 2, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Ie_S2()
    begin
        Go('S', 2, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Ie_S3()
    begin
        Go('S', 2, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Ie_S4()
    begin
        Go('S', 2, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_S2_Pd_Ie_S5()
    begin
        Go('S', 2, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S1()
    begin
        Go('S', 3, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S1_G()
    begin
        Go('S', 3, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_S3_Ps_Is_S2()
    begin
        Go('S', 3, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S2_G()
    begin
        Go('S', 3, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_S3_Ps_Is_S3()
    begin
        Go('S', 3, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S3_G()
    begin
        Go('S', 3, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_S3_Ps_Is_S4()
    begin
        Go('S', 3, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S4_G()
    begin
        Go('S', 3, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_S3_Ps_Is_S5()
    begin
        Go('S', 3, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Is_S5_G()
    begin
        Go('S', 3, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_S3_Ps_Id_S1()
    begin
        Go('S', 3, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Id_S2()
    begin
        Go('S', 3, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Id_S3()
    begin
        Go('S', 3, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Id_S4()
    begin
        Go('S', 3, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Id_S5()
    begin
        Go('S', 3, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Ie_S1()
    begin
        Go('S', 3, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Ie_S2()
    begin
        Go('S', 3, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Ie_S3()
    begin
        Go('S', 3, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Ie_S4()
    begin
        Go('S', 3, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_S3_Ps_Ie_S5()
    begin
        Go('S', 3, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S1()
    begin
        Go('S', 3, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S1_G()
    begin
        Go('S', 3, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_S3_Pd_Is_S2()
    begin
        Go('S', 3, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S2_G()
    begin
        Go('S', 3, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_S3_Pd_Is_S3()
    begin
        Go('S', 3, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S3_G()
    begin
        Go('S', 3, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_S3_Pd_Is_S4()
    begin
        Go('S', 3, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S4_G()
    begin
        Go('S', 3, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_S3_Pd_Is_S5()
    begin
        Go('S', 3, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Is_S5_G()
    begin
        Go('S', 3, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_S3_Pd_Id_S1()
    begin
        Go('S', 3, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Id_S2()
    begin
        Go('S', 3, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Id_S3()
    begin
        Go('S', 3, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Id_S4()
    begin
        Go('S', 3, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Id_S5()
    begin
        Go('S', 3, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Ie_S1()
    begin
        Go('S', 3, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Ie_S2()
    begin
        Go('S', 3, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Ie_S3()
    begin
        Go('S', 3, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Ie_S4()
    begin
        Go('S', 3, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_S3_Pd_Ie_S5()
    begin
        Go('S', 3, false, 3, 5, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S1()
    begin
        Go('S', 4, true, 1, 1, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S1_G()
    begin
        Go('S', 4, true, 1, 1, true, true);
    end;

    [Test]
    procedure O_S4_Ps_Is_S2()
    begin
        Go('S', 4, true, 1, 2, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S2_G()
    begin
        Go('S', 4, true, 1, 2, true, true);
    end;

    [Test]
    procedure O_S4_Ps_Is_S3()
    begin
        Go('S', 4, true, 1, 3, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S3_G()
    begin
        Go('S', 4, true, 1, 3, true, true);
    end;

    [Test]
    procedure O_S4_Ps_Is_S4()
    begin
        Go('S', 4, true, 1, 4, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S4_G()
    begin
        Go('S', 4, true, 1, 4, true, true);
    end;

    [Test]
    procedure O_S4_Ps_Is_S5()
    begin
        Go('S', 4, true, 1, 5, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Is_S5_G()
    begin
        Go('S', 4, true, 1, 5, true, true);
    end;

    [Test]
    procedure O_S4_Ps_Id_S1()
    begin
        Go('S', 4, true, 2, 1, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Id_S2()
    begin
        Go('S', 4, true, 2, 2, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Id_S3()
    begin
        Go('S', 4, true, 2, 3, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Id_S4()
    begin
        Go('S', 4, true, 2, 4, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Id_S5()
    begin
        Go('S', 4, true, 2, 5, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Ie_S1()
    begin
        Go('S', 4, true, 3, 1, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Ie_S2()
    begin
        Go('S', 4, true, 3, 2, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Ie_S3()
    begin
        Go('S', 4, true, 3, 3, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Ie_S4()
    begin
        Go('S', 4, true, 3, 4, true, false);
    end;

    [Test]
    procedure O_S4_Ps_Ie_S5()
    begin
        Go('S', 4, true, 3, 5, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S1()
    begin
        Go('S', 4, false, 1, 1, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S1_G()
    begin
        Go('S', 4, false, 1, 1, true, true);
    end;

    [Test]
    procedure O_S4_Pd_Is_S2()
    begin
        Go('S', 4, false, 1, 2, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S2_G()
    begin
        Go('S', 4, false, 1, 2, true, true);
    end;

    [Test]
    procedure O_S4_Pd_Is_S3()
    begin
        Go('S', 4, false, 1, 3, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S3_G()
    begin
        Go('S', 4, false, 1, 3, true, true);
    end;

    [Test]
    procedure O_S4_Pd_Is_S4()
    begin
        Go('S', 4, false, 1, 4, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S4_G()
    begin
        Go('S', 4, false, 1, 4, true, true);
    end;

    [Test]
    procedure O_S4_Pd_Is_S5()
    begin
        Go('S', 4, false, 1, 5, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Is_S5_G()
    begin
        Go('S', 4, false, 1, 5, true, true);
    end;

    [Test]
    procedure O_S4_Pd_Id_S1()
    begin
        Go('S', 4, false, 2, 1, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Id_S2()
    begin
        Go('S', 4, false, 2, 2, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Id_S3()
    begin
        Go('S', 4, false, 2, 3, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Id_S4()
    begin
        Go('S', 4, false, 2, 4, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Id_S5()
    begin
        Go('S', 4, false, 2, 5, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Ie_S1()
    begin
        Go('S', 4, false, 3, 1, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Ie_S2()
    begin
        Go('S', 4, false, 3, 2, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Ie_S3()
    begin
        Go('S', 4, false, 3, 3, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Ie_S4()
    begin
        Go('S', 4, false, 3, 4, true, false);
    end;

    [Test]
    procedure O_S4_Pd_Ie_S5()
    begin
        Go('S', 4, false, 3, 5, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S1()
    begin
        Go('X', 0, true, 1, 1, false, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S1_G()
    begin
        Go('X', 0, true, 1, 1, false, true);
    end;

    [Test]
    procedure X_Ps_Is_R0_S2()
    begin
        Go('X', 0, true, 1, 2, false, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S2_G()
    begin
        Go('X', 0, true, 1, 2, false, true);
    end;

    [Test]
    procedure X_Ps_Is_R0_S3()
    begin
        Go('X', 0, true, 1, 3, false, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S3_G()
    begin
        Go('X', 0, true, 1, 3, false, true);
    end;

    [Test]
    procedure X_Ps_Is_R0_S4()
    begin
        Go('X', 0, true, 1, 4, false, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S4_G()
    begin
        Go('X', 0, true, 1, 4, false, true);
    end;

    [Test]
    procedure X_Ps_Is_R0_S5()
    begin
        Go('X', 0, true, 1, 5, false, false);
    end;

    [Test]
    procedure X_Ps_Is_R0_S5_G()
    begin
        Go('X', 0, true, 1, 5, false, true);
    end;

    [Test]
    procedure X_Ps_Is_R1_S1()
    begin
        Go('X', 0, true, 1, 1, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R1_S1_G()
    begin
        Go('X', 0, true, 1, 1, true, true);
    end;

    [Test]
    procedure X_Ps_Is_R1_S2()
    begin
        Go('X', 0, true, 1, 2, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R1_S2_G()
    begin
        Go('X', 0, true, 1, 2, true, true);
    end;

    [Test]
    procedure X_Ps_Is_R1_S3()
    begin
        Go('X', 0, true, 1, 3, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R1_S3_G()
    begin
        Go('X', 0, true, 1, 3, true, true);
    end;

    [Test]
    procedure X_Ps_Is_R1_S4()
    begin
        Go('X', 0, true, 1, 4, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R1_S4_G()
    begin
        Go('X', 0, true, 1, 4, true, true);
    end;

    [Test]
    procedure X_Ps_Is_R1_S5()
    begin
        Go('X', 0, true, 1, 5, true, false);
    end;

    [Test]
    procedure X_Ps_Is_R1_S5_G()
    begin
        Go('X', 0, true, 1, 5, true, true);
    end;

    [Test]
    procedure X_Ps_Id_R0_S1()
    begin
        Go('X', 0, true, 2, 1, false, false);
    end;

    [Test]
    procedure X_Ps_Id_R0_S2()
    begin
        Go('X', 0, true, 2, 2, false, false);
    end;

    [Test]
    procedure X_Ps_Id_R0_S3()
    begin
        Go('X', 0, true, 2, 3, false, false);
    end;

    [Test]
    procedure X_Ps_Id_R0_S4()
    begin
        Go('X', 0, true, 2, 4, false, false);
    end;

    [Test]
    procedure X_Ps_Id_R0_S5()
    begin
        Go('X', 0, true, 2, 5, false, false);
    end;

    [Test]
    procedure X_Ps_Id_R1_S1()
    begin
        Go('X', 0, true, 2, 1, true, false);
    end;

    [Test]
    procedure X_Ps_Id_R1_S2()
    begin
        Go('X', 0, true, 2, 2, true, false);
    end;

    [Test]
    procedure X_Ps_Id_R1_S3()
    begin
        Go('X', 0, true, 2, 3, true, false);
    end;

    [Test]
    procedure X_Ps_Id_R1_S4()
    begin
        Go('X', 0, true, 2, 4, true, false);
    end;

    [Test]
    procedure X_Ps_Id_R1_S5()
    begin
        Go('X', 0, true, 2, 5, true, false);
    end;

    [Test]
    procedure X_Ps_Ie_R0_S1()
    begin
        Go('X', 0, true, 3, 1, false, false);
    end;

    [Test]
    procedure X_Ps_Ie_R0_S2()
    begin
        Go('X', 0, true, 3, 2, false, false);
    end;

    [Test]
    procedure X_Ps_Ie_R0_S3()
    begin
        Go('X', 0, true, 3, 3, false, false);
    end;

    [Test]
    procedure X_Ps_Ie_R0_S4()
    begin
        Go('X', 0, true, 3, 4, false, false);
    end;

    [Test]
    procedure X_Ps_Ie_R0_S5()
    begin
        Go('X', 0, true, 3, 5, false, false);
    end;

    [Test]
    procedure X_Ps_Ie_R1_S1()
    begin
        Go('X', 0, true, 3, 1, true, false);
    end;

    [Test]
    procedure X_Ps_Ie_R1_S2()
    begin
        Go('X', 0, true, 3, 2, true, false);
    end;

    [Test]
    procedure X_Ps_Ie_R1_S3()
    begin
        Go('X', 0, true, 3, 3, true, false);
    end;

    [Test]
    procedure X_Ps_Ie_R1_S4()
    begin
        Go('X', 0, true, 3, 4, true, false);
    end;

    [Test]
    procedure X_Ps_Ie_R1_S5()
    begin
        Go('X', 0, true, 3, 5, true, false);
    end;

    [Test]
    procedure X_Ps_In_R0_S1()
    begin
        Go('X', 0, true, 4, 1, false, false);
    end;

    [Test]
    procedure X_Ps_In_R0_S2()
    begin
        Go('X', 0, true, 4, 2, false, false);
    end;

    [Test]
    procedure X_Ps_In_R0_S3()
    begin
        Go('X', 0, true, 4, 3, false, false);
    end;

    [Test]
    procedure X_Ps_In_R0_S4()
    begin
        Go('X', 0, true, 4, 4, false, false);
    end;

    [Test]
    procedure X_Ps_In_R0_S5()
    begin
        Go('X', 0, true, 4, 5, false, false);
    end;

    [Test]
    procedure X_Ps_In_R1_S1()
    begin
        Go('X', 0, true, 4, 1, true, false);
    end;

    [Test]
    procedure X_Ps_In_R1_S2()
    begin
        Go('X', 0, true, 4, 2, true, false);
    end;

    [Test]
    procedure X_Ps_In_R1_S3()
    begin
        Go('X', 0, true, 4, 3, true, false);
    end;

    [Test]
    procedure X_Ps_In_R1_S4()
    begin
        Go('X', 0, true, 4, 4, true, false);
    end;

    [Test]
    procedure X_Ps_In_R1_S5()
    begin
        Go('X', 0, true, 4, 5, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S1()
    begin
        Go('X', 0, false, 1, 1, false, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S1_G()
    begin
        Go('X', 0, false, 1, 1, false, true);
    end;

    [Test]
    procedure X_Pd_Is_R0_S2()
    begin
        Go('X', 0, false, 1, 2, false, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S2_G()
    begin
        Go('X', 0, false, 1, 2, false, true);
    end;

    [Test]
    procedure X_Pd_Is_R0_S3()
    begin
        Go('X', 0, false, 1, 3, false, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S3_G()
    begin
        Go('X', 0, false, 1, 3, false, true);
    end;

    [Test]
    procedure X_Pd_Is_R0_S4()
    begin
        Go('X', 0, false, 1, 4, false, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S4_G()
    begin
        Go('X', 0, false, 1, 4, false, true);
    end;

    [Test]
    procedure X_Pd_Is_R0_S5()
    begin
        Go('X', 0, false, 1, 5, false, false);
    end;

    [Test]
    procedure X_Pd_Is_R0_S5_G()
    begin
        Go('X', 0, false, 1, 5, false, true);
    end;

    [Test]
    procedure X_Pd_Is_R1_S1()
    begin
        Go('X', 0, false, 1, 1, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R1_S1_G()
    begin
        Go('X', 0, false, 1, 1, true, true);
    end;

    [Test]
    procedure X_Pd_Is_R1_S2()
    begin
        Go('X', 0, false, 1, 2, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R1_S2_G()
    begin
        Go('X', 0, false, 1, 2, true, true);
    end;

    [Test]
    procedure X_Pd_Is_R1_S3()
    begin
        Go('X', 0, false, 1, 3, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R1_S3_G()
    begin
        Go('X', 0, false, 1, 3, true, true);
    end;

    [Test]
    procedure X_Pd_Is_R1_S4()
    begin
        Go('X', 0, false, 1, 4, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R1_S4_G()
    begin
        Go('X', 0, false, 1, 4, true, true);
    end;

    [Test]
    procedure X_Pd_Is_R1_S5()
    begin
        Go('X', 0, false, 1, 5, true, false);
    end;

    [Test]
    procedure X_Pd_Is_R1_S5_G()
    begin
        Go('X', 0, false, 1, 5, true, true);
    end;

    [Test]
    procedure X_Pd_Id_R0_S1()
    begin
        Go('X', 0, false, 2, 1, false, false);
    end;

    [Test]
    procedure X_Pd_Id_R0_S2()
    begin
        Go('X', 0, false, 2, 2, false, false);
    end;

    [Test]
    procedure X_Pd_Id_R0_S3()
    begin
        Go('X', 0, false, 2, 3, false, false);
    end;

    [Test]
    procedure X_Pd_Id_R0_S4()
    begin
        Go('X', 0, false, 2, 4, false, false);
    end;

    [Test]
    procedure X_Pd_Id_R0_S5()
    begin
        Go('X', 0, false, 2, 5, false, false);
    end;

    [Test]
    procedure X_Pd_Id_R1_S1()
    begin
        Go('X', 0, false, 2, 1, true, false);
    end;

    [Test]
    procedure X_Pd_Id_R1_S2()
    begin
        Go('X', 0, false, 2, 2, true, false);
    end;

    [Test]
    procedure X_Pd_Id_R1_S3()
    begin
        Go('X', 0, false, 2, 3, true, false);
    end;

    [Test]
    procedure X_Pd_Id_R1_S4()
    begin
        Go('X', 0, false, 2, 4, true, false);
    end;

    [Test]
    procedure X_Pd_Id_R1_S5()
    begin
        Go('X', 0, false, 2, 5, true, false);
    end;

    [Test]
    procedure X_Pd_Ie_R0_S1()
    begin
        Go('X', 0, false, 3, 1, false, false);
    end;

    [Test]
    procedure X_Pd_Ie_R0_S2()
    begin
        Go('X', 0, false, 3, 2, false, false);
    end;

    [Test]
    procedure X_Pd_Ie_R0_S3()
    begin
        Go('X', 0, false, 3, 3, false, false);
    end;

    [Test]
    procedure X_Pd_Ie_R0_S4()
    begin
        Go('X', 0, false, 3, 4, false, false);
    end;

    [Test]
    procedure X_Pd_Ie_R0_S5()
    begin
        Go('X', 0, false, 3, 5, false, false);
    end;

    [Test]
    procedure X_Pd_Ie_R1_S1()
    begin
        Go('X', 0, false, 3, 1, true, false);
    end;

    [Test]
    procedure X_Pd_Ie_R1_S2()
    begin
        Go('X', 0, false, 3, 2, true, false);
    end;

    [Test]
    procedure X_Pd_Ie_R1_S3()
    begin
        Go('X', 0, false, 3, 3, true, false);
    end;

    [Test]
    procedure X_Pd_Ie_R1_S4()
    begin
        Go('X', 0, false, 3, 4, true, false);
    end;

    [Test]
    procedure X_Pd_Ie_R1_S5()
    begin
        Go('X', 0, false, 3, 5, true, false);
    end;

    [Test]
    procedure X_Pd_In_R0_S1()
    begin
        Go('X', 0, false, 4, 1, false, false);
    end;

    [Test]
    procedure X_Pd_In_R0_S2()
    begin
        Go('X', 0, false, 4, 2, false, false);
    end;

    [Test]
    procedure X_Pd_In_R0_S3()
    begin
        Go('X', 0, false, 4, 3, false, false);
    end;

    [Test]
    procedure X_Pd_In_R0_S4()
    begin
        Go('X', 0, false, 4, 4, false, false);
    end;

    [Test]
    procedure X_Pd_In_R0_S5()
    begin
        Go('X', 0, false, 4, 5, false, false);
    end;

    [Test]
    procedure X_Pd_In_R1_S1()
    begin
        Go('X', 0, false, 4, 1, true, false);
    end;

    [Test]
    procedure X_Pd_In_R1_S2()
    begin
        Go('X', 0, false, 4, 2, true, false);
    end;

    [Test]
    procedure X_Pd_In_R1_S3()
    begin
        Go('X', 0, false, 4, 3, true, false);
    end;

    [Test]
    procedure X_Pd_In_R1_S4()
    begin
        Go('X', 0, false, 4, 4, true, false);
    end;

    [Test]
    procedure X_Pd_In_R1_S5()
    begin
        Go('X', 0, false, 4, 5, true, false);
    end;
}

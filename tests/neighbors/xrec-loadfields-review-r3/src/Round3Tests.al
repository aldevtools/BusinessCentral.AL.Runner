codeunit 50116 "X Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Setup: Integer; Site: Text; Act: Integer; Bc: Text)
    var
        Mode: Codeunit "X Mode";
    begin
        Mode.ArmUni('', '', '', false);
        Run(Setup, Site, Act, Bc);
    end;

    local procedure Uni(Setup: Integer; K: Code[10]; U: Code[10]; Id: Code[10]; G: Boolean; Bc: Text)
    var
        Mode: Codeunit "X Mode";
    begin
        Mode.ArmUni(K, U, Id, G);
        if Setup = 31 then
            Run(Setup, 'U.I', 1, Bc)
        else
            Run(Setup, '', 0, Bc);
    end;

    local procedure Ae(Setup: Integer; K: Code[10]; U: Code[10]; Id: Code[10]; Act: Integer; Bc: Text)
    var
        Mode: Codeunit "X Mode";
    begin
        Mode.ArmUni(K, U, Id, false);
        if Act = 0 then
            Run(Setup, '', 0, Bc)
        else
            Run(Setup, 'U.I', Act, Bc);
    end;

    local procedure Rows(): Boolean
    var
        R: Record "X Row";
        Mode: Codeunit "X Mode";
    begin
        R.SetRange(K, 'K1', 'K2');
        R.DeleteAll(true);
        Mode.Put(' f=' + R.GetFilters());
        exit(true);
    end;

    local procedure Run(Setup: Integer; Site: Text; Act: Integer; Bc: Text)
    var
        T: Record "X Row";
        U: Record "X Uni";
        Mode: Codeunit "X Mode";
        Ok: Boolean;
        Msg: Text;
        Out: Text;
        I: Integer;
    begin
        T.DeleteAll(false);
        U.DeleteAll(false);
        for I := 1 to 4 do begin
            T.K := 'K' + Format(I);
            T.A := 'a1';
            T.B := 'b' + Format(I);
            T.Insert(false);
        end;
        for I := 1 to 2 do begin
            U.K := 'K' + Format(I);
            U.U := 'U' + Format(I);
            U.A := 'old';
            U.Insert(false);
        end;
        Mode.Arm(Setup, Site, Act);
        Commit();
        ClearLastError();
        // Setup 2 runs from the test method, so that the runner serves its xRec (not from a codeunit's OnRun).
        if Setup = 2 then
            Ok := Rows()
        else
            Ok := Codeunit.Run(Codeunit::"X Worker");
        Msg := GetLastErrorText();
        if Msg.Contains('System ID=') then
            Msg := 'SYSID'
        else
            if Msg.Contains('already exists') then
                Msg := 'KEY ' + CopyStr(Msg, StrLen(Msg) - 30)
            else
                if Msg.Contains('unique index') then
                    Msg := 'UNI ' + CopyStr(Msg, StrLen(Msg) - 30);
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(Msg, 1, 70) + '|' + Mode.All() + '|db ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + '/' + T.B + ';';
            until T.Next() = 0;
        if U.FindSet() then
            repeat
                Out += U.K + '/' + U.U + '/' + U.A + ';';
            until U.Next() = 0;
        // Bc is BC's answer on the 28 series, minor 5 (corpus PR 2478).
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    [Test]
    procedure N_S1_EBD_1()
    begin
        Go(1, 'E.BD', 1, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_2()
    begin
        Go(1, 'E.BD', 2, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_3()
    begin
        Go(1, 'E.BD', 3, 'Yes|||[E.BD x=K4/a1/b4 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1]|db K2/b2;K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_4()
    begin
        Go(1, 'E.BD', 4, 'Yes|||[E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4][E.BD x=K4/a1/b4 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1]|db K2/b2;K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_5()
    begin
        Go(1, 'E.BD', 5, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_6()
    begin
        Go(1, 'E.BD', 6, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_7()
    begin
        Go(1, 'E.BD', 7, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.BD x=K1/a1/M r=K1/a1/b1][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_8()
    begin
        Go(1, 'E.BD', 8, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BM x=K1/a1/N r=K1/a1/N][T.M x=K1/a1/N r=K1/a1/N][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_9()
    begin
        Go(1, 'E.BD', 9, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.BD x=K1/a1/M r=K1/a1/b1][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_10()
    begin
        Go(1, 'E.BD', 10, 'Yes|||[E.BD x=// r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_11()
    begin
        Go(1, 'E.BD', 11, 'Yes|||[E.BD x=//c r=K1/a1/b1][T.D x=//c r=K1/a1/b1][E.D x=//c r=K1/a1/b1][E.AD x=//c r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_12()
    begin
        Go(1, 'E.BD', 12, 'Yes|||[E.BD x=// r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_EBD_13()
    begin
        Go(1, 'E.BD', 13, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[T.I r=K7][E.BD x=K1/a1/N r=K1/a1/b1][T.D x=K1/a1/N r=K1/a1/b1][E.D x=K1/a1/N r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_1()
    begin
        Go(1, 'T.D', 1, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_2()
    begin
        Go(1, 'T.D', 2, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_3()
    begin
        Go(1, 'T.D', 3, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1]|db K2/b2;K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_4()
    begin
        Go(1, 'T.D', 4, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1]|db K2/b2;K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_5()
    begin
        Go(1, 'T.D', 5, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_6()
    begin
        Go(1, 'T.D', 6, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_7()
    begin
        Go(1, 'T.D', 7, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_8()
    begin
        Go(1, 'T.D', 8, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/N r=K1/a1/N][T.M x=K1/a1/N r=K1/a1/N][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_9()
    begin
        Go(1, 'T.D', 9, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_10()
    begin
        Go(1, 'T.D', 10, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_11()
    begin
        Go(1, 'T.D', 11, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=//c r=K1/a1/b1][E.D x=//c r=K1/a1/b1][E.AD x=//c r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_12()
    begin
        Go(1, 'T.D', 12, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S1_TD_13()
    begin
        Go(1, 'T.D', 13, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.I r=K7][T.D x=K1/a1/N r=K1/a1/b1][E.D x=K1/a1/N r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_1()
    begin
        Go(2, 'E.BD', 1, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_2()
    begin
        Go(2, 'E.BD', 2, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_3()
    begin
        Go(2, 'E.BD', 3, 'Yes|||[E.BD x=K4/a1/b4 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_4()
    begin
        Go(2, 'E.BD', 4, 'Yes|||[E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4][E.BD x=K4/a1/b4 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_5()
    begin
        Go(2, 'E.BD', 5, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_6()
    begin
        Go(2, 'E.BD', 6, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_7()
    begin
        Go(2, 'E.BD', 7, 'Yes|||[E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.BD x=K1/a1/M r=K1/a1/b1][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1][E.AD x=K1/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_8()
    begin
        Go(2, 'E.BD', 8, 'Yes|||[E.BM x=K1/a1/N r=K1/a1/N][T.M x=K1/a1/N r=K1/a1/N][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_9()
    begin
        Go(2, 'E.BD', 9, 'Yes|||[E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.BD x=K1/a1/M r=K1/a1/b1][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1][E.AD x=K1/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_10()
    begin
        Go(2, 'E.BD', 10, 'Yes|||[E.BD x=// r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_11()
    begin
        Go(2, 'E.BD', 11, 'Yes|||[E.BD x=//c r=K1/a1/b1][T.D x=//c r=K1/a1/b1][E.D x=//c r=K1/a1/b1][E.AD x=//c r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_12()
    begin
        Go(2, 'E.BD', 12, 'Yes|||[E.BD x=// r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_EBD_13()
    begin
        Go(2, 'E.BD', 13, 'Yes|||[T.I r=K7][E.BD x=K1/a1/N r=K1/a1/b1][T.D x=K1/a1/N r=K1/a1/b1][E.D x=K1/a1/N r=K1/a1/b1][E.AD x=K1/a1/N r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K7/;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_1()
    begin
        Go(2, 'T.D', 1, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_2()
    begin
        Go(2, 'T.D', 2, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_3()
    begin
        Go(2, 'T.D', 3, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_4()
    begin
        Go(2, 'T.D', 4, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K1/a1/b1][E.D x=K4/a1/b4 r=K1/a1/b1][E.AD x=K4/a1/b4 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_5()
    begin
        Go(2, 'T.D', 5, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_6()
    begin
        Go(2, 'T.D', 6, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_7()
    begin
        Go(2, 'T.D', 7, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1][E.AD x=K1/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_8()
    begin
        Go(2, 'T.D', 8, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/N r=K1/a1/N][T.M x=K1/a1/N r=K1/a1/N][T.D x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=K1/a1/b1 r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_9()
    begin
        Go(2, 'T.D', 9, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][T.D x=K1/a1/M r=K1/a1/b1][E.D x=K1/a1/M r=K1/a1/b1][E.AD x=K1/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_10()
    begin
        Go(2, 'T.D', 10, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_11()
    begin
        Go(2, 'T.D', 11, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=//c r=K1/a1/b1][E.D x=//c r=K1/a1/b1][E.AD x=//c r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_12()
    begin
        Go(2, 'T.D', 12, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.D x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][T.D x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][T.D x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure N_S2_TD_13()
    begin
        Go(2, 'T.D', 13, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][T.I r=K7][T.D x=K1/a1/N r=K1/a1/b1][E.D x=K1/a1/N r=K1/a1/b1][E.AD x=K1/a1/N r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][T.D x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2] f=K: K1..K2|db K3/b3;K4/b4;K7/;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure J_Replace()
    begin
        Go(20, '', 0, 'No|InconsistentRead|The field ''$systemId'' on table ''X Row'' has changed in the database bet||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure J_Assign()
    begin
        Go(21, '', 0, 'Yes||| B=b1|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure J_AssignReplaceSameId()
    begin
        Go(22, '', 0, 'No|InconsistentRead|The field ''$systemId'' on table ''X Row'' has changed in the database bet||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure J_AssignReplaceOtherId()
    begin
        Go(23, '', 0, 'No|InconsistentRead|The field ''$systemId'' on table ''X Row'' has changed in the database bet||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U9_IdK1()
    begin
        Uni(30, 'K1', 'U9', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U9_IdK1_G()
    begin
        Uni(30, 'K1', 'U9', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U9_IdK2()
    begin
        Uni(30, 'K1', 'U9', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U9_IdK2_G()
    begin
        Uni(30, 'K1', 'U9', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U1_IdK1()
    begin
        Uni(30, 'K1', 'U1', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U1_IdK1_G()
    begin
        Uni(30, 'K1', 'U1', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U1_IdK2()
    begin
        Uni(30, 'K1', 'U1', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U1_IdK2_G()
    begin
        Uni(30, 'K1', 'U1', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U2_IdK1()
    begin
        Uni(30, 'K1', 'U2', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U2_IdK1_G()
    begin
        Uni(30, 'K1', 'U2', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U2_IdK2()
    begin
        Uni(30, 'K1', 'U2', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K1_U2_IdK2_G()
    begin
        Uni(30, 'K1', 'U2', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U9_IdK1()
    begin
        Uni(30, 'K9', 'U9', 'K1', false, 'No|DB:RecordExists|SYSID||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U9_IdK1_G()
    begin
        Uni(30, 'K9', 'U9', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U9_IdK2()
    begin
        Uni(30, 'K9', 'U9', 'K2', false, 'No|DB:RecordExists|SYSID||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U9_IdK2_G()
    begin
        Uni(30, 'K9', 'U9', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U1_IdK1()
    begin
        Uni(30, 'K9', 'U1', 'K1', false, 'No|DB:RecordExists|UNI or the following fields: U=''U1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U1_IdK1_G()
    begin
        Uni(30, 'K9', 'U1', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U1_IdK2()
    begin
        Uni(30, 'K9', 'U1', 'K2', false, 'No|DB:RecordExists|UNI or the following fields: U=''U1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U1_IdK2_G()
    begin
        Uni(30, 'K9', 'U1', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U2_IdK1()
    begin
        Uni(30, 'K9', 'U2', 'K1', false, 'No|DB:RecordExists|UNI or the following fields: U=''U2''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U2_IdK1_G()
    begin
        Uni(30, 'K9', 'U2', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U2_IdK2()
    begin
        Uni(30, 'K9', 'U2', 'K2', false, 'No|DB:RecordExists|UNI or the following fields: U=''U2''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Given_K9_U2_IdK2_G()
    begin
        Uni(30, 'K9', 'U2', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U9_IdK1()
    begin
        Uni(31, 'K1', 'U9', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U9_IdK1_G()
    begin
        Uni(31, 'K1', 'U9', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U9_IdK2()
    begin
        Uni(31, 'K1', 'U9', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U9_IdK2_G()
    begin
        Uni(31, 'K1', 'U9', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U1_IdK1()
    begin
        Uni(31, 'K1', 'U1', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U1_IdK1_G()
    begin
        Uni(31, 'K1', 'U1', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U1_IdK2()
    begin
        Uni(31, 'K1', 'U1', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U1_IdK2_G()
    begin
        Uni(31, 'K1', 'U1', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U2_IdK1()
    begin
        Uni(31, 'K1', 'U2', 'K1', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U2_IdK1_G()
    begin
        Uni(31, 'K1', 'U2', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U2_IdK2()
    begin
        Uni(31, 'K1', 'U2', 'K2', false, 'No|DB:RecordExists|KEY ation fields and values: K=''K1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K1_U2_IdK2_G()
    begin
        Uni(31, 'K1', 'U2', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U9_IdK1()
    begin
        Uni(31, 'K9', 'U9', 'K1', false, 'No|DB:RecordExists|SYSID||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U9_IdK1_G()
    begin
        Uni(31, 'K9', 'U9', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U9_IdK2()
    begin
        Uni(31, 'K9', 'U9', 'K2', false, 'No|DB:RecordExists|SYSID||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U9_IdK2_G()
    begin
        Uni(31, 'K9', 'U9', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U1_IdK1()
    begin
        Uni(31, 'K9', 'U1', 'K1', false, 'No|DB:RecordExists|UNI or the following fields: U=''U1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U1_IdK1_G()
    begin
        Uni(31, 'K9', 'U1', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U1_IdK2()
    begin
        Uni(31, 'K9', 'U1', 'K2', false, 'No|DB:RecordExists|UNI or the following fields: U=''U1''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U1_IdK2_G()
    begin
        Uni(31, 'K9', 'U1', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U2_IdK1()
    begin
        Uni(31, 'K9', 'U2', 'K1', false, 'No|DB:RecordExists|UNI or the following fields: U=''U2''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U2_IdK1_G()
    begin
        Uni(31, 'K9', 'U2', 'K1', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U2_IdK2()
    begin
        Uni(31, 'K9', 'U2', 'K2', false, 'No|DB:RecordExists|UNI or the following fields: U=''U2''||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure U_Trig_K9_U2_IdK2_G()
    begin
        Uni(31, 'K9', 'U2', 'K2', true, 'Yes|DB:RecordExists|Error code: 85132273| ins=No same1=No same2=No|db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_S_Key()
    begin
        Ae(32, 'K1', 'U9', '', 0, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_S_Id_Set()
    begin
        Ae(32, 'K9', 'U9', 'K2', 1, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_S_KeyId_Set()
    begin
        Ae(32, 'K1', 'U9', 'K1', 1, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_S_KeyId_GetMod()
    begin
        Ae(32, 'K9', 'U9', 'K1', 2, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_R_Key()
    begin
        Ae(33, 'K1', 'U9', '', 0, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_R_Id_Set()
    begin
        Ae(33, 'K9', 'U9', 'K2', 1, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_R_KeyId_Set()
    begin
        Ae(33, 'K1', 'U9', 'K1', 1, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;

    [Test]
    procedure A_R_KeyId_GetMod()
    begin
        Ae(33, 'K9', 'U9', 'K1', 2, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;K1/U1/old;K2/U2/old;');
    end;
}

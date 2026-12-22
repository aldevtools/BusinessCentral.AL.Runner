codeunit 50106 "P Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Setup: Integer; Site: Text; Act: Integer; RFirst: Boolean; Cut: Boolean; Bc: Text)
    var
        T: Record "P Row";
        P: Record "P Plain";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Worker: Codeunit "P Worker";
        Ok: Boolean;
        I: Integer;
        Out: Text;
    begin
        T.DeleteAll(false);
        P.DeleteAll(false);
        for I := 1 to 4 do begin
            T.K := 'K' + Format(I);
            T.A := 'a' + Format(I);
            T.B := 'b' + Format(I);
            T.C := 'c' + Format(I);
            T.Insert(false);
            P.TransferFields(T);
            P.Insert(false);
        end;
        Log.Reset();
        Mode.Arm(Setup, Site, Act, RFirst);
        Commit();
        ClearLastError();
        if Setup in [5, 6] then
            Ok := Rows(Setup)
        else
            Ok := Worker.Run();
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 120) + '|' + Log.All() + '|rows ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + '/' + T.A + '/' + T.B + '/' + T.C + ';';
            until T.Next() = 0;
        Out += '|plain ';
        if P.FindSet() then
            repeat
                Out += P.K + '/' + P.A + '/' + P.B + ';';
            until P.Next() = 0;
        if Cut then
            Out := CopyStr(Out, 1, StrLen(Bc));
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    local procedure Rows(Setup: Integer): Boolean
    var
        R: Record "P Row";
        Log: Codeunit "P Log";
    begin
        if Setup = 5 then
            R.SetRange(K, 'K1')
        else
            R.SetRange(K, 'K1', 'K3');
        R.DeleteAll(true);
        Log.Site('ret r=' + R.K + '/' + R.A + '/' + R.B);
        exit(true);
    end;

    [Test]
    procedure C_S1_EAD_1()
    begin
        Go(1, 'E.AD', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_2()
    begin
        Go(1, 'E.AD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_3()
    begin
        Go(1, 'E.AD', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_4()
    begin
        Go(1, 'E.AD', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_5()
    begin
        Go(1, 'E.AD', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_6()
    begin
        Go(1, 'E.AD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_7()
    begin
        Go(1, 'E.AD', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_8()
    begin
        Go(1, 'E.AD', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_9()
    begin
        Go(1, 'E.AD', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_10()
    begin
        Go(1, 'E.AD', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_11()
    begin
        Go(1, 'E.AD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_12()
    begin
        Go(1, 'E.AD', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_13()
    begin
        Go(1, 'E.AD', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EAD_14()
    begin
        Go(1, 'E.AD', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_1()
    begin
        Go(1, 'E.BD', 1, false, false,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_2()
    begin
        Go(1, 'E.BD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_3()
    begin
        Go(1, 'E.BD', 3, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_4()
    begin
        Go(1, 'E.BD', 4, false, false,
            'Yes|||E.BD x=K1// r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_5()
    begin
        Go(1, 'E.BD', 5, false, false,
            'Yes|||E.BD x=// r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_6()
    begin
        Go(1, 'E.BD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_7()
    begin
        Go(1, 'E.BD', 7, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_8()
    begin
        Go(1, 'E.BD', 8, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_9()
    begin
        Go(1, 'E.BD', 9, false, false,
            'Yes|||E.BD x=K1/a1/V r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_10()
    begin
        Go(1, 'E.BD', 10, false, false,
            'Yes|||E.BD x=K1/a1/P r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_11()
    begin
        Go(1, 'E.BD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_12()
    begin
        Go(1, 'E.BD', 12, false, false,
            'Yes|||E.BD x=K1/a1/T r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S1_EBD_13()
    begin
        Go(1, 'E.BD', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/M r=K1/a1/M;T.D x=K1/a1/M r=K1/a1/M;E.D x=K1/a' +
            '1/M r=K1/a1/M;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b');
    end;

    [Test]
    procedure C_S1_EBD_14()
    begin
        Go(1, 'E.BD', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/N r=K1/a1/N;T.D x=K1/a1/N r=K1/a1/N;E.D x=K1/a' +
            '1/N r=K1/a1/N;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b');
    end;

    [Test]
    procedure C_S1_ED_1()
    begin
        Go(1, 'E.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_2()
    begin
        Go(1, 'E.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_3()
    begin
        Go(1, 'E.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_4()
    begin
        Go(1, 'E.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S1_ED_5()
    begin
        Go(1, 'E.D', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_6()
    begin
        Go(1, 'E.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_7()
    begin
        Go(1, 'E.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_8()
    begin
        Go(1, 'E.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_9()
    begin
        Go(1, 'E.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_10()
    begin
        Go(1, 'E.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_11()
    begin
        Go(1, 'E.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_12()
    begin
        Go(1, 'E.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_ED_13()
    begin
        Go(1, 'E.D', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/M r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3');
    end;

    [Test]
    procedure C_S1_ED_14()
    begin
        Go(1, 'E.D', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S1_TD_1()
    begin
        Go(1, 'T.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_2()
    begin
        Go(1, 'T.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_3()
    begin
        Go(1, 'T.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_4()
    begin
        Go(1, 'T.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_5()
    begin
        Go(1, 'T.D', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_6()
    begin
        Go(1, 'T.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_7()
    begin
        Go(1, 'T.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_8()
    begin
        Go(1, 'T.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_9()
    begin
        Go(1, 'T.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_10()
    begin
        Go(1, 'T.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_11()
    begin
        Go(1, 'T.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_12()
    begin
        Go(1, 'T.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_TD_13()
    begin
        Go(1, 'T.D', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K' +
            '1/a1/M r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/');
    end;

    [Test]
    procedure C_S1_TD_14()
    begin
        Go(1, 'T.D', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S1_none_0()
    begin
        Go(1, '', 0, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S1_none_0_R()
    begin
        Go(1, '', 0, true, false,
            'Yes|||E.BD r=K1/a1/b1 x=K1/a1/b1;T.D r=K1/a1/b1 x=K1/a1/b1;E.D r=K1/a1/b1 x=K1/a1/b1;E.AD r=K1/a1/b1 x=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_1()
    begin
        Go(2, 'E.AD', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_2()
    begin
        Go(2, 'E.AD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_3()
    begin
        Go(2, 'E.AD', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_4()
    begin
        Go(2, 'E.AD', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_5()
    begin
        Go(2, 'E.AD', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_6()
    begin
        Go(2, 'E.AD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_7()
    begin
        Go(2, 'E.AD', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_8()
    begin
        Go(2, 'E.AD', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_9()
    begin
        Go(2, 'E.AD', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_10()
    begin
        Go(2, 'E.AD', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_11()
    begin
        Go(2, 'E.AD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_12()
    begin
        Go(2, 'E.AD', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b' +
            '3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_13()
    begin
        Go(2, 'E.AD', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EAD_14()
    begin
        Go(2, 'E.AD', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_1()
    begin
        Go(2, 'E.BD', 1, false, false,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_2()
    begin
        Go(2, 'E.BD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_3()
    begin
        Go(2, 'E.BD', 3, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_4()
    begin
        Go(2, 'E.BD', 4, false, false,
            'Yes|||E.BD x=K1// r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_5()
    begin
        Go(2, 'E.BD', 5, false, false,
            'Yes|||E.BD x=// r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_6()
    begin
        Go(2, 'E.BD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_7()
    begin
        Go(2, 'E.BD', 7, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_8()
    begin
        Go(2, 'E.BD', 8, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_9()
    begin
        Go(2, 'E.BD', 9, false, false,
            'Yes|||E.BD x=K1/a1/V r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_10()
    begin
        Go(2, 'E.BD', 10, false, false,
            'Yes|||E.BD x=K1/a1/P r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_11()
    begin
        Go(2, 'E.BD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_12()
    begin
        Go(2, 'E.BD', 12, false, false,
            'Yes|||E.BD x=K1/a1/T r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S2_EBD_13()
    begin
        Go(2, 'E.BD', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/M r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K1' +
            '/a1/M r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a');
    end;

    [Test]
    procedure C_S2_EBD_14()
    begin
        Go(2, 'E.BD', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S2_ED_1()
    begin
        Go(2, 'E.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_2()
    begin
        Go(2, 'E.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_3()
    begin
        Go(2, 'E.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_4()
    begin
        Go(2, 'E.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S2_ED_5()
    begin
        Go(2, 'E.D', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_6()
    begin
        Go(2, 'E.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_7()
    begin
        Go(2, 'E.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_8()
    begin
        Go(2, 'E.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_9()
    begin
        Go(2, 'E.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_10()
    begin
        Go(2, 'E.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_11()
    begin
        Go(2, 'E.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_12()
    begin
        Go(2, 'E.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_ED_13()
    begin
        Go(2, 'E.D', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/M r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3');
    end;

    [Test]
    procedure C_S2_ED_14()
    begin
        Go(2, 'E.D', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S2_TD_1()
    begin
        Go(2, 'T.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_2()
    begin
        Go(2, 'T.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_3()
    begin
        Go(2, 'T.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_4()
    begin
        Go(2, 'T.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_5()
    begin
        Go(2, 'T.D', 5, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_6()
    begin
        Go(2, 'T.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_7()
    begin
        Go(2, 'T.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_8()
    begin
        Go(2, 'T.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_9()
    begin
        Go(2, 'T.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_10()
    begin
        Go(2, 'T.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_11()
    begin
        Go(2, 'T.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_12()
    begin
        Go(2, 'T.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;' +
            'K4/a4/b4;');
    end;

    [Test]
    procedure C_S2_TD_13()
    begin
        Go(2, 'T.D', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K' +
            '1/a1/M r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/');
    end;

    [Test]
    procedure C_S2_TD_14()
    begin
        Go(2, 'T.D', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=' +
            'K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S2_none_0()
    begin
        Go(2, '', 0, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_1()
    begin
        Go(3, 'E.AI', 1, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K' +
            '1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_2()
    begin
        Go(3, 'E.AI', 2, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_3()
    begin
        Go(3, 'E.AI', 3, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_4()
    begin
        Go(3, 'E.AI', 4, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_5()
    begin
        Go(3, 'E.AI', 5, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/' +
            'b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_6()
    begin
        Go(3, 'E.AI', 6, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_7()
    begin
        Go(3, 'E.AI', 7, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_8()
    begin
        Go(3, 'E.AI', 8, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_9()
    begin
        Go(3, 'E.AI', 9, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/V r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K' +
            '1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_10()
    begin
        Go(3, 'E.AI', 10, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/P r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K' +
            '1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_11()
    begin
        Go(3, 'E.AI', 11, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_12()
    begin
        Go(3, 'E.AI', 12, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/T r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K' +
            '1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EAI_13()
    begin
        Go(3, 'E.AI', 13, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=' +
            'K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S3_EAI_14()
    begin
        Go(3, 'E.AI', 14, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=' +
            'K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S3_EBI_1()
    begin
        Go(3, 'E.BI', 1, false, false,
            'Yes|||E.BI x=K9/a1/Z r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_2()
    begin
        Go(3, 'E.BI', 2, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_3()
    begin
        Go(3, 'E.BI', 3, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_4()
    begin
        Go(3, 'E.BI', 4, false, false,
            'Yes|||E.BI x=K9// r=K9/a1/b1;T.I x=K9// r=K9/a1/b1;E.I x=K9// r=K9/a1/b1;E.AI x=K9// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b' +
            '2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_5()
    begin
        Go(3, 'E.BI', 5, false, false,
            'Yes|||E.BI x=// r=K9/a1/b1;T.I x=// r=K9/a1/b1;E.I x=// r=K9/a1/b1;E.AI x=// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_6()
    begin
        Go(3, 'E.BI', 6, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_7()
    begin
        Go(3, 'E.BI', 7, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_8()
    begin
        Go(3, 'E.BI', 8, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_9()
    begin
        Go(3, 'E.BI', 9, false, false,
            'Yes|||E.BI x=K9/a1/V r=K9/a1/b1;T.I x=K9/a1/V r=K9/a1/b1;E.I x=K9/a1/V r=K9/a1/b1;E.AI x=K9/a1/V r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_10()
    begin
        Go(3, 'E.BI', 10, false, false,
            'Yes|||E.BI x=K9/a1/P r=K9/a1/b1;T.I x=K9/a1/P r=K9/a1/b1;E.I x=K9/a1/P r=K9/a1/b1;E.AI x=K9/a1/P r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_11()
    begin
        Go(3, 'E.BI', 11, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_12()
    begin
        Go(3, 'E.BI', 12, false, false,
            'Yes|||E.BI x=K9/a1/T r=K9/a1/b1;T.I x=K9/a1/T r=K9/a1/b1;E.I x=K9/a1/T r=K9/a1/b1;E.AI x=K9/a1/T r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_13()
    begin
        Go(3, 'E.BI', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EBI_14()
    begin
        Go(3, 'E.BI', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_1()
    begin
        Go(3, 'E.I', 1, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1' +
            '/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_2()
    begin
        Go(3, 'E.I', 2, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_3()
    begin
        Go(3, 'E.I', 3, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_4()
    begin
        Go(3, 'E.I', 4, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9// r=K9/a1/b1;E.AI x=K9// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1' +
            ';K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_5()
    begin
        Go(3, 'E.I', 5, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=// r=K9/a1/b1;E.AI x=// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/' +
            'a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_6()
    begin
        Go(3, 'E.I', 6, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_7()
    begin
        Go(3, 'E.I', 7, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_8()
    begin
        Go(3, 'E.I', 8, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_9()
    begin
        Go(3, 'E.I', 9, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/V r=K9/a1/b1;E.AI x=K9/a1/V r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1' +
            '/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_10()
    begin
        Go(3, 'E.I', 10, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/P r=K9/a1/b1;E.AI x=K9/a1/P r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1' +
            '/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_11()
    begin
        Go(3, 'E.I', 11, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_12()
    begin
        Go(3, 'E.I', 12, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/T r=K9/a1/b1;E.AI x=K9/a1/T r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1' +
            '/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_13()
    begin
        Go(3, 'E.I', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plai' +
            'n K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_EI_14()
    begin
        Go(3, 'E.I', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plai' +
            'n K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_1()
    begin
        Go(3, 'T.I', 1, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/' +
            'a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_2()
    begin
        Go(3, 'T.I', 2, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_3()
    begin
        Go(3, 'T.I', 3, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_4()
    begin
        Go(3, 'T.I', 4, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9// r=K9/a1/b1;E.I x=K9// r=K9/a1/b1;E.AI x=K9// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/' +
            'a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_5()
    begin
        Go(3, 'T.I', 5, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=// r=K9/a1/b1;E.I x=// r=K9/a1/b1;E.AI x=// r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_6()
    begin
        Go(3, 'T.I', 6, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_7()
    begin
        Go(3, 'T.I', 7, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_8()
    begin
        Go(3, 'T.I', 8, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K4/a4/b4 r=K9/a1/b1;E.I x=K4/a4/b4 r=K9/a1/b1;E.AI x=K4/a4/b4 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_9()
    begin
        Go(3, 'T.I', 9, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/V r=K9/a1/b1;E.I x=K9/a1/V r=K9/a1/b1;E.AI x=K9/a1/V r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/' +
            'a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_10()
    begin
        Go(3, 'T.I', 10, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/P r=K9/a1/b1;E.I x=K9/a1/P r=K9/a1/b1;E.AI x=K9/a1/P r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/' +
            'a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_11()
    begin
        Go(3, 'T.I', 11, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_12()
    begin
        Go(3, 'T.I', 12, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/T r=K9/a1/b1;E.I x=K9/a1/T r=K9/a1/b1;E.AI x=K9/a1/T r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/' +
            'a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_13()
    begin
        Go(3, 'T.I', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_TI_14()
    begin
        Go(3, 'T.I', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S3_none_0()
    begin
        Go(3, '', 0, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_1()
    begin
        Go(4, 'E.AI', 1, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/' +
            'a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_2()
    begin
        Go(4, 'E.AI', 2, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_3()
    begin
        Go(4, 'E.AI', 3, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_4()
    begin
        Go(4, 'E.AI', 4, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_5()
    begin
        Go(4, 'E.AI', 5, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_6()
    begin
        Go(4, 'E.AI', 6, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_7()
    begin
        Go(4, 'E.AI', 7, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_8()
    begin
        Go(4, 'E.AI', 8, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_9()
    begin
        Go(4, 'E.AI', 9, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/V r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/' +
            'a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_10()
    begin
        Go(4, 'E.AI', 10, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/P r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/' +
            'a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_11()
    begin
        Go(4, 'E.AI', 11, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_12()
    begin
        Go(4, 'E.AI', 12, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/T r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/' +
            'a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_13()
    begin
        Go(4, 'E.AI', 13, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/M r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9/M/;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EAI_14()
    begin
        Go(4, 'E.AI', 14, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9/N/;|plain K1/a1/b1;K2/a2/b2;K3/' +
            'a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_1()
    begin
        Go(4, 'E.BI', 1, false, false,
            'Yes|||E.BI x=K9/a9/Z r=K9/a9/;T.I x=K9/a9/Z r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_2()
    begin
        Go(4, 'E.BI', 2, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_3()
    begin
        Go(4, 'E.BI', 3, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2' +
            '/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_4()
    begin
        Go(4, 'E.BI', 4, false, false,
            'Yes|||E.BI x=K9// r=K9/a9/;T.I x=K9// r=K9/a9/;E.I x=K9// r=K9/a9/;E.AI x=K9// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_5()
    begin
        Go(4, 'E.BI', 5, false, false,
            'Yes|||E.BI x=// r=K9/a9/;T.I x=// r=K9/a9/;E.I x=// r=K9/a9/;E.AI x=// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_6()
    begin
        Go(4, 'E.BI', 6, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_7()
    begin
        Go(4, 'E.BI', 7, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2' +
            '/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_8()
    begin
        Go(4, 'E.BI', 8, false, false,
            'Yes|||E.BI x=K4/a4/b4 r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2' +
            '/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_9()
    begin
        Go(4, 'E.BI', 9, false, false,
            'Yes|||E.BI x=K9/a9/V r=K9/a9/;T.I x=K9/a9/V r=K9/a9/;E.I x=K9/a9/V r=K9/a9/;E.AI x=K9/a9/V r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_10()
    begin
        Go(4, 'E.BI', 10, false, false,
            'Yes|||E.BI x=K9/a9/P r=K9/a9/;T.I x=K9/a9/P r=K9/a9/;E.I x=K9/a9/P r=K9/a9/;E.AI x=K9/a9/P r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_11()
    begin
        Go(4, 'E.BI', 11, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_12()
    begin
        Go(4, 'E.BI', 12, false, false,
            'Yes|||E.BI x=K9/a9/T r=K9/a9/;T.I x=K9/a9/T r=K9/a9/;E.I x=K9/a9/T r=K9/a9/;E.AI x=K9/a9/T r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_13()
    begin
        Go(4, 'E.BI', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EBI_14()
    begin
        Go(4, 'E.BI', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_1()
    begin
        Go(4, 'E.I', 1, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_2()
    begin
        Go(4, 'E.I', 2, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_3()
    begin
        Go(4, 'E.I', 3, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_4()
    begin
        Go(4, 'E.I', 4, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9// r=K9/a9/;E.AI x=K9// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3' +
            ';K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_5()
    begin
        Go(4, 'E.I', 5, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=// r=K9/a9/;E.AI x=// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_6()
    begin
        Go(4, 'E.I', 6, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_7()
    begin
        Go(4, 'E.I', 7, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_8()
    begin
        Go(4, 'E.I', 8, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;' +
            'K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_9()
    begin
        Go(4, 'E.I', 9, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/V r=K9/a9/;E.AI x=K9/a9/V r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_10()
    begin
        Go(4, 'E.I', 10, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/P r=K9/a9/;E.AI x=K9/a9/P r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_11()
    begin
        Go(4, 'E.I', 11, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_12()
    begin
        Go(4, 'E.I', 12, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/T r=K9/a9/;E.AI x=K9/a9/T r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3' +
            '/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_13()
    begin
        Go(4, 'E.I', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/' +
            'b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_EI_14()
    begin
        Go(4, 'E.I', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/' +
            'b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_1()
    begin
        Go(4, 'T.I', 1, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/Z r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K' +
            '3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_2()
    begin
        Go(4, 'T.I', 2, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_3()
    begin
        Go(4, 'T.I', 3, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b' +
            '2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_4()
    begin
        Go(4, 'T.I', 4, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9// r=K9/a9/;E.I x=K9// r=K9/a9/;E.AI x=K9// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_5()
    begin
        Go(4, 'T.I', 5, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=// r=K9/a9/;E.I x=// r=K9/a9/;E.AI x=// r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S4_TI_6()
    begin
        Go(4, 'T.I', 6, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_7()
    begin
        Go(4, 'T.I', 7, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b' +
            '2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_8()
    begin
        Go(4, 'T.I', 8, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K4/a4/b4 r=K9/a9/;E.I x=K4/a4/b4 r=K9/a9/;E.AI x=K4/a4/b4 r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b' +
            '2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_9()
    begin
        Go(4, 'T.I', 9, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/V r=K9/a9/;E.I x=K9/a9/V r=K9/a9/;E.AI x=K9/a9/V r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K' +
            '3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_10()
    begin
        Go(4, 'T.I', 10, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/P r=K9/a9/;E.I x=K9/a9/P r=K9/a9/;E.AI x=K9/a9/P r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K' +
            '3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_11()
    begin
        Go(4, 'T.I', 11, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_12()
    begin
        Go(4, 'T.I', 12, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/T r=K9/a9/;E.I x=K9/a9/T r=K9/a9/;E.AI x=K9/a9/T r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K' +
            '3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_13()
    begin
        Go(4, 'T.I', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S4_TI_14()
    begin
        Go(4, 'T.I', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K' +
            '4/a4/b4;');
    end;

    [Test]
    procedure C_S4_none_0()
    begin
        Go(4, '', 0, false, false,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a9//;|plain K1/a1/b1;K2/a2/b2;K3/a' +
            '3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_1()
    begin
        Go(5, 'E.AD', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a' +
            '4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_2()
    begin
        Go(5, 'E.AD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_3()
    begin
        Go(5, 'E.AD', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_4()
    begin
        Go(5, 'E.AD', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EAD_5()
    begin
        Go(5, 'E.AD', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2' +
            ' r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3');
    end;

    [Test]
    procedure C_S5_EAD_6()
    begin
        Go(5, 'E.AD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_7()
    begin
        Go(5, 'E.AD', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_8()
    begin
        Go(5, 'E.AD', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_9()
    begin
        Go(5, 'E.AD', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a' +
            '4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_10()
    begin
        Go(5, 'E.AD', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a' +
            '4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_11()
    begin
        Go(5, 'E.AD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_12()
    begin
        Go(5, 'E.AD', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a' +
            '4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_13()
    begin
        Go(5, 'E.AD', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_EAD_14()
    begin
        Go(5, 'E.AD', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_1()
    begin
        Go(5, 'E.BD', 1, false, false,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EBD_2()
    begin
        Go(5, 'E.BD', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_3()
    begin
        Go(5, 'E.BD', 3, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_4()
    begin
        Go(5, 'E.BD', 4, false, false,
            'Yes|||E.BD x=K1// r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_5()
    begin
        Go(5, 'E.BD', 5, false, true,
            'Yes|||E.BD x=// r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/a2/b2;E.BD x' +
            '=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3 r=K3/a3/b3;');
    end;

    [Test]
    procedure C_S5_EBD_6()
    begin
        Go(5, 'E.BD', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_7()
    begin
        Go(5, 'E.BD', 7, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_8()
    begin
        Go(5, 'E.BD', 8, false, false,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_9()
    begin
        Go(5, 'E.BD', 9, false, false,
            'Yes|||E.BD x=K1/a1/V r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EBD_10()
    begin
        Go(5, 'E.BD', 10, false, false,
            'Yes|||E.BD x=K1/a1/P r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EBD_11()
    begin
        Go(5, 'E.BD', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_EBD_12()
    begin
        Go(5, 'E.BD', 12, false, false,
            'Yes|||E.BD x=K1/a1/T r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EBD_13()
    begin
        Go(5, 'E.BD', 13, false, false,
            'Yes|||E.BD x=K1/a1/M r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b' +
            '4;');
    end;

    [Test]
    procedure C_S5_EBD_14()
    begin
        Go(5, 'E.BD', 14, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_1()
    begin
        Go(5, 'E.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S5_ED_2()
    begin
        Go(5, 'E.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_3()
    begin
        Go(5, 'E.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_4()
    begin
        Go(5, 'E.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_5()
    begin
        Go(5, 'E.D', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/' +
            'a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3');
    end;

    [Test]
    procedure C_S5_ED_6()
    begin
        Go(5, 'E.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_7()
    begin
        Go(5, 'E.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_8()
    begin
        Go(5, 'E.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_9()
    begin
        Go(5, 'E.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S5_ED_10()
    begin
        Go(5, 'E.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S5_ED_11()
    begin
        Go(5, 'E.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_ED_12()
    begin
        Go(5, 'E.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S5_ED_13()
    begin
        Go(5, 'E.D', 13, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4' +
            '/b4;');
    end;

    [Test]
    procedure C_S5_ED_14()
    begin
        Go(5, 'E.D', 14, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_1()
    begin
        Go(5, 'T.D', 1, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/' +
            'b4;');
    end;

    [Test]
    procedure C_S5_TD_2()
    begin
        Go(5, 'T.D', 2, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_3()
    begin
        Go(5, 'T.D', 3, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_4()
    begin
        Go(5, 'T.D', 4, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_5()
    begin
        Go(5, 'T.D', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/a2/b2;' +
            'E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3 r=K3/');
    end;

    [Test]
    procedure C_S5_TD_6()
    begin
        Go(5, 'T.D', 6, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_7()
    begin
        Go(5, 'T.D', 7, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_8()
    begin
        Go(5, 'T.D', 8, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_9()
    begin
        Go(5, 'T.D', 9, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/' +
            'b4;');
    end;

    [Test]
    procedure C_S5_TD_10()
    begin
        Go(5, 'T.D', 10, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/' +
            'b4;');
    end;

    [Test]
    procedure C_S5_TD_11()
    begin
        Go(5, 'T.D', 11, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_TD_12()
    begin
        Go(5, 'T.D', 12, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/' +
            'b4;');
    end;

    [Test]
    procedure C_S5_TD_13()
    begin
        Go(5, 'T.D', 13, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/' +
            'b4;');
    end;

    [Test]
    procedure C_S5_TD_14()
    begin
        Go(5, 'T.D', 14, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S5_none_0()
    begin
        Go(5, '', 0, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/' +
            'a4/b4;');
    end;

    [Test]
    procedure C_S6_EAD_1()
    begin
        Go(6, 'E.AD', 1, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/' +
            'a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD');
    end;

    [Test]
    procedure C_S6_EAD_2()
    begin
        Go(6, 'E.AD', 2, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_3()
    begin
        Go(6, 'E.AD', 3, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_4()
    begin
        Go(6, 'E.AD', 4, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EAD_5()
    begin
        Go(6, 'E.AD', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2' +
            ' r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3');
    end;

    [Test]
    procedure C_S6_EAD_6()
    begin
        Go(6, 'E.AD', 6, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_7()
    begin
        Go(6, 'E.AD', 7, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_8()
    begin
        Go(6, 'E.AD', 8, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_9()
    begin
        Go(6, 'E.AD', 9, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/' +
            'a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD');
    end;

    [Test]
    procedure C_S6_EAD_10()
    begin
        Go(6, 'E.AD', 10, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/' +
            'a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD');
    end;

    [Test]
    procedure C_S6_EAD_11()
    begin
        Go(6, 'E.AD', 11, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EAD_12()
    begin
        Go(6, 'E.AD', 12, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/' +
            'a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD');
    end;

    [Test]
    procedure C_S6_EAD_13()
    begin
        Go(6, 'E.AD', 13, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S6_EAD_14()
    begin
        Go(6, 'E.AD', 14, false, false,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/' +
            'a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S6_EBD_1()
    begin
        Go(6, 'E.BD', 1, false, true,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EBD_2()
    begin
        Go(6, 'E.BD', 2, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_3()
    begin
        Go(6, 'E.BD', 3, false, true,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_4()
    begin
        Go(6, 'E.BD', 4, false, true,
            'Yes|||E.BD x=K1// r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/a2/b' +
            '2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3 r=K');
    end;

    [Test]
    procedure C_S6_EBD_5()
    begin
        Go(6, 'E.BD', 5, false, true,
            'Yes|||E.BD x=// r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/a2/b2;E.BD x' +
            '=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3 r=K3/a3/b3;');
    end;

    [Test]
    procedure C_S6_EBD_6()
    begin
        Go(6, 'E.BD', 6, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_7()
    begin
        Go(6, 'E.BD', 7, false, true,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_8()
    begin
        Go(6, 'E.BD', 8, false, true,
            'Yes|||E.BD x=K4/a4/b4 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_9()
    begin
        Go(6, 'E.BD', 9, false, true,
            'Yes|||E.BD x=K1/a1/V r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EBD_10()
    begin
        Go(6, 'E.BD', 10, false, true,
            'Yes|||E.BD x=K1/a1/P r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EBD_11()
    begin
        Go(6, 'E.BD', 11, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_EBD_12()
    begin
        Go(6, 'E.BD', 12, false, true,
            'Yes|||E.BD x=K1/a1/T r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EBD_13()
    begin
        Go(6, 'E.BD', 13, false, true,
            'Yes|||E.BD x=K1/a1/M r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/' +
            'b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=');
    end;

    [Test]
    procedure C_S6_EBD_14()
    begin
        Go(6, 'E.BD', 14, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_1()
    begin
        Go(6, 'E.D', 1, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a' +
            '2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD ');
    end;

    [Test]
    procedure C_S6_ED_2()
    begin
        Go(6, 'E.D', 2, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_3()
    begin
        Go(6, 'E.D', 3, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_4()
    begin
        Go(6, 'E.D', 4, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r' +
            '=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a');
    end;

    [Test]
    procedure C_S6_ED_5()
    begin
        Go(6, 'E.D', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/' +
            'a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3');
    end;

    [Test]
    procedure C_S6_ED_6()
    begin
        Go(6, 'E.D', 6, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_7()
    begin
        Go(6, 'E.D', 7, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_8()
    begin
        Go(6, 'E.D', 8, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_9()
    begin
        Go(6, 'E.D', 9, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a' +
            '2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD ');
    end;

    [Test]
    procedure C_S6_ED_10()
    begin
        Go(6, 'E.D', 10, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a' +
            '2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD ');
    end;

    [Test]
    procedure C_S6_ED_11()
    begin
        Go(6, 'E.D', 11, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_ED_12()
    begin
        Go(6, 'E.D', 12, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a' +
            '2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD ');
    end;

    [Test]
    procedure C_S6_ED_13()
    begin
        Go(6, 'E.D', 13, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a' +
            '2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD ');
    end;

    [Test]
    procedure C_S6_ED_14()
    begin
        Go(6, 'E.D', 14, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_1()
    begin
        Go(6, 'T.D', 1, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2' +
            '/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x');
    end;

    [Test]
    procedure C_S6_TD_2()
    begin
        Go(6, 'T.D', 2, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_3()
    begin
        Go(6, 'T.D', 3, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_4()
    begin
        Go(6, 'T.D', 4, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1// r=K1/a1/b1;E.D x=K1// r=K1/a1/b1;E.AD x=K1// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/' +
            'a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3');
    end;

    [Test]
    procedure C_S6_TD_5()
    begin
        Go(6, 'T.D', 5, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=// r=K1/a1/b1;E.D x=// r=K1/a1/b1;E.AD x=// r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2/b2 r=K2/a2/b2;' +
            'E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x=K3/a3/b3 r=K3/');
    end;

    [Test]
    procedure C_S6_TD_6()
    begin
        Go(6, 'T.D', 6, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_7()
    begin
        Go(6, 'T.D', 7, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_8()
    begin
        Go(6, 'T.D', 8, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K4/a4/b4 r=K1/a1/b1;E.D x=K4/a4/b4 r=K1/a1/b1;E.AD x=K4/a4/b4 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_9()
    begin
        Go(6, 'T.D', 9, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/V r=K1/a1/b1;E.D x=K1/a1/V r=K1/a1/b1;E.AD x=K1/a1/V r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2' +
            '/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x');
    end;

    [Test]
    procedure C_S6_TD_10()
    begin
        Go(6, 'T.D', 10, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/P r=K1/a1/b1;E.D x=K1/a1/P r=K1/a1/b1;E.AD x=K1/a1/P r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2' +
            '/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x');
    end;

    [Test]
    procedure C_S6_TD_11()
    begin
        Go(6, 'T.D', 11, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_TD_12()
    begin
        Go(6, 'T.D', 12, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/T r=K1/a1/b1;E.D x=K1/a1/T r=K1/a1/b1;E.AD x=K1/a1/T r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2' +
            '/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x');
    end;

    [Test]
    procedure C_S6_TD_13()
    begin
        Go(6, 'T.D', 13, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/M r=K1/a1/b1;E.D x=K1/a1/M r=K1/a1/b1;E.AD x=K1/a1/M r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2/a2' +
            '/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.AD x');
    end;

    [Test]
    procedure C_S6_TD_14()
    begin
        Go(6, 'T.D', 14, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S6_none_0()
    begin
        Go(6, '', 0, false, true,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;E.BD x=K2/a2/b2 r=K2/a2/b2;T.D x=K2/a2/b2 r=K2/a2/b2;E.D x=K2/a2/b2 r=K2/a2/b2;E.AD x=K2' +
            '/a2/b2 r=K2/a2/b2;E.BD x=K3/a3/b3 r=K3/a3/b3;T.D x=K3/a3/b3 r=K3/a3/b3;E.D x=K3/a3/b3 r=K3/a3/b3;E.A');
    end;

    [Test]
    procedure C_S7_none_0()
    begin
        Go(7, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S8_none_0()
    begin
        Go(8, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S9_none_0()
    begin
        Go(9, '', 0, false, false,
            'No|InconsistentRead|The field ''A'' on table ''P Row'' has changed in the database between initial and JIT load. The fields causing the JIT load|E.BD x=K1/a1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a' +
            '4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S9_none_0_R()
    begin
        Go(9, '', 0, true, false,
            'No|InconsistentRead|The field ''A'' on table ''P Row'' has changed in the database between initial and JIT load. The fields causing the JIT load|E.BD;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;' +
            '|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S10_none_0()
    begin
        Go(10, '', 0, false, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD x=K1/a1/ob r=K1/a1/ob;T.D x=K1/a1/ob r=K1/a1/ob;E.D x=' +
            'K1/a1/ob r=K1/a1/ob;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S10_none_0_R()
    begin
        Go(10, '', 0, true, true,
            'No|DB:RecordChanged|The changes to the P Row record cannot be saved because some information on the page is not up-to-date. Close the page, |E.BD r=K1/a1/ob x=K1/a1/ob;T.D r=K1/a1/ob x=K1/a1/ob;E.D r=' +
            'K1/a1/ob x=K1/a1/ob;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K');
    end;

    [Test]
    procedure C_S11_none_0()
    begin
        Go(11, '', 0, false, false,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S11_none_0_R()
    begin
        Go(11, '', 0, true, false,
            'Yes|||E.BD r=K1/a1/b1 x=K1/a1/b1;T.D r=K1/a1/b1 x=K1/a1/b1;E.D r=K1/a1/b1 x=K1/a1/b1;E.AD r=K1/a1/b1 x=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S12_none_0()
    begin
        Go(12, '', 0, false, false,
            'Yes|||E.BD x=K1/NA/b1 r=K1/NA/b1;T.D x=K1/NA/b1 r=K1/NA/b1;E.D x=K1/NA/b1 r=K1/NA/b1;E.AD x=K1/NA/b1 r=K1/NA/b1;ret r=K1/NA/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S12_none_0_R()
    begin
        Go(12, '', 0, true, false,
            'Yes|||E.BD r=K1/NA/b1 x=K1/NA/b1;T.D r=K1/NA/b1 x=K1/NA/b1;E.D r=K1/NA/b1 x=K1/NA/b1;E.AD r=K1/NA/b1 x=K1/NA/b1;ret r=K1/NA/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/' +
            'b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S13_none_0()
    begin
        Go(13, '', 0, false, false,
            'No|DB:RecordChanged|Sorry, we just updated this page. Reopen it, and try again.|E.BD x=K2// r=K2//;T.D x=K2// r=K2//;E.D x=K2// r=K2//;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S14_none_0()
    begin
        Go(14, '', 0, false, false,
            'No|DB:RecordChanged|Sorry, we just updated this page. Reopen it, and try again.|E.BD x=K2/a1/b1 r=K2/a1/b1;T.D x=K2/a1/b1 r=K2/a1/b1;E.D x=K2/a1/b1 r=K2/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3' +
            ';K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S15_none_0()
    begin
        Go(15, '', 0, false, false,
            'Yes|||E.BD x=K1// r=K1//;T.D x=K1// r=K1//;E.D x=K1// r=K1//;E.AD x=K1// r=K1//;ret r=K1//;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S16_none_0()
    begin
        Go(16, '', 0, false, false,
            'Yes|||E.BD x=K2// r=K2//;T.D x=K2// r=K2//;E.D x=K2// r=K2//;E.AD x=K2// r=K2//;ret r=K2//;|rows K1/a1/b1/c1;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S17_none_0()
    begin
        Go(17, '', 0, false, false,
            'No|DB:RecordChanged|Sorry, we just updated this page. Reopen it, and try again.||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S18_none_0()
    begin
        Go(18, '', 0, false, false,
            'No|DB:RecordChanged|Sorry, we just updated this page. Reopen it, and try again.||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S19_none_0()
    begin
        Go(19, '', 0, false, false,
            'No|DB:RecordChanged|Sorry, we just updated this page. Reopen it, and try again.|E.BD x=K2// r=K2//;T.D x=K2// r=K2//;E.D x=K2// r=K2//;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a' +
            '1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S20_none_0()
    begin
        Go(20, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S21_none_0()
    begin
        Go(21, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S22_none_0()
    begin
        Go(22, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S23_none_0()
    begin
        Go(23, '', 0, false, false,
            'Yes|||ret r=K4/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S24_none_0()
    begin
        Go(24, '', 0, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S25_none_0()
    begin
        Go(25, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S26_none_0()
    begin
        Go(26, '', 0, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S27_none_0()
    begin
        Go(27, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S28_none_0()
    begin
        Go(28, '', 0, false, false,
            'Yes|||ret r=K9/a1/ob;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S29_none_0()
    begin
        Go(29, '', 0, false, false,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain ' +
            'K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S30_none_0()
    begin
        Go(30, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;K9/a1/b1/c1;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S31_none_0()
    begin
        Go(31, '', 0, false, false,
            'Yes|||ret r=K1/a1/ob;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S32_none_0()
    begin
        Go(32, '', 0, false, false,
            'No|InconsistentRead|The field ''A'' on table ''P Row'' has changed in the database between initial and JIT load. The fields causing the JIT load||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plai' +
            'n K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S33_none_0()
    begin
        Go(33, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S34_none_0()
    begin
        Go(34, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S40_none_0()
    begin
        Go(40, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S41_none_0()
    begin
        Go(41, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S42_none_0()
    begin
        Go(42, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S43_none_0()
    begin
        Go(43, '', 0, false, false,
            'Yes|||ret r=K4/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S44_none_0()
    begin
        Go(44, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S45_none_0()
    begin
        Go(45, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S46_none_0()
    begin
        Go(46, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S47_none_0()
    begin
        Go(47, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S48_none_0()
    begin
        Go(48, '', 0, false, false,
            'Yes|||ret r=K9/a1/ob;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S49_none_0()
    begin
        Go(49, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S50_none_0()
    begin
        Go(50, '', 0, false, false,
            'Yes|||ret r=K9/a1/b1;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;K9/a1/b1;');
    end;

    [Test]
    procedure C_S51_none_0()
    begin
        Go(51, '', 0, false, false,
            'Yes|||ret r=K1/a1/ob;|rows K1/a1/ob/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K1/a1/ob;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S52_none_0()
    begin
        Go(52, '', 0, false, false,
            'No|InconsistentRead|The field ''A'' on table ''P Plain'' has changed in the database between initial and JIT load. The fields causing the JIT lo||rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plai' +
            'n K1/a1/b1;K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S53_none_0()
    begin
        Go(53, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;

    [Test]
    procedure C_S54_none_0()
    begin
        Go(54, '', 0, false, false,
            'Yes|||ret r=K1/a1/b1;|rows K1/a1/b1/c1;K2/a2/b2/c2;K3/a3/b3/c3;K4/a4/b4/c4;|plain K2/a2/b2;K3/a3/b3;K4/a4/b4;');
    end;
}

codeunit 50106 "P Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Setup: Integer; Ins: Boolean; Site: Text; Act: Integer; Bc: Text)
    var
        T: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Worker: Codeunit "P Worker";
        Ok: Boolean;
        Out: Text;
    begin
        T.DeleteAll(false);
        T.K := 'K1';
        T.A := 'a1';
        T.B := 'b1';
        T.Insert(false);
        T.K := 'K2';
        T.A := 'a2';
        T.B := 'b2';
        T.Insert(false);
        Log.Reset();
        Mode.Arm(Setup, Ins, Site, Act);
        Commit();
        ClearLastError();
        Ok := Worker.Run();
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 150) + '|' + Log.All() + '|rows ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + '/' + T.A + '/' + T.B + ';';
            until T.Next() = 0;
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
    end;

    [Test]
    procedure C_S1D_none_0()
    begin
        Go(1, false, '', 0,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1I_none_0()
    begin
        Go(1, true, '', 0,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1D_EBD_1()
    begin
        Go(1, false, 'E.BD', 1,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_2()
    begin
        Go(1, false, 'E.BD', 2,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_3()
    begin
        Go(1, false, 'E.BD', 3,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_4()
    begin
        Go(1, false, 'E.BD', 4,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_5()
    begin
        Go(1, false, 'E.BD', 5,
            'Yes|||E.BD x=K1/a1/W r=K1/a1/W;T.D x=K1/a1/W r=K1/a1/W;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_6()
    begin
        Go(1, false, 'E.BD', 6,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_1()
    begin
        Go(1, false, 'T.D', 1,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_2()
    begin
        Go(1, false, 'T.D', 2,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_3()
    begin
        Go(1, false, 'T.D', 3,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_4()
    begin
        Go(1, false, 'T.D', 4,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_5()
    begin
        Go(1, false, 'T.D', 5,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/W r=K1/a1/W;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_6()
    begin
        Go(1, false, 'T.D', 6,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1I_EBI_1()
    begin
        Go(1, true, 'E.BI', 1,
            'Yes|||E.BI x=K9/a1/Z r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_EBI_3()
    begin
        Go(1, true, 'E.BI', 3,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_EBI_6()
    begin
        Go(1, true, 'E.BI', 6,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_TI_1()
    begin
        Go(1, true, 'T.I', 1,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_TI_3()
    begin
        Go(1, true, 'T.I', 3,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_TI_6()
    begin
        Go(1, true, 'T.I', 6,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1D_EBD_7()
    begin
        Go(1, false, 'E.BD', 7,
            'Yes|||E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.BD x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_EBD_8()
    begin
        Go(1, false, 'E.BD', 8,
            'Yes|||E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.BD x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_7()
    begin
        Go(1, false, 'T.D', 7,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_TD_8()
    begin
        Go(1, false, 'T.D', 8,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_7()
    begin
        Go(1, false, 'E.D', 7,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_8()
    begin
        Go(1, false, 'E.D', 8,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_EBD_7()
    begin
        Go(2, false, 'E.BD', 7,
            'Yes|||E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.BD x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_EBD_8()
    begin
        Go(2, false, 'E.BD', 8,
            'Yes|||E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.BD x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_TD_7()
    begin
        Go(2, false, 'T.D', 7,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_TD_8()
    begin
        Go(2, false, 'T.D', 8,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;T.D x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_7()
    begin
        Go(2, false, 'E.D', 7,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_8()
    begin
        Go(2, false, 'E.D', 8,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.BR x=K1/a1/b1 r=KN/a1/b1;T.R x=K1/a1/b1 r=KN/a1/b1;E.R x=K1/a1/b1 r=KN/a1/b1;E.AR x=K1/a1/b1 r=KN/a1/b1;E.D x=K1/a1/b1 r=KN/a1/b1;E.AD x=K1' +
            '/a1/b1 r=KN/a1/b1;ret r=KN/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S4I_EI_9()
    begin
        Go(4, true, 'E.I', 9,
            'No|DB:RecordExists|The record in table P Row already exists. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;N ok;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret' +
            ' r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S4I_EI_10()
    begin
        Go(4, true, 'E.I', 10,
            'No|DB:RecordExists|The record in table P Row already exists. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;N ok;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret' +
            ' r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S4I_EI_13()
    begin
        Go(4, true, 'E.I', 13,
            'No|DB:RecordExists|The record in table P Row already exists. Identification fields and values: K=''K9''|E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;N ok;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret' +
            ' r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S1I_EI_9()
    begin
        Go(1, true, 'E.I', 9,
            'No|DB:RecordExists|The record in table P Row already exists. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;N ok;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b' +
            '1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S3I_EI_9()
    begin
        Go(3, true, 'E.I', 9,
            'No|DB:RecordExists|The record in table P Row already exists. Identification fields and values: K=''K9''|E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;N ok;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b' +
            '1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_11()
    begin
        Go(2, false, 'E.D', 11,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;N ok;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows ');
    end;

    [Test]
    procedure C_S2D_ED_12()
    begin
        Go(2, false, 'E.D', 12,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;N ok;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows ');
    end;

    [Test]
    procedure C_S2D_ED_14()
    begin
        Go(2, false, 'E.D', 14,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;N ok;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_14()
    begin
        Go(1, false, 'E.D', 14,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;N ok;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S3D_ED_14()
    begin
        Go(3, false, 'E.D', 14,
            'No|DB:RecordNotFound|The P Row does not exist. Identification fields and values: K=''K1''|E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;N ok;E.D x=K1/a1/b1 r=K1/a1/b1;|rows K1/a1/b1;K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_1()
    begin
        Go(1, false, 'E.D', 1,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_2()
    begin
        Go(1, false, 'E.D', 2,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1D_ED_5()
    begin
        Go(1, false, 'E.D', 5,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S1I_EBI_5()
    begin
        Go(1, true, 'E.BI', 5,
            'Yes|||E.BI x=K9/a1/W r=K9/a1/W;T.I x=K9/a1/W r=K9/a1/W;E.I x=K9/a1/W r=K9/a1/W;E.AI x=K9/a1/W r=K9/a1/W;ret r=K9/a1/W;|rows K1/a1/b1;K2/a2/b2;K9/a1/W;');
    end;

    [Test]
    procedure C_S1I_EI_1()
    begin
        Go(1, true, 'E.I', 1,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S1I_EI_5()
    begin
        Go(1, true, 'E.I', 5,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/W r=K9/a1/W;E.AI x=K9/a1/W r=K9/a1/W;ret r=K9/a1/W;|rows K1/a1/b1;K2/a2/b2;K9/a1/W;');
    end;

    [Test]
    procedure C_S1I_TI_5()
    begin
        Go(1, true, 'T.I', 5,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/W r=K9/a1/W;E.I x=K9/a1/W r=K9/a1/W;E.AI x=K9/a1/W r=K9/a1/W;ret r=K9/a1/W;|rows K1/a1/b1;K2/a2/b2;K9/a1/W;');
    end;

    [Test]
    procedure C_S2D_EBD_2()
    begin
        Go(2, false, 'E.BD', 2,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_EBD_3()
    begin
        Go(2, false, 'E.BD', 3,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_EBD_5()
    begin
        Go(2, false, 'E.BD', 5,
            'Yes|||E.BD x=K1/a1/W r=K1/a1/W;T.D x=K1/a1/W r=K1/a1/W;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_2()
    begin
        Go(2, false, 'E.D', 2,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_3()
    begin
        Go(2, false, 'E.D', 3,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_ED_5()
    begin
        Go(2, false, 'E.D', 5,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_none_0()
    begin
        Go(2, false, '', 0,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_TD_2()
    begin
        Go(2, false, 'T.D', 2,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_TD_3()
    begin
        Go(2, false, 'T.D', 3,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/b1 r=K1/a1/b1;E.D x=K1/a1/b1 r=K1/a1/b1;E.AD x=K1/a1/b1 r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2D_TD_5()
    begin
        Go(2, false, 'T.D', 5,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/W r=K1/a1/W;E.D x=K1/a1/W r=K1/a1/W;E.AD x=K1/a1/W r=K1/a1/W;ret r=K1/a1/W;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S2I_EBI_2()
    begin
        Go(2, true, 'E.BI', 2,
            'Yes|||E.BI x=K9/a1/Z r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S2I_EBI_5()
    begin
        Go(2, true, 'E.BI', 5,
            'Yes|||E.BI x=K9/a1/W r=K9/a1/W;T.I x=K9/a1/W r=K9/a1/W;E.I x=K9/a1/W r=K9/a1/W;E.AI x=K9/a1/W r=K9/a1/W;ret r=K9/a1/W;|rows K1/a1/b1;K2/a2/b2;K9/a1/W;');
    end;

    [Test]
    procedure C_S2I_none_0()
    begin
        Go(2, true, '', 0,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/b1 r=K9/a1/b1;E.I x=K9/a1/b1 r=K9/a1/b1;E.AI x=K9/a1/b1 r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S2I_TI_2()
    begin
        Go(2, true, 'T.I', 2,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/Z r=K9/a1/b1;E.I x=K9/a1/Z r=K9/a1/b1;E.AI x=K9/a1/Z r=K9/a1/b1;ret r=K9/a1/b1;|rows K1/a1/b1;K2/a2/b2;K9/a1/b1;');
    end;

    [Test]
    procedure C_S2I_TI_5()
    begin
        Go(2, true, 'T.I', 5,
            'Yes|||E.BI x=K9/a1/b1 r=K9/a1/b1;T.I x=K9/a1/W r=K9/a1/W;E.I x=K9/a1/W r=K9/a1/W;E.AI x=K9/a1/W r=K9/a1/W;ret r=K9/a1/W;|rows K1/a1/b1;K2/a2/b2;K9/a1/W;');
    end;

    [Test]
    procedure C_S3D_EBD_2()
    begin
        Go(3, false, 'E.BD', 2,
            'Yes|||E.BD x=K1/a1/Z r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S3D_TD_2()
    begin
        Go(3, false, 'T.D', 2,
            'Yes|||E.BD x=K1/a1/b1 r=K1/a1/b1;T.D x=K1/a1/Z r=K1/a1/b1;E.D x=K1/a1/Z r=K1/a1/b1;E.AD x=K1/a1/Z r=K1/a1/b1;ret r=K1/a1/b1;|rows K2/a2/b2;');
    end;

    [Test]
    procedure C_S4I_EBI_2()
    begin
        Go(4, true, 'E.BI', 2,
            'Yes|||E.BI x=K9/a9/Z r=K9/a9/;T.I x=K9/a9/Z r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_EBI_3()
    begin
        Go(4, true, 'E.BI', 3,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_EBI_5()
    begin
        Go(4, true, 'E.BI', 5,
            'Yes|||E.BI x=K9/a9/W r=K9/a9/W;T.I x=K9/a9/W r=K9/a9/W;E.I x=K9/a9/W r=K9/a9/W;E.AI x=K9/a9/W r=K9/a9/W;ret r=K9/a9/W;|rows K1/a1/b1;K2/a2/b2;K9/a9/W;');
    end;

    [Test]
    procedure C_S4I_EI_2()
    begin
        Go(4, true, 'E.I', 2,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_EI_3()
    begin
        Go(4, true, 'E.I', 3,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_EI_5()
    begin
        Go(4, true, 'E.I', 5,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/W r=K9/a9/W;E.AI x=K9/a9/W r=K9/a9/W;ret r=K9/a9/W;|rows K1/a1/b1;K2/a2/b2;K9/a9/W;');
    end;

    [Test]
    procedure C_S4I_none_0()
    begin
        Go(4, true, '', 0,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_TI_2()
    begin
        Go(4, true, 'T.I', 2,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/Z r=K9/a9/;E.I x=K9/a9/Z r=K9/a9/;E.AI x=K9/a9/Z r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_TI_3()
    begin
        Go(4, true, 'T.I', 3,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/ r=K9/a9/;E.I x=K9/a9/ r=K9/a9/;E.AI x=K9/a9/ r=K9/a9/;ret r=K9/a9/;|rows K1/a1/b1;K2/a2/b2;K9/a9/;');
    end;

    [Test]
    procedure C_S4I_TI_5()
    begin
        Go(4, true, 'T.I', 5,
            'Yes|||E.BI x=K9/a9/ r=K9/a9/;T.I x=K9/a9/W r=K9/a9/W;E.I x=K9/a9/W r=K9/a9/W;E.AI x=K9/a9/W r=K9/a9/W;ret r=K9/a9/W;|rows K1/a1/b1;K2/a2/b2;K9/a9/W;');
    end;
}

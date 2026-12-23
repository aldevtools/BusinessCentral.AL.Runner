// al-runner PR 11106 review round 4: `xRec.Modify(true)` in the Insert(true) triggers and the late delete triggers of
// a table extension, `Clear` of xRec by a procedure of the table, and the asserterror gate on a table with only a
// primary key.
codeunit 50116 "X Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Go(Setup: Integer; Site: Text; Act: Integer; Bc: Text)
    var
        T: Record "X Row";
        P: Record "X Pk";
        Mode: Codeunit "X Mode";
        Ok: Boolean;
        Out: Text;
        I: Integer;
    begin
        T.DeleteAll(false);
        P.DeleteAll(false);
        for I := 1 to 4 do begin
            T.K := 'K' + Format(I);
            T.A := 'a1';
            T.B := 'b' + Format(I);
            T.Insert(false);
        end;
        P.K := 'K1';
        P.Insert(false);
        Mode.Arm(Setup, Site, Act);
        Commit();
        ClearLastError();
        if Setup = 2 then
            Ok := Rows()
        else
            Ok := Codeunit.Run(Codeunit::"X Worker");
        Out := Format(Ok) + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 70) + '|' + Mode.All() + '|db ';
        T.Reset();
        if T.FindSet() then
            repeat
                Out += T.K + '/' + T.B + ';';
            until T.Next() = 0;
        // Bc is BC's answer on the 28 series, minor 5.
        if Out <> Bc then
            Error('BC: %1 HERE: %2', Bc, Out);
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

    [Test]
    procedure N_S4_EBI_7()
    begin
        Go(4, 'E.BI', 7, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K9''|[E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M]|db K1/b1;K2/b2;K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S4_EBI_14()
    begin
        Go(4, 'E.BI', 14, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K9''|[E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M]|db K1/b1;K2/b2;K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S4_EBI_15()
    begin
        Go(4, 'E.BI', 15, 'Yes|||[E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.BI x=K4/a1/M r=K9/a9/b9][E.I x=K4/a1/M r=K9/a9/b9][E.AI x=K4/a1/M r=K9/a9/b9]|db K1/b1;K2/b2;K3/b3;K4/M;K9/b9;');
    end;

    [Test]
    procedure N_S4_EI_7()
    begin
        Go(4, 'E.I', 7, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K9''|[E.BI x=K9/a9/b9 r=K9/a9/b9][E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M]|db K1/b1;K2/b2;K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S4_EI_14()
    begin
        Go(4, 'E.I', 14, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K9''|[E.BI x=K9/a9/b9 r=K9/a9/b9][E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M]|db K1/b1;K2/b2;K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S4_EI_15()
    begin
        Go(4, 'E.I', 15, 'Yes|||[E.BI x=K9/a9/b9 r=K9/a9/b9][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.I x=K4/a1/M r=K9/a9/b9][E.AI x=K4/a1/M r=K9/a9/b9]|db K1/b1;K2/b2;K3/b3;K4/M;K9/b9;');
    end;

    [Test]
    procedure N_S4_EAI_7()
    begin
        Go(4, 'E.AI', 7, 'Yes|||[E.BI x=K9/a9/b9 r=K9/a9/b9][E.I x=K9/a9/b9 r=K9/a9/b9][E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M][E.AI x=K9/a9/M r=K9/a9/b9]|db K1/b1;K2/b2;K3/b3;K4/b4;K9/M;');
    end;

    [Test]
    procedure N_S4_EAI_14()
    begin
        Go(4, 'E.AI', 14, 'Yes|||[E.BI x=K9/a9/b9 r=K9/a9/b9][E.I x=K9/a9/b9 r=K9/a9/b9][E.BM x=K9/a9/M r=K9/a9/M][T.M x=K9/a9/M r=K9/a9/M][E.AI x=K9/a9/M r=K9/a9/b9]|db K1/b1;K2/b2;K3/b3;K4/b4;K9/M;');
    end;

    [Test]
    procedure N_S4_EAI_15()
    begin
        Go(4, 'E.AI', 15, 'Yes|||[E.BI x=K9/a9/b9 r=K9/a9/b9][E.I x=K9/a9/b9 r=K9/a9/b9][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.AI x=K4/a1/M r=K9/a9/b9]|db K1/b1;K2/b2;K3/b3;K4/M;K9/b9;');
    end;

    [Test]
    procedure N_S1_ED_7()
    begin
        Go(1, 'E.D', 7, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4' +
            '/b4;');
    end;

    [Test]
    procedure N_S1_ED_14()
    begin
        Go(1, 'E.D', 14, 'No|DB:RecordChanged|The changes to the X Row record cannot be saved because some informati|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.D x=K1/a1/M r=K1/a1/b1]|db K1/b1;K2/b2;K3/b3;K4' +
            '/b4;');
    end;

    [Test]
    procedure N_S1_ED_15()
    begin
        Go(1, 'E.D', 15, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.D x=K4/a1/M r=K1/a1/b1][E.AD x=K4/a1/M r=K1/a1/b1]|db K2/b2;K3/b3;K4/M;');
    end;

    [Test]
    procedure N_S1_EAD_7()
    begin
        Go(1, 'E.AD', 7, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M]|db K1/b1;K2/b2;K3/b3;K4' +
            '/b4;');
    end;

    [Test]
    procedure N_S1_EAD_14()
    begin
        Go(1, 'E.AD', 14, 'No|DB:RecordNotFound|The X Row does not exist. Identification fields and values: K=''K1''|[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M]|db K1/b1;K2/b2;K3/b3;K4' +
            '/b4;');
    end;

    [Test]
    procedure N_S1_EAD_15()
    begin
        Go(1, 'E.AD', 15, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.AD x=K4/a1/M r=K1/a1/b1]|db K2/b2;K3/b3;K4/M;');
    end;

    [Test]
    procedure N_S2_ED_7()
    begin
        Go(2, 'E.D', 7, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K1/a1/M r=K1/a1/M][T.M x=K1/a1/M r=K1/a1/M][E.D x=K1/a1/M r=K1/a1/b1][E.AD x=K1/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2' +
            '] f=K: K1..K2|db K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S2_ED_15()
    begin
        Go(2, 'E.D', 15, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.D x=K4/a1/M r=K1/a1/b1][E.AD x=K4/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2' +
            '] f=K: K1..K2|db K3/b3;K4/M;');
    end;

    [Test]
    procedure N_S2_EAD_7()
    begin
        Go(2, 'E.AD', 7, 'RAW The X Row does not exist. Identification fields and values: K=''K1''');
    end;

    [Test]
    procedure N_S2_EAD_15()
    begin
        Go(2, 'E.AD', 15, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.BM x=K4/a1/M r=K4/a1/M][T.M x=K4/a1/M r=K4/a1/M][E.AD x=K4/a1/M r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b' +
            '2] f=K: K1..K2|db K3/b3;K4/M;');
    end;

    [Test]
    procedure N_S1_EAD_16()
    begin
        Go(1, 'E.AD', 16, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=// r=K1/a1/b1]|db K2/b2;K3/b3;K4/b4;');
    end;

    [Test]
    procedure N_S2_EBD_16()
    begin
        Go(2, 'E.BD', 16, 'Yes|||[E.BD x=// r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD x=K3/' +
            'a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db ');
    end;

    [Test]
    procedure N_S2_ED_16()
    begin
        Go(2, 'E.D', 16, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=// r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3][E.AD' +
            ' x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db ');
    end;

    [Test]
    procedure N_S2_EAD_16()
    begin
        Go(2, 'E.AD', 16, 'Yes|||[E.BD x=K1/a1/b1 r=K1/a1/b1][E.D x=K1/a1/b1 r=K1/a1/b1][E.AD x=// r=K1/a1/b1][E.BD x=K2/a1/b2 r=K2/a1/b2][E.D x=K2/a1/b2 r=K2/a1/b2][E.AD x=K2/a1/b2 r=K2/a1/b2][E.BD x=K3/a1/b3 r=K3/a1/b3][E.D x=K3/a1/b3 r=K3/a1/b3' +
            '][E.AD x=K3/a1/b3 r=K3/a1/b3][E.BD x=K4/a1/b4 r=K4/a1/b4][E.D x=K4/a1/b4 r=K4/a1/b4][E.AD x=K4/a1/b4 r=K4/a1/b4] f=K: K1..K2|db ');
    end;

    [Test]
    procedure PkAssert()
    begin
        Go(5, '', 0, 'No|AssertError|An error was expected inside an ASSERTERROR statement.||db K1/b1;K2/b2;K3/b3;K4/b4;');
    end;
}

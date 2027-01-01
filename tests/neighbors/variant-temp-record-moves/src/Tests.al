codeunit 50106 "P Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "P Holder";
        S: Codeunit "P Single";
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";

    [Test]
    procedure H00() begin Error(H.Move(0)); end;
    [Test]
    procedure H01() begin Error(H.Move(1)); end;
    [Test]
    procedure H02() begin Error(H.Move(2)); end;
    [Test]
    procedure H03() begin Error(H.Move(3)); end;
    [Test]
    procedure H04() begin Error(H.Move(4)); end;
    [Test]
    procedure H05() begin Error(H.Move(5)); end;
    [Test]
    procedure H06() begin Error(H.Move(6)); end;
    [Test]
    procedure H07() begin Error(H.Move(7)); end;
    [Test]
    procedure H08() begin Error(H.Move(8)); end;
    [Test]
    procedure H09() begin Error(H.Move(9)); end;
    [Test]
    procedure H10() begin Error(H.Move(10)); end;
    [Test]
    procedure H11() begin Error(H.Move(11)); end;
    [Test]
    procedure H12() begin Error(H.Move(12)); end;
    [Test]
    procedure H13() begin Error(H.Move(13)); end;
    [Test]
    procedure H14() begin Error(H.Move(14)); end;
    [Test]
    procedure H15() begin Error(H.Move(15)); end;
    [Test]
    procedure H16() begin Error(H.Move(16)); end;
    [Test]
    procedure H17() begin Error(H.Move(17)); end;
    [Test]
    procedure H18() begin Error(H.Move(18)); end;
    [Test]
    procedure H19() begin Error(H.Move(19)); end;
    [Test]
    procedure H20() begin Error(H.Move(20)); end;
    [Test]
    procedure H21() begin Error(H.Move(21)); end;
    [Test]
    procedure H22() begin Error(H.Move(22)); end;
    [Test]
    procedure H23() begin Error(H.Move(23)); end;
    [Test]
    procedure H24() begin Error(H.Move(24)); end;
    [Test]
    procedure H25() begin Error(H.Move(25)); end;

    [Test]
    procedure S0() begin Error(S.Move(0)); end;
    [Test]
    procedure S1() begin Error(S.Move(1)); end;
    [Test]
    procedure S3() begin Error(S.Move(3)); end;
    [Test]
    procedure S7() begin Error(S.Move(7)); end;

    [Test]
    procedure P0() var P: Page "P Page"; begin Error(P.Move(0)); end;
    [Test]
    procedure P1() var P: Page "P Page"; begin Error(P.Move(1)); end;
    [Test]
    procedure P3() var P: Page "P Page"; begin Error(P.Move(3)); end;
    [Test]
    procedure P7() var P: Page "P Page"; begin Error(P.Move(7)); end;
    [Test]
    procedure PageResult()
    var
        P: Page "P Page";
        V: Variant;
    begin
        V := P.Build();
        Error(O.One(V));
    end;

    [Test]
    procedure R0() var R: Report "P Report"; begin Error(R.Move(0)); end;
    [Test]
    procedure R1() var R: Report "P Report"; begin Error(R.Move(1)); end;
    [Test]
    procedure R3() var R: Report "P Report"; begin Error(R.Move(3)); end;
    [Test]
    procedure R7() var R: Report "P Report"; begin Error(R.Move(7)); end;
    [Test]
    procedure RTrigger() var R: Report "P Report"; begin R.Run(); Error('not raised'); end;
    [Test]
    procedure ReportResult()
    var
        R: Report "P Report";
        V: Variant;
    begin
        V := R.Build();
        Error(O.One(V));
    end;

    [Test]
    procedure TableTrigger()
    var
        Tab: Record "P Holder Tab";
    begin
        Tab.Insert(true);
        Error('not raised');
    end;

    // The test codeunit itself as holder, for the forms its pinned cells do not have.
    [Test]
    procedure T_ResultWithParameter()
    var
        V: Variant;
    begin
        V := B.Build(3);
        Error(O.One(V));
    end;

    [Test]
    procedure T_GlobalAndArray()
    var
        V: Variant;
        A: array[2] of Variant;
    begin
        A[1] := B.Build(3);
        V := A[1];
        Error(O.Two(V, A[1]));
    end;
}

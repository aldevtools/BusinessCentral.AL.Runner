// The cells of corpus PR 2259 (at 902c51a2) next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer on a Date field that
// is in a key (al-runner issue 9264). A test Key_<Cell> has the name of the tests Write_<Cell>_... of that cell:
// - "FND More Keys": secondary keys (FvcIntegerIntoDateMoreKeyShapes.al, tables 79452 and 79459). Main and head serve them alike.
// - "FND More Primary Keys": primary keys (the same file, tables 79453 to 79458 and 79460 to 79462) and the KeyIndex and KeyRef
//   routes (FvcIntegerIntoPrimaryKeyDateRoutes.al:208-973). Main refuses them from BC 28, head serves them.
// - "FND Primary Key States": the current key and the record state, the Date field in the primary key and a secondary key (the
//   same file :1000-2749). Main refuses them from BC 28, head serves them.
// - "FND Other App Keys": keys another app declares (FvcIntegerIntoDateOtherAppKey.al:108-453), here deps/fnd-a and deps/fnd-b.
// The cells of corpus PR 2273 (at 46a8f720), each test with all twelve writes of its cell, or of its cell there and in 2259 together:
// - "FND PK Other Writes": the cells of 2259 again (FvcIntegerIntoPkDateOtherWrites.al:537-4944).
// - "FND PK Stored Rows": the Date alone in the primary key, on new and stored rows (FvcIntegerIntoPkDateStoredRows.al:257-7762). KeyIndex
//   and KeyRef have six of the twelve writes there, and the other six in corpus PR 2276 (FvcIntegerIntoPkDateKeyRouteWrites.al:261-4023).
// - "FND PK Key Properties": other clustered keys, sums, no property (FvcIntegerIntoPkDateKeyProperties.al:660-4749).
// "FND Keys Without Cell" has what no cell measured. Served_ (secondary keys) and Refused_ (a key shape of the primary key no cell
// has) are as on main. Steps_: a measured key shape with a write, a route, a current key or a record state no cell of the same
// shape has. These are no fact of the rule, so head serves them; main refuses them from BC 28.
table 50360 "FND More Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; N; Integer) { }
        field(3; M; Integer) { }
        field(4; K; Integer) { }
        field(5; L; Integer) { }
        field(6; Amount; Decimal) { }
        field(7; First4; Date) { }
        field(8; Second4; Date) { }
        field(9; Fourth4; Date) { }
        field(10; First5; Date) { }
        field(11; Third5; Date) { }
        field(12; Fifth5; Date) { }
        field(13; OffUnique; Date) { }
        field(14; OffSum; Date) { }
        field(15; OffPending; Date) { }
        field(16; NoSqlSum; Date) { }
        field(17; InclSum; Date) { }
        field(18; InclNoSql; Date) { }
        field(19; InclMulti; Date) { }
        field(20; Third4; Date) { }
        field(21; UniqIncl; Date) { }
        field(22; Sum3; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(FirstOfFour; First4, N, M, K) { }
        key(SecondOfFour; N, Second4, M, K) { }
        key(FourthOfFour; N, M, K, Fourth4) { }
        key(FirstOfFive; First5, N, M, K, L) { }
        key(ThirdOfFive; N, M, Third5, K, L) { }
        key(FifthOfFive; N, M, K, L, Fifth5) { }
        key(DisabledUnique; OffUnique) { Enabled = false; Unique = true; }
        key(DisabledSum; OffSum) { Enabled = false; SumIndexFields = Amount; }
        key(DisabledPending; OffPending) { Enabled = false; ObsoleteState = Pending; ObsoleteReason = 'test'; ObsoleteTag = '1.0'; }
        key(NoSqlIndexSum; NoSqlSum) { SumIndexFields = Amount; MaintainSqlIndex = false; }
        key(IncludedSum; InclSum) { IncludedFields = L; SumIndexFields = Amount; }
        key(IncludedNoSqlIndex; InclNoSql) { IncludedFields = L; MaintainSqlIndex = false; }
        key(IncludedSecondOfTwo; N, InclMulti) { IncludedFields = Amount; }
        key(ThirdOfFour; N, M, Third4, K) { }
        key(UniqueIncluded; UniqIncl) { Unique = true; IncludedFields = L; }
        key(SumThirdOfThree; N, M, Sum3) { SumIndexFields = Amount; }
    }
}

table 50361 "FND PK3 First Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2, Id, N) { Clustered = true; }
    }
}

table 50362 "FND PK3 Second Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2, N) { Clustered = true; }
    }
}

table 50363 "FND PK3 Third Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, N, D2) { Clustered = true; }
    }
}

table 50364 "FND PK4 Third Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, N, D2, M) { Clustered = true; }
    }
}

table 50365 "FND PK First Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2, Id) { Clustered = true; }
        key(S; D2) { }
    }
}

table 50366 "FND PK First Long Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2, Id) { Clustered = true; }
        key(S; N, D2) { }
    }
}

table 50367 "FND Clustered Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = false; }
        key(S; D2) { Clustered = true; }
    }
}

table 50368 "FND Second Unclustered Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
        key(ByN; N) { Clustered = true; }
    }
}

table 50369 "FND PK Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Amount; }
    }
}

table 50370 "FND PK No Sift Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; MaintainSiftIndex = false; }
    }
}

table 50372 "FND PK4 First Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2, Id, N, M) { Clustered = true; }
    }
}

table 50373 "FND PK5 Fifth Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, N, M, K, D2) { Clustered = true; }
    }
}

table 50374 "FND PK Alone Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
        key(S; D2) { }
    }
}

table 50375 "FND PK Unique Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; Unique = true; }
    }
}

table 50376 "FND PK Second Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = true; SumIndexFields = Amount; }
    }
}

table 50379 "FND PK Two Sums Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
        field(7; Amount2; Decimal) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Amount, Amount2; }
    }
}

table 50352 "FND PK Three Sums Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
        field(7; Amount2; Decimal) { }
        field(8; Amount3; Decimal) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Amount, Amount2, Amount3; }
    }
}

table 50355 "FND Companion Extension Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
    }
}

table 50357 "FND Companion Third Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
        key(ByN; N) { Clustered = true; }
        key(ByM; M) { }
    }
}

table 50358 "FND PK Code Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Code; Code[20]) { }
    }
    keys
    {
        key(PK; Code, D2) { Clustered = true; }
    }
}

table 50359 "FND PK Other Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
        key(ByN; N) { }
    }
}

table 50409 "FND Companion Three Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
        key(ByN; N, M, K) { Clustered = true; }
    }
}

table 50410 "FND PK Mixed Sums Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = N, Amount; }
    }
}

table 50411 "FND PK Four Sums Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Id, N, M, K; }
    }
}

table 50412 "FND PK First Plain Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2, Id) { }
    }
}

table 50400 "FND Alone Beside Two Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = false; }
        key(ByIdN; Id, N) { Clustered = true; }
    }
}

table 50401 "FND Alone Beside Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
    }
    keys
    {
        key(PK; D2) { Clustered = false; }
        key(ById; Id) { Clustered = true; SumIndexFields = Amount; }
    }
}

table 50353 "FND Second Beside Two Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
        key(ByNM; N, M) { Clustered = true; }
    }
}

table 50354 "FND Second Beside Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = false; }
        key(ByN; N) { Clustered = true; SumIndexFields = Amount; }
    }
}

table 50378 "FND PK Integer Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = N; }
    }
}

table 50402 "FND PK Two Integers Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = N, M; }
    }
}

table 50403 "FND PK Three Integers Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = N, M, K; }
    }
}

table 50404 "FND PK BigInteger Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Big; BigInteger) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Big; }
    }
}

table 50405 "FND PK Duration Sum Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
        field(6; Dur; Duration) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; SumIndexFields = Dur; }
    }
}

table 50377 "FND PK Plain Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { }
    }
}

table 50406 "FND PK Plain Second Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { }
    }
}

table 50408 "FND Stored Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }
}

table 50407 "FND Stored Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
        field(4; M; Integer) { }
        field(5; K; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
        key(ByN; N) { }
    }
}

tableextension 50356 "FND Companion Extension Ext" extends "FND Companion Extension Row"
{
    keys { key(ByN; N) { Clustered = true; } }
}

table 50371 "FND State Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
    }
    keys
    {
        key(PK; Id, D2) { Clustered = true; }
        key(S; D2) { }
        key(T; N) { }
    }
}

codeunit 50380 "FND More Keys"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The Integer 1 in a used TryFunction, then 31 as a lone asserterror: two of the six writes of each cell.
    local procedure Write(var FR: FieldRef; After: Text)
    var
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, After);
        X := 31;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> After then
            Error('after 31: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    [Test]
    procedure Key_FirstOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(7);
        Write(FR, '');
    end;

    [Test]
    procedure Key_SecondOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(8);
        Write(FR, '');
    end;

    [Test]
    procedure Key_FourthOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(9);
        Write(FR, '');
    end;

    [Test]
    procedure Key_FirstOfFive()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(10);
        Write(FR, '');
    end;

    [Test]
    procedure Key_ThirdOfFive()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(11);
        Write(FR, '');
    end;

    [Test]
    procedure Key_FifthOfFive()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(12);
        Write(FR, '');
    end;

    [Test]
    procedure Key_DisabledUnique()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(13);
        Write(FR, '');
    end;

    [Test]
    procedure Key_DisabledSum()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(14);
        Write(FR, '');
    end;

    [Test]
    procedure Key_DisabledPending()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(15);
        Write(FR, '');
    end;

    [Test]
    procedure Key_NoSqlIndexSum()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(16);
        Write(FR, '');
    end;

    [Test]
    procedure Key_IncludedSum()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(17);
        Write(FR, '');
    end;

    [Test]
    procedure Key_IncludedNoSqlIndex()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(18);
        Write(FR, '');
    end;

    [Test]
    procedure Key_IncludedSecondOfTwo()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(19);
        Write(FR, '');
    end;

    [Test]
    procedure Key_ClusteredKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Clustered Key Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;
}

codeunit 50381 "FND More Primary Keys"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // Write N of two of the six of each cell, on a record no other write ran on: the Integer 1 in a used TryFunction, or 31 as a
    // lone asserterror.
    local procedure WriteNth(N: Integer; var FR: FieldRef; After: Text)
    var
        X: Integer;
        Ok: Boolean;
    begin
        ClearLastError();
        if N = 1 then begin
            X := 1;
            Ok := TryAssign(FR, X);
            Lib.Check(Ok, Lib.DateText('1'), FR, After);
            exit;
        end;
        X := 31;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> After then
            Error('after 31: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    [Test]
    procedure Key_PrimaryFirstOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryFirstOfThree(N);
    end;

    local procedure One_Key_PrimaryFirstOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 First Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimarySecondOfThree(N);
    end;

    local procedure One_Key_PrimarySecondOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryThirdOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryThirdOfThree(N);
    end;

    local procedure One_Key_PrimaryThirdOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Third Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryThirdOfFour()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryThirdOfFour(N);
    end;

    local procedure One_Key_PrimaryThirdOfFour(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK4 Third Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryFirstAndKey()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryFirstAndKey(N);
    end;

    local procedure One_Key_PrimaryFirstAndKey(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK First Key Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryFirstAndLongKey()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryFirstAndLongKey(N);
    end;

    local procedure One_Key_PrimaryFirstAndLongKey(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK First Long Key Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_NonClusteredSecond()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_NonClusteredSecond(N);
    end;

    local procedure One_Key_NonClusteredSecond(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Unclustered Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySumIndexFields()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimarySumIndexFields(N);
    end;

    local procedure One_Key_PrimarySumIndexFields(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryNoSiftIndex()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryNoSiftIndex(N);
    end;

    local procedure One_Key_PrimaryNoSiftIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK No Sift Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryAloneKeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryAloneKeyIndex(N);
    end;

    local procedure One_Key_PrimaryAloneKeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryAloneKeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimaryAloneKeyRef(N);
    end;

    local procedure One_Key_PrimaryAloneKeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondKeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimarySecondKeyIndex(N);
    end;

    local procedure One_Key_PrimarySecondKeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        FR := RR.KeyIndex(1).FieldIndex(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondKeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_PrimarySecondKeyRef(N);
    end;

    local procedure One_Key_PrimarySecondKeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(2);
        WriteNth(N, FR, '');
    end;
}

codeunit 50382 "FND Primary Key States"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // Write N of two of the six of each cell, on a record no other write ran on: the Integer 1 in a used TryFunction, or 31 as a
    // lone asserterror.
    local procedure WriteNth(N: Integer; var FR: FieldRef; After: Text)
    var
        X: Integer;
        Ok: Boolean;
    begin
        ClearLastError();
        if N = 1 then begin
            X := 1;
            Ok := TryAssign(FR, X);
            Lib.Check(Ok, Lib.DateText('1'), FR, After);
            exit;
        end;
        X := 31;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> After then
            Error('after 31: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    local procedure InsertRows()
    var
        Row: Record "FND State Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 30);
        InsertRow(2, 20260216D, 20);
        InsertRow(3, 20260317D, 10);
    end;

    local procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND State Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    [Test]
    procedure Key_Key_FindFirst()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Key_FindFirst(N);
    end;

    local procedure One_Key_Key_FindFirst(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_Get()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Key_Get(N);
    end;

    local procedure One_Key_Key_Get(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND State Row";
    begin
        InsertRows();
        Row.SetCurrentKey(D2);
        Row.Get(2, 20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_FindSetNext()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Key_FindSetNext(N);
    end;

    local procedure One_Key_Key_FindSetNext(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_NewRecord()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Key_NewRecord(N);
    end;

    local procedure One_Key_Key_NewRecord(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Other_FindFirst()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Other_FindFirst(N);
    end;

    local procedure One_Key_Other_FindFirst(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_Get()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Other_Get(N);
    end;

    local procedure One_Key_Other_Get(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND State Row";
    begin
        InsertRows();
        Row.SetCurrentKey(N);
        Row.Get(2, 20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_FindSetNext()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Other_FindSetNext(N);
    end;

    local procedure One_Key_Other_FindSetNext(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_NewRecord()
    var
        N: Integer;
    begin
        for N := 1 to 2 do
            One_Key_Other_NewRecord(N);
    end;

    local procedure One_Key_Other_NewRecord(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;
}

codeunit 50383 "FND Other App Keys"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The Integer 1 in a used TryFunction, then 31 as a lone asserterror: two of the six writes of each cell.
    local procedure Write(var FR: FieldRef; After: Text)
    var
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, After);
        X := 31;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> After then
            Error('after 31: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    [Test]
    procedure Key_BaseField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND XA Date Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Key_ExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND XA Date Row");
        FR := RR.Field(50391);
        Write(FR, '');
    end;
}

codeunit 50385 "FND PK Other Writes"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure InsertRows()
    var
        Row: Record "FND State Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 30);
        InsertRow(2, 20260216D, 20);
        InsertRow(3, 20260317D, 10);
    end;

    local procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND State Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    // The value X by := X or by Value(X), in a used TryFunction or as a lone asserterror.
    local procedure WriteOne(var FR: FieldRef; Assign: Boolean; InTry: Boolean; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        if InTry then
            if Assign then
                Ok := TryAssign(FR, X)
            else
                Ok := TryValue(FR, X)
        else
            if Assign then
                asserterror FR.Value := X
            else
                asserterror FR.Value(X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    // Write N of the twelve of a cell, on a record no other write ran on. The first six are those of the control cell of corpus PR
    // 2273, and of each cell of corpus PR 2259.
    local procedure WriteNth(N: Integer; var FR: FieldRef; After: Text)
    begin
        case N of
            1:
                WriteOne(FR, true, true, 0, After);
            2:
                WriteOne(FR, true, true, 1, After);
            3:
                WriteOne(FR, false, true, 1, After);
            4:
                WriteOne(FR, true, false, 1, After);
            5:
                WriteOne(FR, false, false, 1, After);
            6:
                WriteOne(FR, false, false, 31, After);
            7:
                WriteOne(FR, false, true, 0, After);
            8:
                WriteOne(FR, true, false, 0, After);
            9:
                WriteOne(FR, false, false, 0, After);
            10:
                WriteOne(FR, true, true, 31, After);
            11:
                WriteOne(FR, false, true, 31, After);
            12:
                WriteOne(FR, true, false, 31, After);
        end;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    [Test]
    procedure Key_PrimaryFirstOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryFirstOfThree(N);
    end;

    local procedure One_Key_PrimaryFirstOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 First Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimarySecondOfThree(N);
    end;

    local procedure One_Key_PrimarySecondOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryThirdOfThree()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryThirdOfThree(N);
    end;

    local procedure One_Key_PrimaryThirdOfThree(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Third Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryThirdOfFour()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryThirdOfFour(N);
    end;

    local procedure One_Key_PrimaryThirdOfFour(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK4 Third Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryFirstAndKey()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryFirstAndKey(N);
    end;

    local procedure One_Key_PrimaryFirstAndKey(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK First Key Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryFirstAndLongKey()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryFirstAndLongKey(N);
    end;

    local procedure One_Key_PrimaryFirstAndLongKey(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK First Long Key Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_NonClusteredSecond()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_NonClusteredSecond(N);
    end;

    local procedure One_Key_NonClusteredSecond(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Unclustered Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySumIndexFields()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimarySumIndexFields(N);
    end;

    local procedure One_Key_PrimarySumIndexFields(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryNoSiftIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryNoSiftIndex(N);
    end;

    local procedure One_Key_PrimaryNoSiftIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK No Sift Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryAloneKeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryAloneKeyIndex(N);
    end;

    local procedure One_Key_PrimaryAloneKeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimaryAloneKeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimaryAloneKeyRef(N);
    end;

    local procedure One_Key_PrimaryAloneKeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondKeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimarySecondKeyIndex(N);
    end;

    local procedure One_Key_PrimarySecondKeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        FR := RR.KeyIndex(1).FieldIndex(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PrimarySecondKeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PrimarySecondKeyRef(N);
    end;

    local procedure One_Key_PrimarySecondKeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"FND PK3 Second Row");
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Key_FindFirst()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Key_FindFirst(N);
    end;

    local procedure One_Key_Key_FindFirst(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_Get()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Key_Get(N);
    end;

    local procedure One_Key_Key_Get(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND State Row";
    begin
        InsertRows();
        Row.SetCurrentKey(D2);
        Row.Get(2, 20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_FindSetNext()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Key_FindSetNext(N);
    end;

    local procedure One_Key_Key_FindSetNext(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Key_NewRecord()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Key_NewRecord(N);
    end;

    local procedure One_Key_Key_NewRecord(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Other_FindFirst()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Other_FindFirst(N);
    end;

    local procedure One_Key_Other_FindFirst(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_Get()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Other_Get(N);
    end;

    local procedure One_Key_Other_Get(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND State Row";
    begin
        InsertRows();
        Row.SetCurrentKey(N);
        Row.Get(2, 20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_FindSetNext()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Other_FindSetNext(N);
    end;

    local procedure One_Key_Other_FindSetNext(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Other_NewRecord()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Other_NewRecord(N);
    end;

    local procedure One_Key_Other_NewRecord(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(3);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;
}

codeunit 50386 "FND PK Stored Rows"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    local procedure InsertRows()
    var
        Row: Record "FND State Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 30);
        InsertRow(2, 20260216D, 20);
        InsertRow(3, 20260317D, 10);
    end;

    local procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND State Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    local procedure InsertPlainRows()
    var
        Row: Record "FND Stored Row";
    begin
        Row.DeleteAll();
        InsertIntoPlain(1, 20260115D, 20);
        InsertIntoPlain(2, 20260216D, 30);
        InsertIntoPlain(3, 20260317D, 10);
    end;

    local procedure InsertIntoPlain(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    local procedure InsertKeyRows()
    var
        Row: Record "FND Stored Key Row";
    begin
        Row.DeleteAll();
        InsertIntoKey(1, 20260115D, 20);
        InsertIntoKey(2, 20260216D, 30);
        InsertIntoKey(3, 20260317D, 10);
    end;

    local procedure InsertIntoKey(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Key Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    // The value X by := X or by Value(X), in a used TryFunction or as a lone asserterror.
    local procedure WriteOne(var FR: FieldRef; Assign: Boolean; InTry: Boolean; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        if InTry then
            if Assign then
                Ok := TryAssign(FR, X)
            else
                Ok := TryValue(FR, X)
        else
            if Assign then
                asserterror FR.Value := X
            else
                asserterror FR.Value(X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    // Write N of the twelve of a cell, on a record no other write ran on. The first six are those of the control cell of corpus PR
    // 2273, and of each cell of corpus PR 2259.
    local procedure WriteNth(N: Integer; var FR: FieldRef; After: Text)
    begin
        case N of
            1:
                WriteOne(FR, true, true, 0, After);
            2:
                WriteOne(FR, true, true, 1, After);
            3:
                WriteOne(FR, false, true, 1, After);
            4:
                WriteOne(FR, true, false, 1, After);
            5:
                WriteOne(FR, false, false, 1, After);
            6:
                WriteOne(FR, false, false, 31, After);
            7:
                WriteOne(FR, false, true, 0, After);
            8:
                WriteOne(FR, true, false, 0, After);
            9:
                WriteOne(FR, false, false, 0, After);
            10:
                WriteOne(FR, true, true, 31, After);
            11:
                WriteOne(FR, false, true, 31, After);
            12:
                WriteOne(FR, true, false, 31, After);
        end;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    [Test]
    procedure Key_Primary_NewRecord_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_NewRecord_Field(N);
    end;

    local procedure One_Key_Primary_NewRecord_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Primary_NewRecord_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_NewRecord_KeyIndex(N);
    end;

    local procedure One_Key_Primary_NewRecord_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Primary_NewRecord_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_NewRecord_KeyRef(N);
    end;

    local procedure One_Key_Primary_NewRecord_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Init();
        RR.Field(1).Value := 9;
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_Primary_FindFirst_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindFirst_Field(N);
    end;

    local procedure One_Key_Primary_FindFirst_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_FindFirst_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindFirst_KeyIndex(N);
    end;

    local procedure One_Key_Primary_FindFirst_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_FindFirst_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindFirst_KeyRef(N);
    end;

    local procedure One_Key_Primary_FindFirst_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_Get_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_Get_Field(N);
    end;

    local procedure One_Key_Primary_Get_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Row";
    begin
        InsertPlainRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_Get_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_Get_KeyIndex(N);
    end;

    local procedure One_Key_Primary_Get_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Row";
    begin
        InsertPlainRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_Get_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_Get_KeyRef(N);
    end;

    local procedure One_Key_Primary_Get_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Row";
        KR: KeyRef;
    begin
        InsertPlainRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_FindSetNext_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindSetNext_Field(N);
    end;

    local procedure One_Key_Primary_FindSetNext_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_FindSetNext_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindSetNext_KeyIndex(N);
    end;

    local procedure One_Key_Primary_FindSetNext_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next();
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_Primary_FindSetNext_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_Primary_FindSetNext_KeyRef(N);
    end;

    local procedure One_Key_Primary_FindSetNext_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next();
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_NewRecord_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_NewRecord_Field(N);
    end;

    local procedure One_Key_ByN_NewRecord_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_ByN_NewRecord_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_NewRecord_KeyIndex(N);
    end;

    local procedure One_Key_ByN_NewRecord_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_ByN_NewRecord_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_NewRecord_KeyRef(N);
    end;

    local procedure One_Key_ByN_NewRecord_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Init();
        RR.Field(1).Value := 9;
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_ByN_FindFirst_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindFirst_Field(N);
    end;

    local procedure One_Key_ByN_FindFirst_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_FindFirst_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindFirst_KeyIndex(N);
    end;

    local procedure One_Key_ByN_FindFirst_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_FindFirst_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindFirst_KeyRef(N);
    end;

    local procedure One_Key_ByN_FindFirst_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_Get_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_Get_Field(N);
    end;

    local procedure One_Key_ByN_Get_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Key Row";
    begin
        InsertKeyRows();
        Row.SetCurrentKey(N);
        Row.Get(20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_Get_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_Get_KeyIndex(N);
    end;

    local procedure One_Key_ByN_Get_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Key Row";
    begin
        InsertKeyRows();
        Row.SetCurrentKey(N);
        Row.Get(20260216D);
        RR.GetTable(Row);
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_Get_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_Get_KeyRef(N);
    end;

    local procedure One_Key_ByN_Get_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND Stored Key Row";
        KR: KeyRef;
    begin
        InsertKeyRows();
        Row.SetCurrentKey(N);
        Row.Get(20260216D);
        RR.GetTable(Row);
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-02-16');
    end;

    [Test]
    procedure Key_ByN_FindSetNext_Field()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindSetNext_Field(N);
    end;

    local procedure One_Key_ByN_FindSetNext_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-01-15');
    end;

    [Test]
    procedure Key_ByN_FindSetNext_KeyIndex()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindSetNext_KeyIndex(N);
    end;

    local procedure One_Key_ByN_FindSetNext_KeyIndex(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.FindSet();
        RR.Next();
        FR := RR.KeyIndex(1).FieldIndex(1);
        WriteNth(N, FR, '2026-01-15');
    end;

    [Test]
    procedure Key_ByN_FindSetNext_KeyRef()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_ByN_FindSetNext_KeyRef(N);
    end;

    local procedure One_Key_ByN_FindSetNext_KeyRef(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.CurrentKeyIndex(2);
        RR.FindSet();
        RR.Next();
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        WriteNth(N, FR, '2026-01-15');
    end;

    [Test]
    procedure Key_Control_FindFirst_Field()
    var
        N: Integer;
    begin
        for N := 1 to 6 do
            One_Key_Control_FindFirst_Field(N);
    end;

    local procedure One_Key_Control_FindFirst_Field(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteNth(N, FR, '2026-02-16');
    end;
}

codeunit 50387 "FND PK Key Properties"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The value X by := X or by Value(X), in a used TryFunction or as a lone asserterror.
    local procedure WriteOne(var FR: FieldRef; Assign: Boolean; InTry: Boolean; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        if InTry then
            if Assign then
                Ok := TryAssign(FR, X)
            else
                Ok := TryValue(FR, X)
        else
            if Assign then
                asserterror FR.Value := X
            else
                asserterror FR.Value(X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    // Write N of the twelve of a cell, on a record no other write ran on. The first six are those of the control cell of corpus PR
    // 2273, and of each cell of corpus PR 2259.
    local procedure WriteNth(N: Integer; var FR: FieldRef; After: Text)
    begin
        case N of
            1:
                WriteOne(FR, true, true, 0, After);
            2:
                WriteOne(FR, true, true, 1, After);
            3:
                WriteOne(FR, false, true, 1, After);
            4:
                WriteOne(FR, true, false, 1, After);
            5:
                WriteOne(FR, false, false, 1, After);
            6:
                WriteOne(FR, false, false, 31, After);
            7:
                WriteOne(FR, false, true, 0, After);
            8:
                WriteOne(FR, true, false, 0, After);
            9:
                WriteOne(FR, false, false, 0, After);
            10:
                WriteOne(FR, true, true, 31, After);
            11:
                WriteOne(FR, false, true, 31, After);
            12:
                WriteOne(FR, true, false, 31, After);
        end;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    [Test]
    procedure Key_AloneBesideTwo()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_AloneBesideTwo(N);
    end;

    local procedure One_Key_AloneBesideTwo(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Alone Beside Two Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_AloneBesideSum()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_AloneBesideSum(N);
    end;

    local procedure One_Key_AloneBesideSum(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Alone Beside Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SecondBesideTwo()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SecondBesideTwo(N);
    end;

    local procedure One_Key_SecondBesideTwo(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Beside Two Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SecondBesideSum()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SecondBesideSum(N);
    end;

    local procedure One_Key_SecondBesideSum(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Second Beside Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SumInteger()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SumInteger(N);
    end;

    local procedure One_Key_SumInteger(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Integer Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SumTwoIntegers()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SumTwoIntegers(N);
    end;

    local procedure One_Key_SumTwoIntegers(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Two Integers Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SumThreeIntegers()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SumThreeIntegers(N);
    end;

    local procedure One_Key_SumThreeIntegers(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Three Integers Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SumBigInteger()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SumBigInteger(N);
    end;

    local procedure One_Key_SumBigInteger(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK BigInteger Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_SumDuration()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_SumDuration(N);
    end;

    local procedure One_Key_SumDuration(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Duration Sum Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PlainAlone()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PlainAlone(N);
    end;

    local procedure One_Key_PlainAlone(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Plain Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;

    [Test]
    procedure Key_PlainSecond()
    var
        N: Integer;
    begin
        for N := 1 to 12 do
            One_Key_PlainSecond(N);
    end;

    local procedure One_Key_PlainSecond(N: Integer)
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Plain Second Row");
        FR := RR.Field(2);
        WriteNth(N, FR, '');
    end;
}

codeunit 50384 "FND Keys Without Cell"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The Integer 1 in a used TryFunction, then 31 as a lone asserterror: two of the six writes of each cell.
    local procedure Write(var FR: FieldRef; After: Text)
    var
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, After);
        X := 31;
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> After then
            Error('after 31: got [%1], want [%2]', Format(FR.Value, 0, 9), After);
    end;

    local procedure InsertRows()
    begin
        InsertRow(1, 20260115D, 30);
        InsertRow(2, 20260216D, 20);
        InsertRow(3, 20260317D, 10);
    end;

    local procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND State Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    local procedure InsertPlainRows()
    var
        Row: Record "FND Stored Row";
    begin
        Row.DeleteAll();
        InsertIntoPlain(1, 20260115D, 20);
        InsertIntoPlain(2, 20260216D, 30);
        InsertIntoPlain(3, 20260317D, 10);
    end;

    local procedure InsertIntoPlain(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    local procedure InsertKeyRows()
    var
        Row: Record "FND Stored Key Row";
    begin
        Row.DeleteAll();
        InsertIntoKey(1, 20260115D, 20);
        InsertIntoKey(2, 20260216D, 30);
        InsertIntoKey(3, 20260317D, 10);
    end;

    local procedure InsertIntoKey(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Key Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    local procedure InsertFirstRow()
    var
        Row: Record "FND First Of Two PK Row";
    begin
        Row.DeleteAll();
        Row.D := 20260216D;
        Row.Id := 2;
        Row.Insert();
    end;

    // The value X by := X or by Value(X), in a used TryFunction or as a lone asserterror.
    local procedure WriteOne(var FR: FieldRef; Assign: Boolean; InTry: Boolean; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        if InTry then
            if Assign then
                Ok := TryAssign(FR, X)
            else
                Ok := TryValue(FR, X)
        else
            if Assign then
                asserterror FR.Value := X
            else
                asserterror FR.Value(X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    // All twelve writes of a cell: those of WriteSix, then the other six.
    local procedure WriteAll(var FR: FieldRef; After: Text)
    begin
        WriteSix(FR, After);
        WriteOne(FR, false, true, 0, After);
        WriteOne(FR, true, false, 0, After);
        WriteOne(FR, false, false, 0, After);
        WriteOne(FR, true, true, 31, After);
        WriteOne(FR, false, true, 31, After);
        WriteOne(FR, true, false, 31, After);
    end;

    // The six writes of the control cell of corpus PR 2273, and of each cell of corpus PR 2259.
    local procedure WriteSix(var FR: FieldRef; After: Text)
    begin
        WriteOne(FR, true, true, 0, After);
        WriteOne(FR, true, true, 1, After);
        WriteOne(FR, false, true, 1, After);
        WriteOne(FR, true, false, 1, After);
        WriteOne(FR, false, false, 1, After);
        WriteOne(FR, false, false, 31, After);
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    [Test]
    procedure Served_ThirdOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(20);
        Write(FR, '');
    end;

    [Test]
    procedure Served_UniqueIncluded()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(21);
        Write(FR, '');
    end;

    [Test]
    procedure Served_SumThirdOfThree()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND More Key Row");
        FR := RR.Field(22);
        Write(FR, '');
    end;

    [Test]
    procedure Steps_PrimaryCurrent_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        Write(FR, '2026-02-16');
    end;

    [Test]
    procedure Steps_PrimaryCurrent_Get()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "FND State Row";
    begin
        InsertRows();
        Row.Get(2, 20260216D);
        RR.GetTable(Row);
        FR := RR.Field(2);
        Write(FR, '2026-02-16');
    end;

    [Test]
    procedure Steps_PrimaryCurrent_FindSetNext()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        Write(FR, '2026-02-16');
    end;

    [Test]
    procedure Steps_PrimaryCurrent_NewRecord()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND State Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Steps_Control_Write0_Value_Try()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, false, true, 0, '2026-02-16');
    end;

    [Test]
    procedure Steps_Control_Write0_Assign_Assert()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, true, false, 0, '2026-02-16');
    end;

    [Test]
    procedure Steps_Control_Write0_Value_Assert()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, false, false, 0, '2026-02-16');
    end;

    [Test]
    procedure Steps_Control_Write31_Assign_Try()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, true, true, 31, '2026-02-16');
    end;

    [Test]
    procedure Steps_Control_Write31_Value_Try()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, false, true, 31, '2026-02-16');
    end;

    [Test]
    procedure Steps_Control_Write31_Assign_Assert()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertKeyRows();
        RR.Open(Database::"FND Stored Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        WriteOne(FR, true, false, 31, '2026-02-16');
    end;

    [Test]
    procedure Steps_PrimaryFirstOfTwoStored()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertFirstRow();
        RR.Open(Database::"FND First Of Two PK Row");
        RR.FindFirst();
        FR := RR.Field(1);
        Write(FR, '2026-02-16');
    end;

    [Test]
    procedure Steps_PrimarySecondOfTwoKeyIndex()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Two Key Row");
        FR := RR.KeyIndex(1).FieldIndex(2);
        Write(FR, '');
    end;

    [Test]
    procedure Steps_PrimaryAloneFindLast()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertPlainRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindLast();
        FR := RR.Field(2);
        Write(FR, '2026-03-17');
    end;

    [Test]
    procedure Steps_StoredKeyOpened()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Stored Key Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Steps_PrimaryAloneOtherKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Other Key Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryFirstOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK4 First Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryFifthOfFive()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK5 Fifth Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryAloneAndKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Alone Key Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryUnique()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Unique Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimarySecondSum()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Second Sum Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryTwoSums()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Two Sums Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryThreeSums()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Three Sums Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_NonClusteredCompanionOfExtension()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Companion Extension Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_NonClusteredThirdKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Companion Third Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimarySecondAfterCode()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Code Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_NonClusteredCompanionOfThree()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Companion Three Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryMixedSums()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Mixed Sums Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryFourSums()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK Four Sums Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_PrimaryFirstNoProperty()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK First Plain Row");
        FR := RR.Field(2);
        Write(FR, '');
    end;

    [Test]
    procedure Refused_SystemTable()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"Date");
        FR := RR.Field(2);
        Write(FR, '');
    end;
}

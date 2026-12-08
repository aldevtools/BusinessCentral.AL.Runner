// Review round 1 of the reach redesign (H1), the pairs across two codeunits. LQ Src.V in My Company is written by
// install code after its read of User Login there (the marked row). The first codeunit has RequiredTestIsolation = Disabled,
// so what its test leaves (a single-instance global, a row) reaches the codeunits after it.
table 53900 "LQ Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53906 "LQ Src"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53905 "LQ Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "LQ Src";
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        if R.Insert() then;
    end;
}

codeunit 53901 "LQ Holder"
{
    SingleInstance = true;

    var
        N: Integer;
        IsSet: Boolean;

    procedure Set(NewN: Integer)
    begin
        N := NewN;
        IsSet := true;
    end;

    procedure WasSet(): Boolean
    begin
        exit(IsSet);
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 53907 "LQ Lib"
{
    // 0 on BC: the row says 'no row' (6 characters).
    procedure Marked(): Integer
    var
        R: Record "LQ Src";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        exit(StrLen(R.V) - 6);
    end;
}

codeunit 53902 "LQ A Disabled Source"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A1_ReadsMarkedRow_KeepsValueInHolder_WritesRow()
    var
        Lib: Codeunit "LQ Lib";
        Holder: Codeunit "LQ Holder";
        R: Record "LQ Row";
    begin
        Holder.Set(Lib.Marked());
        R.K := 'D';
        R.V := Format(Holder.Get());
        R.Insert();
    end;
}

codeunit 53903 "LQ B Holder Later"
{
    Subtype = Test;

    [Test]
    procedure B0_Before_NoMarkedValue_Jump()
    var
        I: Integer;
    begin
        I := 1;
        if I = 2 then
            Error('1 = 2');
    end;

    [Test]
    procedure B1_OtherCodeunit_RandomizeHolder()
    var
        Holder: Codeunit "LQ Holder";
    begin
        Randomize(Holder.Get() + 1);
    end;

    // Whether the single-instance state of the Disabled codeunit's session reaches this codeunit at all: B1 can carry a
    // mark only when it does.
    [Test]
    procedure B1b_HolderStateReachedThisCodeunit()
    var
        Holder: Codeunit "LQ Holder";
    begin
        if not Holder.WasSet() then
            Error('the holder was not set in this session');
    end;

    [Test]
    procedure B2_AfterB1_RandomRead_Jump()
    begin
        if Random(10) > 20 then
            Error('Random(10) gave more than 10');
    end;
}

codeunit 53904 "LQ C Row Later"
{
    Subtype = Test;

    [Test]
    procedure C0_Before_NoMarkedValue_Jump()
    var
        I: Integer;
    begin
        I := 1;
        if I = 2 then
            Error('1 = 2');
    end;

    [Test]
    procedure C1_OtherCodeunit_ReadsRow_Randomize()
    var
        R: Record "LQ Row";
        I: Integer;
    begin
        R.Get('D');
        Evaluate(I, R.V);
        Randomize(I + 1);
    end;

    [Test]
    procedure C2_AfterC1_NoMarkedValue_Jump()
    var
        I: Integer;
    begin
        I := 1;
        if I = 2 then
            Error('1 = 2');
    end;

    [Test]
    procedure C3_AfterC1_CleansTheTable()
    var
        R: Record "LQ Row";
    begin
        R.DeleteAll();
    end;
}

codeunit 53908 "LQ D Untouched Later"
{
    Subtype = Test;

    [Test]
    procedure D1_OtherCodeunit_NeverReadsWhatAWrote_Jump()
    var
        I: Integer;
    begin
        I := 1;
        if I = 2 then
            Error('1 = 2');
    end;
}

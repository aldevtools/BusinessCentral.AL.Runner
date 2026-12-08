// Review round 3 of the reach redesign (HIGH-1): a test whose jump a value of the assumed read of User Login in another
// company decided, in a codeunit with RequiredTestIsolation = Disabled, and the later codeunits that read the table it
// wrote after the decision. LD Src.V in My Company is written by install code after its read of User Login there.
// One table per source codeunit, so each reader reads what one source left. Codeunits run in the order of their ids.
table 53919 "LD Src"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53910 "LD Only"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53911 "LD Last"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53912 "LD NotTaken"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53913 "LD First"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53914 "LD PerTest"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53915 "LD Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "LD Src";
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

codeunit 53916 "LD Lib"
{
    // 0 on BC: the row says 'no row' (6 characters).
    procedure Marked(): Integer
    var
        R: Record "LD Src";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        exit(StrLen(R.V) - 6);
    end;
}

// Both orders of codeunits: these readers run before the codeunit that writes LD Last.
codeunit 53917 "LD Early Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Early_Disabled_ReadsLast_BeforeItsWriter()
    var
        R: Record "LD Last";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53918 "LD Early Rd Default"
{
    Subtype = Test;

    [Test]
    procedure Early_Default_ReadsLast_BeforeItsWriter()
    var
        R: Record "LD Last";
    begin
        if R.FindFirst() then;
    end;
}

// The decision in the only test.
codeunit 53920 "LD A Only"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Only_Decides_Taken_WritesRow()
    var
        Lib: Codeunit "LD Lib";
        R: Record "LD Only";
    begin
        if Lib.Marked() > -100 then
            R.V := 'taken';
        R.K := 'D';
        R.Insert();
    end;
}

codeunit 53921 "LD Only Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Only_ReaderDisabled_ReadsTheTable()
    var
        R: Record "LD Only";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53922 "LD Only Rd Default"
{
    Subtype = Test;

    [Test]
    procedure Only_ReaderDefault_ReadsTheTable()
    var
        R: Record "LD Only";
    begin
        if R.FindFirst() then;
    end;
}

// The decision in the last test, the jump taken.
codeunit 53925 "LD B Last"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Last0_Before_WritesRow()
    var
        R: Record "LD Last";
    begin
        R.K := 'P';
        R.Insert();
    end;

    [Test]
    procedure Last1_Decides_Taken_WritesRow()
    var
        Lib: Codeunit "LD Lib";
        R: Record "LD Last";
    begin
        if Lib.Marked() > -100 then
            R.V := 'taken';
        R.K := 'D';
        R.Insert();
    end;
}

codeunit 53926 "LD Last Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Last_ReaderDisabled_ReadsTheTable()
    var
        R: Record "LD Last";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53927 "LD Last Rd Default"
{
    Subtype = Test;

    [Test]
    procedure Last_ReaderDefault_ReadsTheTable()
    var
        R: Record "LD Last";
    begin
        if R.FindFirst() then;
    end;
}

// The decision in the last test, the jump not taken.
codeunit 53930 "LD C NotTaken"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NotTaken0_Before_WritesRow()
    var
        R: Record "LD NotTaken";
    begin
        R.K := 'P';
        R.Insert();
    end;

    [Test]
    procedure NotTaken1_Decides_NotTaken_WritesRow()
    var
        Lib: Codeunit "LD Lib";
        R: Record "LD NotTaken";
    begin
        if Lib.Marked() > 100 then
            Error('the marked value is more than 100');
        R.K := 'D';
        R.Insert();
    end;
}

codeunit 53931 "LD NotTaken Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NotTaken_ReaderDisabled_ReadsTheTable()
    var
        R: Record "LD NotTaken";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53932 "LD NotTaken Rd Default"
{
    Subtype = Test;

    [Test]
    procedure NotTaken_ReaderDefault_ReadsTheTable()
    var
        R: Record "LD NotTaken";
    begin
        if R.FindFirst() then;
    end;
}

// Control: the decision in the first of two tests; the second ran after it.
codeunit 53935 "LD D First"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure First1_Decides_Taken_WritesRow()
    var
        Lib: Codeunit "LD Lib";
        R: Record "LD First";
    begin
        if Lib.Marked() > -100 then
            R.V := 'taken';
        R.K := 'D';
        R.Insert();
    end;

    [Test]
    procedure First2_After_WritesRow()
    var
        R: Record "LD First";
    begin
        R.K := 'Q';
        R.Insert();
    end;
}

codeunit 53936 "LD First Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure First_ReaderDisabled_ReadsTheTable()
    var
        R: Record "LD First";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53937 "LD First Rd Default"
{
    Subtype = Test;

    [Test]
    procedure First_ReaderDefault_ReadsTheTable()
    var
        R: Record "LD First";
    begin
        if R.FindFirst() then;
    end;
}

// Control: the codeunit has the default isolation, its rows are rolled back.
codeunit 53940 "LD E PerTest"
{
    Subtype = Test;

    [Test]
    procedure PerTest_Decides_Taken_WritesRow()
    var
        Lib: Codeunit "LD Lib";
        R: Record "LD PerTest";
    begin
        if Lib.Marked() > -100 then
            R.V := 'taken';
        R.K := 'D';
        R.Insert();
    end;
}

codeunit 53941 "LD PerTest Rd Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure PerTest_ReaderDisabled_ReadsTheTable()
    var
        R: Record "LD PerTest";
    begin
        if R.FindFirst() then;
    end;
}

codeunit 53942 "LD PerTest Rd Default"
{
    Subtype = Test;

    [Test]
    procedure PerTest_ReaderDefault_ReadsTheTable()
    var
        R: Record "LD PerTest";
    begin
        if R.FindFirst() then;
    end;
}

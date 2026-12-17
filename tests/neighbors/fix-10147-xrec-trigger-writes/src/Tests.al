// Neighbor tests of xrec-one-per-operation: the tests of corpus PR 2109 (XRecOwnWritesTests.al, 'LT XW Tests') that name each served
// shape, each refusal and each neighbor, and two tests of writers the probe does not have (Mark, SetView).
codeunit 50464 "LT XW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT XW Log";
        Subs: Codeunit "LT XW Subs";
        Bound: Boolean;

    local procedure Initialize()
    var
        Row: Record "LT XW Row";
    begin
        if not Bound then
            Bound := BindSubscription(Subs);
        Row.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Flush(var Observer: Codeunit "Probe Observer")
    var
        i: Integer;
    begin
        Observer.Observe('lines', Format(Log.Count()));
        for i := 1 to Log.Count() do
            Observer.Observe(Format(i), Log.Line(i));
        Log.Reset();
    end;

    // The rows of the table after the test's reads.
    local procedure Stored()
    var
        P: Record "LT XW Row";
    begin
        Log.AddText('DB count=' + Format(P.Count()));
        if P.FindSet() then
            repeat
                Log.AddText('DB ' + Log.Fmt(P));
            until P.Next() = 0;
    end;

    // The rows of the temporary table of R after the test's reads.
    local procedure StoredTmp(var R: Record "LT XW Row" temporary)
    var
        P: Record "LT XW Row" temporary;
    begin
        P.Copy(R, true);
        P.Reset();
        Log.AddText('DB count=' + Format(P.Count()));
        if P.FindSet() then
            repeat
                Log.AddText('DB ' + Log.Fmt(P));
            until P.Next() = 0;
    end;

    local procedure Seed(var R: Record "LT XW Row")
    begin
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(false);
    end;

    [Test]
    procedure Insert_TI_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Blob()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Blob');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|NC Blob=BLOBX');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|NC Blob=BLOBX');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|NC Blob=BLOBX');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Assign()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Assign');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|99|NC x=A|NA|99|NC');
        Observer.Expect('5', 'E.I r=A|NA|99|NC x=A|NA|99|NC');
        Observer.Expect('6', 'E.AI r=A|NA|99|NC x=A|NA|99|NC');
        Observer.Expect('7', 'S.AI Yes r=A|NA|99|NC');
        Observer.Expect('8', 'REC A|NA|99|NC');
        Observer.Expect('9', 'P.X r=A|NA|99|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|99|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Filter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.I r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC f=FldA: FA');
        Observer.Expect('8', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('9', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_CurKey()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('CurKey');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC ck=FldA x=A|NA|1|TW ck=FldA');
        Observer.Expect('5', 'E.I r=A|NA|1|NC ck=FldA x=A|NA|1|TW ck=FldA');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC ck=FldA x=A|NA|1|TW ck=FldA');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC ck=FldA');
        Observer.Expect('8', 'REC A|NA|1|NC ck=FldA');
        Observer.Expect('9', 'P.X r=A|NA|1|NC ck=FldA x=||0| ck=FldA');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Reset()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Reset');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Proc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Proc');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Delete_TD_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.D');
        Log.SetAction('C');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'S.BD Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.D+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.D r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AD Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Delete_TD_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.D');
        Log.SetAction('Filter');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'S.BD Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.D+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.D r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('7', 'S.AD Yes r=A|NA|1|NC f=FldA: FA');
        Observer.Expect('8', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('9', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Delete_TD_Proc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.D');
        Log.SetAction('Proc');
        R.Delete(true);
        Log.AddText('REC ' + Log.Fmt(R));
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '9');
        Observer.Expect('1', 'S.BD Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BD r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.D r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.D+ r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('5', 'E.D r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.AD r=A|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'S.AD Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'DB count=0');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_TR_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.R');
        Log.SetAction('C');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.R+ r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_TR_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.R');
        Log.SetAction('Filter');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.R+ r=A9|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_TR_CurKey()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.R');
        Log.SetAction('CurKey');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.R+ r=A9|NA|1|NC ck=FldA x=A|NA|1|TW ck=FldA');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC ck=FldA x=A|NA|1|TW ck=FldA');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_TR_Reset()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.R');
        Log.SetAction('Reset');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.R+ r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_TR_Proc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.R');
        Log.SetAction('Proc');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.R+ r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure InsertTmp_TI_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure InsertTmp_TI_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Filter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0| f=FldA: FA');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure InsertTmp_TI_Reset()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row" temporary;
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Reset');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        StoredTmp(R);
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('5', 'E.I r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure InsertCf_TI_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.SetFilter(FldA, '<>ZZ');
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('3', 'T.I r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('5', 'E.I r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|TW f=FldA: <>ZZ');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('8', 'REC A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('9', 'P.X r=A|NA|1|NC f=FldA: <>ZZ x=||0| f=FldA: <>ZZ');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure InsertCf_TI_Filter()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.SetFilter(FldA, '<>ZZ');
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Filter');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('3', 'T.I r=A|NA|1|NC f=FldA: <>ZZ x=A|NA|1|NC f=FldA: <>ZZ');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.I r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC f=FldA: FA');
        Observer.Expect('8', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('9', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_EI_C()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('E.I');
        Log.SetAction('C');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.I+ r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC x=A|NA|1|TW');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC');
        Observer.Expect('8', 'REC A|NA|1|NC');
        Observer.Expect('9', 'P.X r=A|NA|1|NC x=||0|');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_ER_Proc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('E.R');
        Log.SetAction('Proc');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'E.BR r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'E.R r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('5', 'E.R+ r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Rename_SBR_Proc()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        Seed(R);
        R.Get('A');
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('S.BR');
        Log.SetAction('Proc');
        R.Rename('A9');
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BR Yes r=A9|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('2', 'S.BR+ r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('3', 'E.BR r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('4', 'T.R r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('5', 'E.R r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('6', 'E.AR r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('7', 'S.AR Yes r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('8', 'REC A9|NA|1|NC');
        Observer.Expect('9', 'P.X r=A9|NA|1|NC x=A|NA|1|PMUT');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A9|NA|1|NC');
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_Mark()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('Mark');
        R.Insert(true);
        Observer.Expect('lines', Format(Log.Count()));
        Observer.Verify();
    end;

    [Test]
    procedure Insert_TI_SetView()
    var
        Observer: Codeunit "Probe Observer";
        R: Record "LT XW Row";
    begin
        Initialize();
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        Log.Reset();
        Log.SetWrite('T.I');
        Log.SetAction('SetView');
        R.Insert(true);
        Log.AddText('REC ' + Log.Fmt(R));
        R.ReadX();
        Stored();
        Flush(Observer);
        Observer.Expect('lines', '11');
        Observer.Expect('1', 'S.BI Yes r=A|NA|1|NC');
        Observer.Expect('2', 'E.BI r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('3', 'T.I r=A|NA|1|NC x=A|NA|1|NC');
        Observer.Expect('4', 'T.I+ r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('5', 'E.I r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('6', 'E.AI r=A|NA|1|NC f=FldA: FA x=A|NA|1|TW f=FldA: FA');
        Observer.Expect('7', 'S.AI Yes r=A|NA|1|NC f=FldA: FA');
        Observer.Expect('8', 'REC A|NA|1|NC f=FldA: FA');
        Observer.Expect('9', 'P.X r=A|NA|1|NC f=FldA: FA x=||0| f=FldA: FA');
        Observer.Expect('10', 'DB count=1');
        Observer.Expect('11', 'DB A|NA|1|NC');
        Observer.Verify();
    end;
}

// The 2 tests of corpus PR 1719 (tests/al-language/record/temporary/TempRowVersionSingleInstance.al, commit 551800faa), object ids
// moved to this app's range, table "TRV Row" copied from TempRowVersionCopies.al and the fixture Probe Observer replaced by a
// small local one. Every literal of codeunit "TRV SI Tests" is BC's (27.5, 28.5, 29.0). Codeunit "TRV SI Next Codeunit" is not
// measured (the corpus gate allows one test codeunit per SingleInstance codeunit): the runner refuses a read of a value the
// earlier codeunit left, and runs the values this codeunit puts in as the cited cells measure them.

table 51000 "TRV Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Note; Text[30])
        {
            trigger OnValidate()
            begin
                Other := 'validated';
            end;
        }
        field(3; Amount; Decimal) { }
        field(4; Other; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}



codeunit 51001 "TRV SI Holder"
{
    SingleInstance = true;

    var
        TempRow: Record "TRV Row" temporary;
        HeldDbV: BigInteger;

    procedure Fill()
    var
        Db: Record "TRV Row";
    begin
        TempRow.Reset();
        TempRow.DeleteAll();
        Db.DeleteAll();
        Db.Init();
        Db.Id := 'D1';
        Db.Insert();
        Db.Get('D1');
        HeldDbV := Db.SystemRowVersion;
        TempRow.Init();
        TempRow.Id := 'S';
        TempRow.Insert();
        TempRow := Db;
        TempRow.Insert();
    end;

    procedure DbV(): BigInteger
    begin
        exit(HeldDbV);
    end;

    procedure Version(Id: Code[20]): BigInteger
    begin
        TempRow.Reset();
        TempRow.Get(Id);
        exit(TempRow.SystemRowVersion);
    end;

    procedure AddFresh(Id: Code[20])
    begin
        TempRow.Init();
        TempRow.Id := Id;
        TempRow.Insert();
    end;

    procedure CountAt(V: BigInteger): Integer
    begin
        TempRow.Reset();
        TempRow.SetRange(SystemRowVersion, V);
        exit(TempRow.Count());
    end;

    procedure RowCount(): Integer
    begin
        TempRow.Reset();
        exit(TempRow.Count());
    end;

    procedure CopyOutVersion(Id: Code[20]): BigInteger
    var
        D2: Record "TRV Row";
    begin
        TempRow.Reset();
        TempRow.Get(Id);
        D2 := TempRow;
        exit(D2.SystemRowVersion);
    end;

    procedure InitVersion(Id: Code[20]): BigInteger
    begin
        TempRow.Reset();
        TempRow.Get(Id);
        TempRow.Init();
        exit(TempRow.SystemRowVersion);
    end;

    procedure DbCopyIsDb(InitFirst: Boolean): Boolean
    var
        Db: Record "TRV Row";
    begin
        if not Db.Get('D2') then begin
            Db.Init();
            Db.Id := 'D2';
            Db.Insert();
            Db.Get('D2');
        end;
        TempRow := Db;
        if InitFirst then
            TempRow.Init();
        exit((TempRow.SystemRowVersion = Db.SystemRowVersion) and (Db.SystemRowVersion <> 0));
    end;

    procedure FreshWriteIsZero(): Boolean
    var
        TempFresh: Record "TRV Row" temporary;
    begin
        TempRow.Reset();
        TempRow.DeleteAll();
        TempRow := TempFresh;
        TempRow.Init();
        TempRow.Id := 'X';
        TempRow.Insert();
        exit(TempRow.SystemRowVersion = 0);
    end;
}

codeunit 51002 "TRV SI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Rel(V: BigInteger; DbV: BigInteger): Text
    begin
        if V = 0 then
            exit('zero');
        if V = DbV then
            exit('db');
        if V > DbV then
            exit('above db');
        if V > 0 then
            exit('positive below db');
        exit('negative');
    end;

    [Test]
    procedure SingleInstance_1_Write()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Holder.Fill();
        Observer.Observe('fresh', Rel(Holder.Version('S'), Holder.DbV()));
        Observer.Observe('db copy', Rel(Holder.Version('D1'), Holder.DbV()));
        Observer.Expect('fresh', 'zero');
        Observer.Expect('db copy', 'db');
        Observer.Verify();
    end;

    [Test]
    procedure SingleInstance_2_ReadInNextTest()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
        DbV: BigInteger;
    begin
        DbV := Holder.DbV();
        Observer.Observe('rows held', Format(Holder.RowCount()));
        Observer.Observe('db version kept nonzero', Format(DbV <> 0));
        if Holder.RowCount() = 2 then begin
            Observer.Observe('fresh', Rel(Holder.Version('S'), DbV));
            Observer.Observe('db copy', Rel(Holder.Version('D1'), DbV));
            Observer.Observe('=0 count', Format(Holder.CountAt(0)));
            Observer.Observe('=db count', Format(Holder.CountAt(DbV)));
            Holder.AddFresh('N');
            Observer.Observe('new fresh', Rel(Holder.Version('N'), DbV));
            Observer.Observe('fresh after new write', Rel(Holder.Version('S'), DbV));
            Observer.Observe('db copy after new write', Rel(Holder.Version('D1'), DbV));
            Observer.Observe('=0 count after new write', Format(Holder.CountAt(0)));
        end;
        Observer.Expect('rows held', '2');
        Observer.Expect('db version kept nonzero', 'Yes');
        Observer.Expect('fresh', 'zero');
        Observer.Expect('db copy', 'db');
        Observer.Expect('=0 count', '1');
        Observer.Expect('=db count', '1');
        Observer.Expect('new fresh', 'db');
        Observer.Expect('fresh after new write', 'zero');
        Observer.Expect('db copy after new write', 'db');
        Observer.Expect('=0 count after new write', '1');
        Observer.Verify();
    end;
}

codeunit 51004 "TRV SI Next Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SingleInstance_TempRow_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Observer.Observe('rows held', Format(Holder.RowCount()));
        if Holder.RowCount() = 3 then
            Observer.Observe('fresh is zero', Format(Holder.Version('S') = 0));
        Observer.Expect('rows held', '3');
        Observer.Expect('fresh is zero', 'Yes');
        Observer.Verify();
    end;

    // A row the earlier codeunit wrote, copied into a database record after a write of this codeunit: not measured.
    [Test]
    procedure SingleInstance_CopyOut_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Holder.AddFresh('M');
        Observer.Observe('copy is zero', Format(Holder.CopyOutVersion('S') = 0));
        Observer.Expect('copy is zero', 'Yes');
        Observer.Verify();
    end;

    // Init of a row the earlier codeunit wrote: not measured.
    [Test]
    procedure SingleInstance_InitOutlived_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Observer.Observe('init is zero', Format(Holder.InitVersion('S') = 0));
        Observer.Expect('init is zero', 'Yes');
        Observer.Verify();
    end;

    // A database row of this codeunit copied into the moved table reads the database row's version (TempRowVersionCopies.al
    // Assign_DbToTemp :280).
    [Test]
    procedure SingleInstance_DbCopy_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Observer.Observe('db copy is db', Format(Holder.DbCopyIsDb(false)));
        Observer.Expect('db copy is db', 'Yes');
        Observer.Verify();
    end;

    // The same, through Init (TempRowVersionCopies.al Init_AfterDbCopy).
    [Test]
    procedure SingleInstance_InitAfterDbCopy_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Observer.Observe('init after db copy is db', Format(Holder.DbCopyIsDb(true)));
        Observer.Expect('init after db copy is db', 'Yes');
        Observer.Verify();
    end;

    // A fresh row this codeunit writes into the moved table, from a buffer that holds 0, reads 0
    // (record/crud/RecordPathsUnpinned.al:505-512).
    [Test]
    procedure SingleInstance_FreshWrite_NextCodeunit()
    var
        Observer: Codeunit "Probe Observer";
        Holder: Codeunit "TRV SI Holder";
    begin
        Observer.Observe('fresh write is zero', Format(Holder.FreshWriteIsZero()));
        Observer.Expect('fresh write is zero', 'Yes');
        Observer.Verify();
    end;
}

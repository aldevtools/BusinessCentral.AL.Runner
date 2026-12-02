// Neighbors of the two chains of corpus PR 1837 (al-runner issue 6924) on stand-in tables 37 and 18 of a dependency app that is not
// Base Application: the tests that run a measured cell there keep main's answer since review round 1 (H1, H2); then one fact flipped per test.
codeunit 54880 "NWC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NWC Log";

    local procedure NewLine(var L: Record "NWC Line")
    var
        Old: Record "NWC Line";
    begin
        Log.Reset();
        Old.DeleteAll(false);
        L.Init();
        L."Doc No." := 'D1';
        L."Line No." := 10000;
        L.Description := 'CALLER';
        L.Quantity := 5;
    end;

    local procedure SeedLine(var L: Record "NWC Line")
    begin
        NewLine(L);
        L.Description := 'OLD';
        L.Insert(false);
        Clear(L);
        L.Get('D1', 10000, '');
    end;

    local procedure Expect(Want: Text)
    begin
        if Log.All() <> Want then
            Error('log %1, want %2', Log.All(), Want);
    end;

    [Test]
    procedure A_StandInSalesLineTable37()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('var');
        L.Insert(true);
        Log.SetMode('');
        Expect('T x=P|98 r=CALLER|5;');
    end;

    [Test]
    procedure A_Delete_VarChangesXRec()
    var
        L: Record "NWC Line";
    begin
        SeedLine(L);
        Log.SetMode('var');
        L.Delete(true);
        Log.SetMode('');
        Expect('T x=P|98 r=OLD|5;');
    end;

    [Test]
    procedure A_Insert_CodeunitChangesCopy()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('cuchg');
        L.Insert(true);
        Log.SetMode('');
        Expect('C2 x=CU|99;T x=CALLER|5 r=CALLER|5;');
    end;

    [Test]
    procedure A_Delete_CodeunitChangesCopy()
    var
        L: Record "NWC Line";
    begin
        SeedLine(L);
        Log.SetMode('cuchg');
        L.Delete(true);
        Log.SetMode('');
        Expect('C2 x=CU|99;T x=OLD|5 r=OLD|5;');
    end;

    [Test]
    procedure A_Insert_OneHopLess()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('hop0');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_OneHopMore()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('hop2');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_CodeField()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('code');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_KeyField()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('pk');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_ByValueProcedure()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('byval');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_InstanceXRec()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('global');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_SingleInstanceCodeunit()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('sicu');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_ValidateOnXRec()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('validate');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_CompoundAssign()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('compound');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_TryFunctionCodeunit()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('try');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Insert_CodeunitCodeField()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('cucode');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_OnAfterInsert_VarChangesXRec()
    var
        L: Record "NWC Line";
    begin
        NewLine(L);
        Log.SetMode('after');
        L.Insert(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Delete_OneHopMore()
    var
        L: Record "NWC Line";
    begin
        SeedLine(L);
        Log.SetMode('hop2');
        L.Delete(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_Delete_CodeField()
    var
        L: Record "NWC Line";
    begin
        SeedLine(L);
        Log.SetMode('code');
        L.Delete(true);
        Log.SetMode('');
    end;

    [Test]
    procedure A_OtherTable_VarChangesXRec()
    var
        L: Record "NWC Other Line";
    begin
        Log.Reset();
        L.DeleteAll(false);
        L."Doc No." := 'D1';
        L."Line No." := 10000;
        L.Description := 'CALLER';
        L.Quantity := 5;
        Log.SetMode('var');
        L.Insert(true);
        Log.SetMode('');
    end;

    // A control that passes on both binaries, so the app is compared: every chain test above keeps main's answer on the
    // stand-in tables.
    [Test]
    procedure Control_NoChain()
    var
        T: Text;
    begin
        T := 'NWC';
        if StrLen(T) <> 3 then
            Error('StrLen');
    end;
}

// Chain B in its own codeunit: a refused A neighbor above does not mark these tests (ran-after-refused-step).
codeunit 54881 "NWC B Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NWC Log";

    local procedure Expect(Want: Text)
    begin
        if Log.All() <> Want then
            Error('log %1, want %2', Log.All(), Want);
    end;

    local procedure SeedCust(var C: Record "NWC Cust")
    var
        Old: Record "NWC Cust";
    begin
        Log.Reset();
        Old.DeleteAll(false);
        C.Init();
        C."No." := 'C1';
        C.Name := 'OLDN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        Clear(C);
        C.Get('C1');
    end;

    [Test]
    procedure B_StandInCustomerTable18()
    var
        C: Record "NWC Cust";
    begin
        SeedCust(C);
        Log.SetMode('b');
        C.Validate("VAT Registration No.", 'NEWVAT');
        Log.SetMode('');
        Expect('C r=NEWVAT x=OLDVAT|OLDN;');
    end;

    [Test]
    procedure B_Validate_Twice()
    var
        C: Record "NWC Cust";
    begin
        SeedCust(C);
        Log.SetMode('b');
        C.Validate("VAT Registration No.", 'V1');
        C.Validate("VAT Registration No.", 'V2');
        Log.SetMode('');
        Expect('C r=V1 x=OLDVAT|OLDN;C r=V2 x=V1|OLDN;');
    end;

    [Test]
    procedure B_CountryFieldRaisesEvent()
    var
        C: Record "NWC Cust";
    begin
        SeedCust(C);
        Log.SetMode('b');
        C.Validate("Country Code", 'DE');
        Log.SetMode('');
    end;

    [Test]
    procedure B_OtherProcedureAndEvent()
    var
        C: Record "NWC Cust";
    begin
        SeedCust(C);
        Log.SetMode('b');
        C.Validate("Other No.", 'X');
        Log.SetMode('');
    end;

    [Test]
    procedure B_ValidateFromHelperCodeunit()
    var
        C: Record "NWC Cust";
        Helper: Codeunit "NWC Helper";
    begin
        SeedCust(C);
        Log.SetMode('b');
        Helper.ValidateVat(C, 'NEWVAT');
        Log.SetMode('');
    end;

    [Test]
    procedure B_SubscriberWritesRecFirst()
    var
        C: Record "NWC Cust";
    begin
        SeedCust(C);
        Log.SetMode('btouch');
        C.Validate("VAT Registration No.", 'NEWVAT');
        Log.SetMode('');
    end;

    [Test]
    procedure B_OtherTable()
    var
        C: Record "NWC Cust Two";
    begin
        Log.Reset();
        C.DeleteAll(false);
        C."No." := 'C1';
        C.Name := 'OLDN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        Log.SetMode('b');
        C.Validate("VAT Registration No.", 'NEWVAT');
        Log.SetMode('');
    end;
}

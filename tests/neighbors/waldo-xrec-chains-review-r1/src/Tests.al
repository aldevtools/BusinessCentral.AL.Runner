// Review round 1 of the xRec chains (al-runner issue 6924, corpus PR 1837) on Base Application's Sales Line and Customer.
// Three tests run a measured cell: served against Base Application, main's answer on the stand-in tables of deps/nwr-base.
// Every other test flips one fact the review named and keeps main's answer on both.
// A neighbor test only checks that its chain ran: its values are not measured.
codeunit 54901 "NWR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NWR Log";

    local procedure StartA()
    var
        SH: Record "Sales Header";
        SL: Record "Sales Line";
    begin
        Log.Reset();
        SL.SetFilter("Document No.", 'XWR*');
        SL.DeleteAll(false);
        SH.SetFilter("No.", 'XWR*');
        SH.DeleteAll(false);
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'XWR100';
        SH.Insert(false);
    end;

    local procedure NewLine(var SL: Record "Sales Line"; Desc: Text[50])
    begin
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'XWR100';
        SL."Line No." := 10000;
        SL.Type := SL.Type::"G/L Account";
        SL."No." := 'XWRGL';
        SL.Quantity := 5;
        SL."Description 2" := Desc;
    end;

    local procedure SeedLine(var SL: Record "Sales Line")
    begin
        NewLine(SL, 'OLD');
        SL.Insert(false);
        Clear(SL);
        SL.Get(SL."Document Type"::Order, 'XWR100', 10000);
    end;

    local procedure InsertIn(Mode: Text)
    var
        SL: Record "Sales Line";
    begin
        StartA();
        NewLine(SL, 'CALLER');
        Log.SetMode(Mode);
        SL.Insert(true);
        Log.SetMode('');
    end;

    local procedure StartB()
    var
        C: Record Customer;
    begin
        Log.Reset();
        C.SetFilter("No.", 'XWR*');
        C.DeleteAll(false);
    end;

    local procedure SeedCust(var C: Record Customer)
    begin
        C.Init();
        C."No." := 'XWR1';
        C.Name := 'OLDN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        Clear(C);
        C.Get('XWR1');
    end;

    local procedure ValidateIn(var C: Record Customer; Mode: Text)
    begin
        Log.SetMode(Mode);
        C.Validate("VAT Registration No.", 'NEWVAT');
        Log.SetMode('');
    end;

    local procedure Expect(Want: Text)
    var
        Got: Text;
        i: Integer;
    begin
        for i := 1 to Log.Count() do
            Got += Log.Line(i) + ';';
        if Got <> Want then
            Error('log %1, expected %2', Got, Want);
    end;

    local procedure ExpectRan()
    begin
        if Log.Count() = 0 then
            Error('the chain did not run');
    end;

    // Served: XRecChainsTests.al:344 A_Insert_VarChangesXRec.
    [Test]
    procedure A_Insert_VarChangesXRec()
    begin
        InsertIn('varchg');
        Expect('C x=98|P;T2 x=98|P||;');
    end;

    // Served: XRecChainsTests.al:322 A_Delete_CodeunitChangesCopy.
    [Test]
    procedure A_Delete_CodeunitChangesCopy()
    var
        SL: Record "Sales Line";
    begin
        StartA();
        SeedLine(SL);
        Log.SetMode('cuchg');
        SL.Delete(true);
        Log.SetMode('');
        Expect('C2 x=99|CU;C x=5|OLD;T2 x=5|OLD||;');
    end;

    [Test]
    procedure A_CodeunitInOtherApp()
    begin
        InsertIn('cuother');
        ExpectRan();
    end;

    [Test]
    procedure A_Insert_PublicFirstProcedure()
    begin
        InsertIn('pubvarchg');
        ExpectRan();
    end;

    [Test]
    procedure A_Insert_FlowFieldDecimal()
    begin
        InsertIn('varflow');
        ExpectRan();
    end;

    [Test]
    procedure A_Insert_ExtensionField()
    begin
        InsertIn('varext');
        ExpectRan();
    end;

    [Test]
    procedure A_Insert_OtherNormalField()
    begin
        InsertIn('vardesc');
        ExpectRan();
    end;

    // Served: XRecChainsTests.al:406 B_Validate_AfterGet.
    [Test]
    procedure B_Validate_AfterGet()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        ValidateIn(C, 'b');
        Expect('C r=NEWVAT x=OLDVAT|OLDN;');
    end;

    [Test]
    procedure B_ExtAndCodeunitInDifferentApps()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        ValidateIn(C, 'bother');
        ExpectRan();
    end;

    [Test]
    procedure B_ProcAssignsXRec()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        ValidateIn(C, 'bassign');
        ExpectRan();
    end;

    [Test]
    procedure B_CodeunitAssignsXRec()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        ValidateIn(C, 'bcuassign');
        ExpectRan();
    end;

    [Test]
    procedure B_TemporaryCustomer()
    var
        C: Record Customer temporary;
    begin
        StartB();
        C.Init();
        C."No." := 'XWR1';
        C.Name := 'OLDN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        ValidateIn(C, 'b');
        ExpectRan();
    end;

    [Test]
    procedure B_AfterFind()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        Clear(C);
        C."No." := 'XWR1';
        C.Find('=');
        ValidateIn(C, 'b');
        ExpectRan();
    end;

    [Test]
    procedure B_AfterFindFirst()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        Clear(C);
        C.SetRange("No.", 'XWR1');
        C.FindFirst();
        ValidateIn(C, 'b');
        ExpectRan();
    end;

    [Test]
    procedure B_FilteredAfterGet()
    var
        C: Record Customer;
    begin
        StartB();
        SeedCust(C);
        C.SetRange(Name, 'OLDN');
        ValidateIn(C, 'b');
        ExpectRan();
    end;

    // A control that passes on both binaries, so the app is compared: the triggers do nothing while the mode is empty.
    [Test]
    procedure Control_InsertWithoutChain()
    begin
        InsertIn('');
        Expect('');
    end;
}

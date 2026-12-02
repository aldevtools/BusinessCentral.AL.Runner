// Review of PR 9995 r1: layouts of the B, D, C and main app placement of corpus PR 1829 (XRecMsTablesTests.al) on stand-in
// tables of the measured ids. BC runs a trigger's extensions by app dependency, by object id inside an app (Many8/Many10,
// :637-738). The stand-ins are in app NXR A (published as "Microsoft", not Base Application's app id) and in partner app
// NXR B: the gate serves Base Application's tables only, by app id, so every row keeps main's answer. The served layouts
// are the Rust tests of crates/al-vm/tests/language/xrec_insert_delete_apps.rs on Base Application's app id.

codeunit 50010 "NXR Tests"
{
    Subtype = Test;

    // Two main-app extensions, each the only one of its app that declares its trigger, as in the cells, on a table 37 of
    // another app than Base Application.
    [Test]
    procedure MsTwoMainOneDeclaringEach_Insert()
    var
        R: Record "NXR Line";
        Log: Codeunit "NXR Log";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Expect(Log.Get(), 'M1=CALLER,B=CALLER,D=CALLER,C=CALLER,M2=CALLER,');
    end;

    // H3: IsTemporary on Rec on a table 27 of another app than Base Application, before the later triggers read xRec.
    [Test]
    procedure MsIsTemporary_Insert()
    var
        R: Record "NXR Item";
        Log: Codeunit "NXR Log";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Expect(Log.Get(), 'B=CALLER,D=CALLER,C=CALLER,M=CALLER,');
    end;

    // IsTemporary on Rec on a table 23 of a partner app (a measured id, no Base Application table).
    [Test]
    procedure PartnerIsTemporary_Insert()
    var
        R: Record "NXR Partner Vendor";
        Log: Codeunit "NXR Log";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Expect(Log.Get(), 'C=CALLER,M=CALLER,');
    end;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got %1, want %2', Actual, Wanted);
    end;
}

// The shapes that keep main's answer (not run), apart so the served rows above carry no ran-after-refused-step.
codeunit 50011 "NXR Kept Tests"
{
    Subtype = Test;

    // One main-app extension on a table 18 of another app than Base Application: main served it as Microsoft's Customer
    // (by id and publisher); the gate now reads Base Application's app id (recurring-findings item 25), so it refuses.
    [Test]
    procedure MsCustomerStandIn_Insert()
    var
        R: Record "NXR Customer";
        Log: Codeunit "NXR Log";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Expect(Log.Get(), 'M=CALLER,');
    end;

    // H1: two main-app extensions declare OnAfterInsert; no cell measures that.
    [Test]
    procedure MsTwoMainDeclaring_Insert()
    var
        R: Record "NXR Hdr";
        Log: Codeunit "NXR Log";
    begin
        Log.Reset();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Expect(Log.Get(), 'B=CALLER,D=CALLER,C=CALLER,M1=CALLER,M2=CALLER,');
    end;

    local procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got %1, want %2', Actual, Wanted);
    end;
}

// Review of PR 9995 r1: layouts of the B, D, C and main app placement of corpus PR 1829 (XRecMsTablesTests.al) on stand-in
// Microsoft tables. BC runs a trigger's extensions by app dependency, by object id inside an app (Many8/Many10, :637-738).

codeunit 50010 "NXR Tests"
{
    Subtype = Test;

    // Two main-app extensions, each the only one of its app that declares its trigger, as in the cells.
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

    // H3, the measured side: IsTemporary on Rec on a table of the cells, before the later triggers read xRec.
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

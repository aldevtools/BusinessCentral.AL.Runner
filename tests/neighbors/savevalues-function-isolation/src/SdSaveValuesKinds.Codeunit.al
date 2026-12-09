namespace ALLanguage.IsolationProbe;

// What a page with SaveValues = true shows at its next open after a test of the same codeunit stored values, per page
// type, source table, part, page extension, way to open and to close, and stored variable type (AL Runner issue 10450,
// PR 10477 fix round 1). Each codeunit is the five tests of "LT SD SaveValues Test Page" for one group:
// 1 stores 'va' and reads it in the same test, 2 opens after a passed test, 3 stores and commits, 4 opens after the
// committed test and again after an asserterror, 5 opens after that test.
// Measured on BC 27.5, 28.5 and 29.0 under a runner codeunit with TestIsolation = Function (runner 61300 here),
// standalone app, 2026-12-08: every test opened the page without the values of an earlier test. The request page
// keeps the value of its own test after the asserterror (RQ4). The ListPart's own variable is not stored (HV).
// Under TestIsolation = Codeunit the values survive between the tests of one codeunit (corpus
// SaveValuesAcrossCodeunits.al); a red row there is the measurement.
codeunit 55822 "LT SD SV Page Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [PageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Page Run")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.Run(Page::"LT SD SV Page Run");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R1_StoresAndReadsInSameTest()
    begin
        Expect('R1', Visit('va'), 'E=[] Cnt=0');
        Expect('R1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R2_AfterPassedTest()
    begin
        Expect('R2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R3_StoresAndCommits()
    begin
        Expect('R3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R4_AfterCommittedTestAndAsserterror()
    begin
        Expect('R4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('R4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure R5_AfterAsserterrorTest()
    begin
        Expect('R5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55823 "LT SD SV List"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV List";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure LT1_StoresAndReadsInSameTest()
    begin
        Expect('LT1', Visit('va'), 'E=[] Cnt=0');
        Expect('LT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure LT2_AfterPassedTest()
    begin
        Expect('LT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure LT3_StoresAndCommits()
    begin
        Expect('LT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure LT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('LT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('LT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure LT5_AfterAsserterrorTest()
    begin
        Expect('LT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55825 "LT SD SV List Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV List Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV List Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure LM1_StoresAndReadsInSameTest()
    begin
        Expect('LM1', Visit('va'), 'E=[] Cnt=0');
        Expect('LM1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure LM2_AfterPassedTest()
    begin
        Expect('LM2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure LM3_StoresAndCommits()
    begin
        Expect('LM3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure LM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('LM4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('LM4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure LM5_AfterAsserterrorTest()
    begin
        Expect('LM5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55826 "LT SD SV Worksheet"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Worksheet";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure WT1_StoresAndReadsInSameTest()
    begin
        Expect('WT1', Visit('va'), 'E=[] Cnt=0');
        Expect('WT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure WT2_AfterPassedTest()
    begin
        Expect('WT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure WT3_StoresAndCommits()
    begin
        Expect('WT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure WT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('WT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('WT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure WT5_AfterAsserterrorTest()
    begin
        Expect('WT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55828 "LT SD SV Navigate"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Navigate";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure NT1_StoresAndReadsInSameTest()
    begin
        Expect('NT1', Visit('va'), 'E=[] Cnt=0');
        Expect('NT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure NT2_AfterPassedTest()
    begin
        Expect('NT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure NT3_StoresAndCommits()
    begin
        Expect('NT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure NT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('NT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('NT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure NT5_AfterAsserterrorTest()
    begin
        Expect('NT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55856 "LT SD SV Navigate Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Navigate Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Navigate Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure NM1_StoresAndReadsInSameTest()
    begin
        Expect('NM1', Visit('va'), 'E=[] Cnt=0');
        Expect('NM1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure NM2_AfterPassedTest()
    begin
        Expect('NM2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure NM3_StoresAndCommits()
    begin
        Expect('NM3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure NM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('NM4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('NM4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure NM5_AfterAsserterrorTest()
    begin
        Expect('NM5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55857 "LT SD SV Confirm Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Confirm Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.Yes().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Confirm Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure CM1_StoresAndReadsInSameTest()
    begin
        Expect('CM1', Visit('va'), 'E=[] Cnt=0');
        Expect('CM1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure CM2_AfterPassedTest()
    begin
        Expect('CM2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure CM3_StoresAndCommits()
    begin
        Expect('CM3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure CM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('CM4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('CM4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure CM5_AfterAsserterrorTest()
    begin
        Expect('CM5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55858 "LT SD SV Document"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Document";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure DT1_StoresAndReadsInSameTest()
    begin
        Expect('DT1', Visit('va'), 'E=[] Cnt=0');
        Expect('DT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure DT2_AfterPassedTest()
    begin
        Expect('DT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure DT3_StoresAndCommits()
    begin
        Expect('DT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure DT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('DT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('DT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure DT5_AfterAsserterrorTest()
    begin
        Expect('DT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55860 "LT SD SV ListPlus"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV ListPlus";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure PT1_StoresAndReadsInSameTest()
    begin
        Expect('PT1', Visit('va'), 'E=[] Cnt=0');
        Expect('PT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure PT2_AfterPassedTest()
    begin
        Expect('PT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure PT3_StoresAndCommits()
    begin
        Expect('PT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure PT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('PT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('PT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure PT5_AfterAsserterrorTest()
    begin
        Expect('PT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55862 "LT SD SV Page Ext"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Page Ext";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value() + ' X=[' + TP.XC.Value() + ']';
        if V <> '' then begin
            TP.EC.SetValue(V);
            TP.XC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure XT1_StoresAndReadsInSameTest()
    begin
        Expect('XT1', Visit('va'), 'E=[] Cnt=0 X=[]');
        Expect('XT1b', Visit(''), 'E=[va] Cnt=1 X=[va]');
    end;

    [Test]
    procedure XT2_AfterPassedTest()
    begin
        Expect('XT2', Visit('vb'), 'E=[] Cnt=0 X=[]');
    end;

    [Test]
    procedure XT3_StoresAndCommits()
    begin
        Expect('XT3', Visit('vc'), 'E=[] Cnt=0 X=[]');
        Commit();
    end;

    [Test]
    procedure XT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('XT4', Visit('vd'), 'E=[] Cnt=0 X=[]');
        asserterror Error('x');
        Expect('XT4b', Visit(''), 'E=[] Cnt=0 X=[]');
    end;

    [Test]
    procedure XT5_AfterAsserterrorTest()
    begin
        Expect('XT5', Visit(''), 'E=[] Cnt=0 X=[]');
    end;
}

codeunit 55864 "LT SD SV Table Card"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Table Card";
        Seen: Text;
    begin
        EnsureRow();
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure TC1_StoresAndReadsInSameTest()
    begin
        Expect('TC1', Visit('va'), 'E=[] Cnt=0');
        Expect('TC1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure TC2_AfterPassedTest()
    begin
        Expect('TC2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TC3_StoresAndCommits()
    begin
        Expect('TC3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure TC4_AfterCommittedTestAndAsserterror()
    begin
        Expect('TC4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('TC4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TC5_AfterAsserterrorTest()
    begin
        Expect('TC5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55866 "LT SD SV Table Card Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Table Card Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        EnsureRow();
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Table Card Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TM1_StoresAndReadsInSameTest()
    begin
        Expect('TM1', Visit('va'), 'E=[] Cnt=0');
        Expect('TM1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TM2_AfterPassedTest()
    begin
        Expect('TM2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TM3_StoresAndCommits()
    begin
        Expect('TM3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('TM4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('TM4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TM5_AfterAsserterrorTest()
    begin
        Expect('TM5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55867 "LT SD SV Table List"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Table List";
        Seen: Text;
    begin
        EnsureRow();
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure TL1_StoresAndReadsInSameTest()
    begin
        Expect('TL1', Visit('va'), 'E=[] Cnt=0');
        Expect('TL1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure TL2_AfterPassedTest()
    begin
        Expect('TL2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TL3_StoresAndCommits()
    begin
        Expect('TL3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure TL4_AfterCommittedTestAndAsserterror()
    begin
        Expect('TL4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('TL4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TL5_AfterAsserterrorTest()
    begin
        Expect('TL5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55869 "LT SD SV Table List Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Table List Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        EnsureRow();
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Table List Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TN1_StoresAndReadsInSameTest()
    begin
        Expect('TN1', Visit('va'), 'E=[] Cnt=0');
        Expect('TN1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TN2_AfterPassedTest()
    begin
        Expect('TN2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TN3_StoresAndCommits()
    begin
        Expect('TN3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TN4_AfterCommittedTestAndAsserterror()
    begin
        Expect('TN4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('TN4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure TN5_AfterAsserterrorTest()
    begin
        Expect('TN5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55888 "LT SD SV Part Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Part Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        EnsureRow();
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Part Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HM1_StoresAndReadsInSameTest()
    begin
        Expect('HM1', Visit('va'), 'E=[] Cnt=0');
        Expect('HM1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HM2_AfterPassedTest()
    begin
        Expect('HM2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HM3_StoresAndCommits()
    begin
        Expect('HM3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('HM4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('HM4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HM5_AfterAsserterrorTest()
    begin
        Expect('HM5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55889 "LT SD SV Part Var Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Part Var Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value() + ' P=[' + TP.Lines.PC.Value() + ']';
        if V <> '' then begin
            TP.EC.SetValue(V);
            TP.Lines.PC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        EnsureRow();
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Part Var Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HV1_StoresAndReadsInSameTest()
    begin
        Expect('HV1', Visit('va'), 'E=[] Cnt=0 P=[]');
        Expect('HV1b', Visit(''), 'E=[va] Cnt=1 P=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HV2_AfterPassedTest()
    begin
        Expect('HV2', Visit('vb'), 'E=[] Cnt=0 P=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HV3_StoresAndCommits()
    begin
        Expect('HV3', Visit('vc'), 'E=[] Cnt=0 P=[]');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HV4_AfterCommittedTestAndAsserterror()
    begin
        Expect('HV4', Visit('vd'), 'E=[] Cnt=0 P=[]');
        asserterror Error('x');
        Expect('HV4b', Visit(''), 'E=[] Cnt=0 P=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure HV5_AfterAsserterrorTest()
    begin
        Expect('HV5', Visit(''), 'E=[] Cnt=0 P=[]');
    end;
}

codeunit 55890 "LT SD SV Part"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Part";
        Seen: Text;
    begin
        EnsureRow();
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure HT1_StoresAndReadsInSameTest()
    begin
        Expect('HT1', Visit('va'), 'E=[] Cnt=0');
        Expect('HT1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure HT2_AfterPassedTest()
    begin
        Expect('HT2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure HT3_StoresAndCommits()
    begin
        Expect('HT3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure HT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('HT4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('HT4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure HT5_AfterAsserterrorTest()
    begin
        Expect('HT5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55892 "LT SD SV Close"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Close";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.Close();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure CL1_StoresAndReadsInSameTest()
    begin
        Expect('CL1', Visit('va'), 'E=[] Cnt=0');
        Expect('CL1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure CL2_AfterPassedTest()
    begin
        Expect('CL2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure CL3_StoresAndCommits()
    begin
        Expect('CL3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure CL4_AfterCommittedTestAndAsserterror()
    begin
        Expect('CL4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('CL4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure CL5_AfterAsserterrorTest()
    begin
        Expect('CL5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55894 "LT SD SV Table Close"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure EnsureRow()
    var
        Row: Record "LT SD SV Row";
    begin
        if not Row.Get('A') then begin
            Row."Code" := 'A';
            Row.Insert();
        end;
    end;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Table Close";
        Seen: Text;
    begin
        EnsureRow();
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.Close();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure TX1_StoresAndReadsInSameTest()
    begin
        Expect('TX1', Visit('va'), 'E=[] Cnt=0');
        Expect('TX1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure TX2_AfterPassedTest()
    begin
        Expect('TX2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TX3_StoresAndCommits()
    begin
        Expect('TX3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure TX4_AfterCommittedTestAndAsserterror()
    begin
        Expect('TX4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('TX4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure TX5_AfterAsserterrorTest()
    begin
        Expect('TX5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55896 "LT SD SV Left Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Left Open";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure OP1_StoresAndReadsInSameTest()
    begin
        Expect('OP1', Visit('va'), 'E=[] Cnt=0');
        Expect('OP1b', Visit(''), 'E=[va] Cnt=1');
    end;

    [Test]
    procedure OP2_AfterPassedTest()
    begin
        Expect('OP2', Visit('vb'), 'E=[] Cnt=0');
    end;

    [Test]
    procedure OP3_StoresAndCommits()
    begin
        Expect('OP3', Visit('vc'), 'E=[] Cnt=0');
        Commit();
    end;

    [Test]
    procedure OP4_AfterCommittedTestAndAsserterror()
    begin
        Expect('OP4', Visit('vd'), 'E=[] Cnt=0');
        asserterror Error('x');
        Expect('OP4b', Visit(''), 'E=[] Cnt=0');
    end;

    [Test]
    procedure OP5_AfterAsserterrorTest()
    begin
        Expect('OP5', Visit(''), 'E=[] Cnt=0');
    end;
}

codeunit 55801 "LT SD SV Request Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [RequestPageHandler]
    procedure Hd(var TP: TestRequestPage "LT SD SV Report")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + ']';
        if V <> '' then begin
            TP.EC.SetValue(V);
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Report.Run(Report::"LT SD SV Report", true);
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure RQ1_StoresAndReadsInSameTest()
    begin
        Expect('RQ1', Visit('va'), 'E=[]');
        Expect('RQ1b', Visit(''), 'E=[va]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure RQ2_AfterPassedTest()
    begin
        Expect('RQ2', Visit('vb'), 'E=[]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure RQ3_StoresAndCommits()
    begin
        Expect('RQ3', Visit('vc'), 'E=[]');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure RQ4_AfterCommittedTestAndAsserterror()
    begin
        Expect('RQ4', Visit('vd'), 'E=[]');
        asserterror Error('x');
        Expect('RQ4b', Visit(''), 'E=[vd]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure RQ5_AfterAsserterrorTest()
    begin
        Expect('RQ5', Visit(''), 'E=[]');
    end;
}

codeunit 55802 "LT SD SV Types"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Types";
        Seen: Text;
    begin
        TP.OpenEdit();
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value() +
              ' T=[' + TP.BoC.Value() + ';' + TP.InC.Value() + ';' + TP.DeC.Value() + ';' + TP.DaC.Value() + ';' +
              TP.OpC.Value() + ';' + TP.EnC.Value() + ';' + TP.CoC.Value() + ']';
        if V <> '' then begin
            TP.EC.SetValue(V);
            TP.BoC.SetValue(true);
            TP.InC.SetValue(7);
            TP.DeC.SetValue(1.5);
            TP.DaC.SetValue(DMY2Date(3, 2, 2025));
            TP.OpC.SetValue('b');
            TP.EnC.SetValue('B');
            TP.CoC.SetValue('K1');
        end;
        TP.OK().Invoke();
        exit(Seen);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    procedure VT1_StoresAndReadsInSameTest()
    begin
        Expect('VT1', Visit('va'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        Expect('VT1b', Visit(''), 'E=[va] Cnt=1 T=[Yes;7;1.50;2/3/2025;b;B;K1]');
    end;

    [Test]
    procedure VT2_AfterPassedTest()
    begin
        Expect('VT2', Visit('vb'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;

    [Test]
    procedure VT3_StoresAndCommits()
    begin
        Expect('VT3', Visit('vc'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        Commit();
    end;

    [Test]
    procedure VT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('VT4', Visit('vd'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        asserterror Error('x');
        Expect('VT4b', Visit(''), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;

    [Test]
    procedure VT5_AfterAsserterrorTest()
    begin
        Expect('VT5', Visit(''), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;
}

codeunit 55804 "LT SD SV Types Modal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Text;
        SeenG: Text;

    [ModalPageHandler]
    procedure Hd(var TP: TestPage "LT SD SV Types Modal")
    var
        V: Text;
    begin
        V := Want;
        SeenG := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value() +
              ' T=[' + TP.BoC.Value() + ';' + TP.InC.Value() + ';' + TP.DeC.Value() + ';' + TP.DaC.Value() + ';' +
              TP.OpC.Value() + ';' + TP.EnC.Value() + ';' + TP.CoC.Value() + ']';
        if V <> '' then begin
            TP.EC.SetValue(V);
            TP.BoC.SetValue(true);
            TP.InC.SetValue(7);
            TP.DeC.SetValue(1.5);
            TP.DaC.SetValue(DMY2Date(3, 2, 2025));
            TP.OpC.SetValue('b');
            TP.EnC.SetValue('B');
            TP.CoC.SetValue('K1');
        end;
        TP.OK().Invoke();
    end;

    local procedure Visit(V: Text): Text
    begin
        Want := V;
        SeenG := '(handler not called)';
        Page.RunModal(Page::"LT SD SV Types Modal");
        exit(SeenG);
    end;

    local procedure Expect(Cell: Text; Observed: Text; Expected: Text)
    begin
        if Observed <> Expected then
            Error('%1: the page opened with %2, expected %3', Cell, Observed, Expected);
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure VM1_StoresAndReadsInSameTest()
    begin
        Expect('VM1', Visit('va'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        Expect('VM1b', Visit(''), 'E=[va] Cnt=1 T=[Yes;7;1.50;2/3/2025;b;B;K1]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure VM2_AfterPassedTest()
    begin
        Expect('VM2', Visit('vb'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure VM3_StoresAndCommits()
    begin
        Expect('VM3', Visit('vc'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure VM4_AfterCommittedTestAndAsserterror()
    begin
        Expect('VM4', Visit('vd'), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
        asserterror Error('x');
        Expect('VM4b', Visit(''), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;

    [Test]
    [HandlerFunctions('Hd')]
    procedure VM5_AfterAsserterrorTest()
    begin
        Expect('VM5', Visit(''), 'E=[] Cnt=0 T=[No;0;0.00;;a;A;]');
    end;
}

namespace ALLanguage.IsolationProbe;

// The TestPage cells of SdSaveValuesKinds.Codeunit.al with RequiredTestIsolation = Function, run by the default
// runner (AL Runner issue 10450, PR 10477 fix round 1). A codeunit with a handler function does not run through the
// TestRunnerHub, so the handler groups have no copy here.
// Measured on BC 28.5 and 29.0 (standalone app, 2026-12-08): every test opened the page without the values of an
// earlier test. In the two OnRun groups the codeunit's OnRun stores 'vo' first: every test then opens with 'vo', also
// after a test that stored another value and committed. Under a runner codeunit with TestIsolation = Function BC
// gives no test result for a codeunit whose OnRun opens a TestPage (27.5, 28.5, 29.0), so the OnRun groups exist
// only here.
codeunit 55824 "LT SD SV List Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV List Req";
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

codeunit 55827 "LT SD SV Worksheet Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Worksheet Req";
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

codeunit 55829 "LT SD SV Navigate Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Navigate Req";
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

codeunit 55859 "LT SD SV Document Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Document Req";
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

codeunit 55861 "LT SD SV ListPlus Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV ListPlus Req";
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

codeunit 55863 "LT SD SV Page Ext Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Page Ext Req";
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

codeunit 55865 "LT SD SV Table Card Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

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
        TP: TestPage "LT SD SV Table Card Req";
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

codeunit 55868 "LT SD SV Table List Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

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
        TP: TestPage "LT SD SV Table List Req";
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

codeunit 55891 "LT SD SV Part Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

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
        TP: TestPage "LT SD SV Part Req";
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

codeunit 55893 "LT SD SV Close Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Close Req";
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

codeunit 55895 "LT SD SV Table Close Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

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
        TP: TestPage "LT SD SV Table Close Req";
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

codeunit 55897 "LT SD SV Left Open Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Left Open Req";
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

codeunit 55898 "LT SD SV OnRun Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        Visit('vo');
    end;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV OnRun Req";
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
    procedure ON1_StoresAndReadsInSameTest()
    begin
        Expect('ON1', Visit('va'), 'E=[vo] Cnt=1');
        Expect('ON1b', Visit(''), 'E=[va] Cnt=2');
    end;

    [Test]
    procedure ON2_AfterPassedTest()
    begin
        Expect('ON2', Visit('vb'), 'E=[vo] Cnt=1');
    end;

    [Test]
    procedure ON3_StoresAndCommits()
    begin
        Expect('ON3', Visit('vc'), 'E=[vo] Cnt=1');
        Commit();
    end;

    [Test]
    procedure ON4_AfterCommittedTestAndAsserterror()
    begin
        Expect('ON4', Visit('vd'), 'E=[vo] Cnt=1');
        asserterror Error('x');
        Expect('ON4b', Visit(''), 'E=[vo] Cnt=1');
    end;

    [Test]
    procedure ON5_AfterAsserterrorTest()
    begin
        Expect('ON5', Visit(''), 'E=[vo] Cnt=1');
    end;
}

codeunit 55800 "LT SD SV Table OnRun Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        Visit('vo');
    end;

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
        TP: TestPage "LT SD SV Table OnRun Req";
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
    procedure OT1_StoresAndReadsInSameTest()
    begin
        Expect('OT1', Visit('va'), 'E=[vo] Cnt=1');
        Expect('OT1b', Visit(''), 'E=[va] Cnt=2');
    end;

    [Test]
    procedure OT2_AfterPassedTest()
    begin
        Expect('OT2', Visit('vb'), 'E=[vo] Cnt=1');
    end;

    [Test]
    procedure OT3_StoresAndCommits()
    begin
        Expect('OT3', Visit('vc'), 'E=[vo] Cnt=1');
        Commit();
    end;

    [Test]
    procedure OT4_AfterCommittedTestAndAsserterror()
    begin
        Expect('OT4', Visit('vd'), 'E=[vo] Cnt=1');
        asserterror Error('x');
        Expect('OT4b', Visit(''), 'E=[vo] Cnt=1');
    end;

    [Test]
    procedure OT5_AfterAsserterrorTest()
    begin
        Expect('OT5', Visit(''), 'E=[vo] Cnt=1');
    end;
}

codeunit 55803 "LT SD SV Types Req"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    local procedure Visit(V: Text): Text
    var
        TP: TestPage "LT SD SV Types Req";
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

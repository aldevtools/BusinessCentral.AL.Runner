using System.TestTools.TestRunner;

// Neighbors of the fix for al-runner issue 10450: a page with SaveValues = true keeps no stored value into the next test under
// TestIsolation = Function. Written for this app, no code copied from the corpus or from Microsoft. Each test expects what BC
// shows (corpus probe PR 2030): the page opens fresh. A test that fails on both binaries is a shape this fix leaves as main had it.
page 50100 "SV Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) {
        field(EC; EV) { ApplicationArea = All; trigger OnValidate() begin Cnt += 1; end; }
        field(CntC; Cnt) { ApplicationArea = All; Editable = false; }
    } }
    var EV: Text[30]; Cnt: Integer;
}

page 50101 "SV Dialog"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    layout { area(Content) {
        field(EC; EV) { ApplicationArea = All; trigger OnValidate() begin Cnt += 1; end; }
        field(CntC; Cnt) { ApplicationArea = All; Editable = false; }
    } }
    var EV: Text[30]; Cnt: Integer;
}

report 50102 "SV Report"
{
    ProcessingOnly = true;
    UsageCategory = None;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(RV; RVar) { ApplicationArea = All; } } }
    }
    var RVar: Text[30];
}

codeunit 50110 "SV Lib"
{
    SingleInstance = true;
    procedure OpenCard(CloseHow: Text): Text
    var
        TP: TestPage "SV Card";
        Before: Text;
    begin
        TP.OpenEdit();
        Before := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        TP.EC.SetValue('a');
        if CloseHow = 'Close' then
            TP.Close()
        else
            TP.OK().Invoke();
        exit(Before);
    end;

    procedure Fresh(Observed: Text)
    begin
        if Observed <> 'E=[] Cnt=0' then
            Error('opened with saved values: %1', Observed);
    end;

    procedure Seen(Value: Text; Set: Boolean): Text
    begin
        if Set then
            Stored := Value;
        exit(Stored);
    end;

    var Stored: Text;
}

// TestPage, the shapes the probe measures (corpus PR 2030, cells S1-S5).
codeunit 50111 "SV Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    

    var Lib: Codeunit "SV Lib";

    [Test] procedure S1_SetsAndPasses() begin Lib.OpenCard('OK'); end;
    [Test] procedure S2_AfterPassingTestStartsFresh() begin Lib.Fresh(Lib.OpenCard('OK')); end;
    [Test] procedure S3_SetsAndCommits() begin Lib.OpenCard('OK'); Commit(); end;
    [Test] procedure S4_AfterCommittedTestStartsFresh() begin Lib.Fresh(Lib.OpenCard('OK')); end;
    [Test] procedure S5_AsserterrorInSameTestKeepsFresh()
    begin
        Lib.Fresh(Lib.OpenCard('OK'));
        asserterror Error('x');
        Lib.Fresh(Lib.OpenCard('OK'));
    end;
}

// A modal page with a handler (cells M1-M5 of corpus PR 2030).
codeunit 50112 "SV Modal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    

    var Observed: Text;

    [ModalPageHandler]
    procedure DialogHandler(var TP: TestPage "SV Dialog")
    begin
        Observed := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value();
        TP.EC.SetValue('a');
        TP.OK().Invoke();
    end;

    local procedure Run(): Text
    begin
        Observed := '';
        Page.RunModal(Page::"SV Dialog");
        exit(Observed);
    end;

    local procedure Fresh(O: Text)
    begin
        if O <> 'E=[] Cnt=0' then
            Error('opened with saved values: %1', O);
    end;

    [Test] [HandlerFunctions('DialogHandler')] procedure M1_SetsAndPasses() begin Run(); end;
    [Test] [HandlerFunctions('DialogHandler')] procedure M2_AfterPassingTestStartsFresh() begin Fresh(Run()); end;
    [Test] [HandlerFunctions('DialogHandler')] procedure M3_SetsAndCommits() begin Run(); Commit(); end;
    [Test] [HandlerFunctions('DialogHandler')] procedure M4_AfterCommittedTestStartsFresh() begin Fresh(Run()); end;
}

// Neighbor: the page is closed with Close(), not OK: not measured, main's result.
codeunit 50113 "SV Close Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    

    var Lib: Codeunit "SV Lib";

    [Test] procedure N1_ClosedWithClose() begin Lib.OpenCard('Close'); end;
    [Test] procedure N2_AfterCloseStartsFresh() begin Lib.Fresh(Lib.OpenCard('Close')); end;
}

// Neighbor: the value was stored by OnRun, before the checkpoint: not measured, main's result.
codeunit 50114 "SV OnRun Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    

    var Lib: Codeunit "SV Lib";

    trigger OnRun() begin Lib.OpenCard('OK'); end;

    [Test] procedure O1_StoresAgain() begin Lib.Fresh(Lib.OpenCard('OK')); end;
    [Test] procedure O2_AfterTestStartsFresh() begin Lib.Fresh(Lib.OpenCard('OK')); end;
}

// Neighbor: a report's request page with SaveValues, not a page: not part of this fix, main's result.
codeunit 50115 "SV Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    

    var Lib: Codeunit "SV Lib";

    [RequestPageHandler]
    procedure RqHandler(var RP: TestRequestPage "SV Report")
    begin
        Lib.Seen(RP.RV.Value(), true);
        RP.RV.SetValue('r');
        RP.OK().Invoke();
    end;

    [Test] [HandlerFunctions('RqHandler')] procedure R1_RunsAndStores() begin Report.RunModal(Report::"SV Report"); end;
    [Test] [HandlerFunctions('RqHandler')]
    procedure R2_AfterTestRequestPageStartsFresh()
    begin
        Report.RunModal(Report::"SV Report");
        if Lib.Seen('', false) <> '' then Error('request page opened with a saved value: %1', Lib.Seen('', false));
    end;
}

codeunit 50190 "SV Runner Function"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Function;
    Permissions = tabledata "AL Test Suite" = rimd, tabledata "Test Method Line" = rimd;

    trigger OnRun()
    begin
        ALTestSuite.Get(Rec."Test Suite");
        CurrentTestMethodLine.Copy(Rec);
        TestRunnerMgt.RunTests(Rec);
    end;

    trigger OnBeforeTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    begin
        exit(TestRunnerMgt.PlatformBeforeTestRun(CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, ALTestSuite.Name, CurrentTestMethodLine.GetFilter("Line No.")));
    end;

    trigger OnAfterTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    begin
        TestRunnerMgt.PlatformAfterTestRun(CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, IsSuccess, ALTestSuite.Name, CurrentTestMethodLine.GetFilter("Line No."));
    end;

    var
        ALTestSuite: Record "AL Test Suite";
        CurrentTestMethodLine: Record "Test Method Line";
        TestRunnerMgt: Codeunit "Test Runner - Mgt";
}

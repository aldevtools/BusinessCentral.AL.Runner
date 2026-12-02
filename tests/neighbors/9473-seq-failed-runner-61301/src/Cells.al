// Neighbors of fix round 2 of runner PR 9982 (issue 9473): the failed test's reads under the probe's runner codeunit 61301
// (this app's own, flags.txt), which corpus PR 1827 and PR 1833 did not measure. A inserts a sequence, B runs the shape and
// fails, C reads it. Written for this app, no code copied from the corpus or from Microsoft.
using System.TestTools.TestRunner;

table 53430 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53430 "Z Lib"
{
    procedure Put(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure Init(N: Text)
    begin
        Put(N + '-INIT');
        Commit();
    end;

    procedure State(N: Text): Text
    begin
        if not NumberSequence.Exists(N) then
            exit('missing');
        exit(StrSubstNo('cur=%1', NumberSequence.Current(N)));
    end;

    procedure Shape(Kind: Text; N: Text)
    var
        R: Record "Z Row";
        RecRef: RecordRef;
    begin
        case Kind of
            'FindFirst':
                if R.FindFirst() then;
            'FindFirstTwice':
                begin
                    if R.FindFirst() then;
                    if R.FindFirst() then;
                end;
            'UpdLockFindFirst':
                begin
                    R.ReadIsolation(IsolationLevel::UpdLock);
                    if R.FindFirst() then;
                end;
            'FilterFindFirst':
                begin
                    R.SetFilter(K, N + '*');
                    if R.FindFirst() then;
                end;
            'FilterOnly':
                R.SetFilter(K, N + '*');
            'RangeFindLast':
                begin
                    R.SetRange(K, N + '-INIT');
                    if R.FindLast() then;
                end;
            'RangeFindFirst':
                begin
                    R.SetRange(K, N + '-INIT');
                    if R.FindFirst() then;
                end;
            'RefFindLast':
                begin
                    RecRef.Open(Database::"Z Row");
                    if RecRef.FindLast() then;
                    RecRef.Close();
                end;
            'RefFindFirstClose':
                begin
                    RecRef.Open(Database::"Z Row");
                    if RecRef.FindFirst() then;
                    RecRef.Close();
                end;
            'RefFindFirst':
                begin
                    RecRef.Open(Database::"Z Row");
                    if RecRef.FindFirst() then;
                end;
            'RefLoads':
                begin
                    RecRef.Open(Database::"Z Row");
                    RecRef.ReadIsolation(IsolationLevel::ReadUncommitted);
                    RecRef.SetLoadFields(1);
                    if RecRef.FindLast() then;
                    RecRef.Close();
                end;
        end;
    end;
}

// R1 Bare FindFirst: B runs the shape and fails, under the probe's runner 61301 (matched by id and name; PR 1827 and 1833 measured runner 130450).
codeunit 53431 "R1 Bare FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZR1');
        NumberSequence.Insert('ZR1', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FindFirst', 'ZR1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR1'));
    end;
}

// R2 Filter Only: B runs the shape and fails, under the probe's runner 61301 (matched by id and name; PR 1827 and 1833 measured runner 130450).
codeunit 53432 "R2 Filter Only"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZR2');
        NumberSequence.Insert('ZR2', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FilterOnly', 'ZR2');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR2'));
    end;
}

// R3 Ref FindFirst: B runs the shape and fails, under the probe's runner 61301 (matched by id and name; PR 1827 and 1833 measured runner 130450).
codeunit 53433 "R3 Ref FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZR3');
        NumberSequence.Insert('ZR3', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('RefFindFirstClose', 'ZR3');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR3'));
    end;
}

// R4 Record Write: B runs the shape and fails, under the probe's runner 61301 (matched by id and name; PR 1827 and 1833 measured runner 130450).
codeunit 53434 "R4 Record Write"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZR4');
        NumberSequence.Insert('ZR4', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZR4-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR4'));
    end;
}

codeunit 61301 "Isol Probe Runner Codeunit"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Codeunit;
    Permissions = tabledata "AL Test Suite" = rimd,
                  tabledata "Test Method Line" = rimd;

    trigger OnRun()
    begin
        ALTestSuite.Get(Rec."Test Suite");
        CurrentTestMethodLine.Copy(Rec);
        TestRunnerMgt.RunTests(Rec);
    end;

    trigger OnBeforeTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    begin
        exit(
          TestRunnerMgt.PlatformBeforeTestRun(
            CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, ALTestSuite.Name, CurrentTestMethodLine.GetFilter("Line No.")));
    end;

    trigger OnAfterTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    begin
        TestRunnerMgt.PlatformAfterTestRun(
          CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, IsSuccess, ALTestSuite.Name,
          CurrentTestMethodLine.GetFilter("Line No."));
    end;

    var
        ALTestSuite: Record "AL Test Suite";
        CurrentTestMethodLine: Record "Test Method Line";
        TestRunnerMgt: Codeunit "Test Runner - Mgt";
}

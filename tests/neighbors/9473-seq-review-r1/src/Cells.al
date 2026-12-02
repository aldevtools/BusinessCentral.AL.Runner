// Neighbors of review round 1 of runner PR 9982 (one owner for number sequences, issue 9473). Each codeunit: A inserts a
// sequence and runs the shape (A's first call writes an INIT row and commits, as the RC cells of corpus PRs 1827 and 1833
// do), B writes a row or runs the shape and fails, C reads the sequence (its error text is the reading). Written for this
// app, no code copied from the corpus or from Microsoft.
table 53400 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53400 "Z Lib"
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

// RF1: one FindFirst before the runner's commit: RC23 of corpus PR 1833.
codeunit 53401 "RF1 Runner FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF1');
        NumberSequence.Insert('ZRF1', 1, 1);
        L.Shape('FindFirst', 'ZRF1');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF1-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF1'));
    end;
}

// RF2: SetRange and FindLast before the runner's commit: no cell, main's answer.
codeunit 53402 "RF2 Runner Range FindLast"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF2');
        NumberSequence.Insert('ZRF2', 1, 1);
        L.Shape('RangeFindLast', 'ZRF2');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF2-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF2'));
    end;
}

// RF3: RecordRef Open, FindLast, Close before the runner's commit: no cell, main's answer.
codeunit 53403 "RF3 Runner Ref FindLast"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF3');
        NumberSequence.Insert('ZRF3', 1, 1);
        L.Shape('RefFindLast', 'ZRF3');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF3-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF3'));
    end;
}

// RF4: RecordRef ReadIsolation, SetLoadFields and FindLast before the runner's commit: no cell, main's answer.
codeunit 53404 "RF4 Runner Ref Loads"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF4');
        NumberSequence.Insert('ZRF4', 1, 1);
        L.Shape('RefLoads', 'ZRF4');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF4-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF4'));
    end;
}

// RF5: UpdLock and FindFirst before the runner's commit: no cell, main's answer.
codeunit 53405 "RF5 Runner UpdLock FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF5');
        NumberSequence.Insert('ZRF5', 1, 1);
        L.Shape('UpdLockFindFirst', 'ZRF5');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF5-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF5'));
    end;
}

// RF6: one SetFilter before the runner's commit: RC21 of corpus PR 1833.
codeunit 53406 "RF6 Runner Filter Only"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF6');
        NumberSequence.Insert('ZRF6', 1, 1);
        L.Shape('FilterOnly', 'ZRF6');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF6-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF6'));
    end;
}

// RF7: two FindFirst without a filter before the runner's commit: no cell (RC24 filters), main's answer.
codeunit 53407 "RF7 Runner FindFirst Twice"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF7');
        NumberSequence.Insert('ZRF7', 1, 1);
        L.Shape('FindFirstTwice', 'ZRF7');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF7-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF7'));
    end;
}

// RF8: RecordRef Open, FindFirst, Close before the runner's commit: RC5 of corpus PR 1827.
codeunit 53408 "RF8 Runner Ref FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF8');
        NumberSequence.Insert('ZRF8', 1, 1);
        L.Shape('RefFindFirstClose', 'ZRF8');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF8-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF8'));
    end;
}

// RF9: SetRange and FindFirst before the runner's commit: no cell (SetFilter only), main's answer.
codeunit 53409 "RF9 Runner Range FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZRF9');
        NumberSequence.Insert('ZRF9', 1, 1);
        L.Shape('RangeFindFirst', 'ZRF9');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZRF9-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZRF9'));
    end;
}

// BC1: FindFirst, then Commit() in the body: S1X of corpus PR 1572, BC 29 alone.
codeunit 53410 "BC1 Body FindFirst Commit"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZBC1');
        NumberSequence.Insert('ZBC1', 1, 1);
        L.Shape('FindFirst', 'ZBC1');
        Commit();
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZBC1-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZBC1'));
    end;
}

// BC2: UpdLock and FindFirst, then Commit(): S1Y of corpus PR 1572, BC 29 alone.
codeunit 53411 "BC2 Body UpdLock Commit"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZBC2');
        NumberSequence.Insert('ZBC2', 1, 1);
        L.Shape('UpdLockFindFirst', 'ZBC2');
        Commit();
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZBC2-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZBC2'));
    end;
}

// BC3: SetFilter and FindFirst, then Commit(): no cell, main's answer.
codeunit 53412 "BC3 Body Filter Commit"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZBC3');
        NumberSequence.Insert('ZBC3', 1, 1);
        L.Shape('FilterFindFirst', 'ZBC3');
        Commit();
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZBC3-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZBC3'));
    end;
}

// FF1: B runs one FindFirst and fails: RC27 of corpus PR 1833.
codeunit 53413 "FF1 Failed FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF1');
        NumberSequence.Insert('ZFF1', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FindFirst', 'ZFF1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF1'));
    end;
}

// FF2: B runs UpdLock and FindFirst and fails: no cell, main's answer.
codeunit 53414 "FF2 Failed UpdLock FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF2');
        NumberSequence.Insert('ZFF2', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('UpdLockFindFirst', 'ZFF2');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF2'));
    end;
}

// FF3: B runs SetFilter and FindFirst and fails: RC15 of PR 1827, RC25 of PR 1833.
codeunit 53415 "FF3 Failed Filter FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF3');
        NumberSequence.Insert('ZFF3', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FilterFindFirst', 'ZFF3');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF3'));
    end;
}

// FF4: B runs one SetFilter and fails: RC26 of corpus PR 1833.
codeunit 53416 "FF4 Failed Filter Only"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF4');
        NumberSequence.Insert('ZFF4', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FilterOnly', 'ZFF4');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF4'));
    end;
}

// FF5: B runs RecordRef Open and FindFirst without Close and fails: no cell, main's answer.
codeunit 53417 "FF5 Failed Ref No Close"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF5');
        NumberSequence.Insert('ZFF5', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('RefFindFirst', 'ZFF5');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF5'));
    end;
}

// FF6: B runs RecordRef Open, FindFirst, Close and fails: RC30 of corpus PR 1833.
codeunit 53418 "FF6 Failed Ref FindFirst"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF6');
        NumberSequence.Insert('ZFF6', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('RefFindFirstClose', 'ZFF6');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF6'));
    end;
}

// FF7: B runs two FindFirst and fails: no cell, main's answer.
codeunit 53419 "FF7 Failed FindFirst Twice"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZFF7');
        NumberSequence.Insert('ZFF7', 1, 1);
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Shape('FindFirstTwice', 'ZFF7');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZFF7'));
    end;
}

// DM1: A deletes a sequence that is not there: no change, head = main.
codeunit 53420 "DM1 Delete Missing"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Init('ZDM1');
        NumberSequence.Delete('ZDM1');
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZDM1-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZDM1'));
    end;
}

// OC1: A runs under TransactionModel None a codeunit whose OnRun inserts the sequence and writes; the run's end commits
// (not an AL Commit(), a guarded run or an isolated event's subscriber): no cell, main's answer.
codeunit 53421 "OC1 Maker"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Put('ZOC1-INIT');
        NumberSequence.Insert('ZOC1', 1, 1);
        L.Put('ZOC1-A');
    end;
}

codeunit 53422 "OC1 Run Under None"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Makes()
    begin
        Codeunit.Run(Codeunit::"OC1 Maker");
    end;

    [Test]
    procedure B_Fails()
    begin
        L.Put('ZOC1-B');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZOC1'));
    end;
}

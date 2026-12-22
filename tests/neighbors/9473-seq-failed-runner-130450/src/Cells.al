// Neighbors of fix round 2 of runner PR 9982 (issue 9473): the failed test's reads under Microsoft's runner 130450 on
// BcContainerHelper's route (flags.txt), where corpus PR 1827 and PR 1833 measured them; the control of
// 9473-seq-failed-runner-61301. A inserts a sequence, B runs the shape and fails, C reads it. Written for this app, no code
// copied from the corpus or from Microsoft.


table 53440 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53440 "Z Lib"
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

// R1 Bare FindFirst: B runs the shape and fails, under runner 130450.
codeunit 53441 "R1 Bare FindFirst"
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

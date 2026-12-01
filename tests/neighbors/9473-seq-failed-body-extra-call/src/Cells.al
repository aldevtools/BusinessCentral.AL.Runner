// Neighbors of fix round 11 (review of the PR of assumption sequence-committed-before-failure, al-testrun
// isolation/failed_test.rs committed_after_insert): what the failed test's own body calls after the Commit() of the earlier
// test. The failed tests of corpus PR 1713 (SqEarlierCommit.al EC-EF, SqTestPageAfterCommit.al TA-TM, SqCalledCommit.al
// CA-CR) write Records, run Pages and TestPages, run a codeunit by id guarded and raise an error there; one runs a codeunit by id on a record unguarded (CJ :710, F5); none calls IsolatedStorage, a
// session builtin, a DotNet method or runs a codeunit through a codeunit variable. Here a test inserts a sequence and commits, a failing test
// writes a Record, makes one extra call and raises an error, and the last test reads the sequence. Written for this app,
// no code copied from the corpus or from Microsoft.
table 53460 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

page 53460 "Z Page"
{
    PageType = Card;
    SourceTable = "Z Row";
}

codeunit 53460 "Z Lib"
{
    procedure Put(K: Text)
    var
        R: Record "Z Row";
    begin
        R.K := CopyStr(K, 1, 30);
        R.Insert();
    end;

    procedure Make(N: Text)
    begin
        NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
        Put(N + '-B1');
        Commit();
    end;

    procedure State(N: Text): Text
    begin
        if not NumberSequence.Exists(N) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(N), NumberSequence.Next(N)));
    end;
}

codeunit 53461 "Z Poster"
{
    TableNo = "Z Row";

    trigger OnRun()
    begin
    end;
}

dotnet
{
    assembly("mscorlib")
    {
        type("System.Text.StringBuilder"; ZSb) { }
    }
}

// F0: Control: only the write.
codeunit 53462 "F0 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF0');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
    begin
        L.Put('ZF0-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZF0-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF0'));
    end;
}

// F1: IsolatedStorage.Set.
codeunit 53463 "F1 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF1');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
    begin
        L.Put('ZF1-C1');
        IsolatedStorage.Set('ZF1', 'x');
        Page.Run(Page::"Z Page");
        L.Put('ZF1-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF1'));
    end;
}

// F2: UserId.
codeunit 53464 "F2 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF2');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
    begin
        L.Put('ZF2-C1');
        Me := UserId();
        Page.Run(Page::"Z Page");
        L.Put('ZF2-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF2'));
    end;
}

// F3: a DotNet call.
codeunit 53465 "F3 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF3');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
    begin
        L.Put('ZF3-C1');
        Sb := Sb.StringBuilder();
        Sb.Append('x');
        Page.Run(Page::"Z Page");
        L.Put('ZF3-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF3'));
    end;
}

// F4: Codeunit.Run through a codeunit variable on a record.
codeunit 53466 "F4 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF4');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
        Poster: Codeunit "Z Poster";
    begin
        L.Put('ZF4-C1');
        R.K := 'ZF4-R';
        Poster.Run(R);
        Page.Run(Page::"Z Page");
        L.Put('ZF4-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF4'));
    end;
}

// F5: Codeunit.Run by id on a record, unguarded (the shape of SqCalledCommit.al CJ).
codeunit 53467 "F5 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF5');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    var
        R: Record "Z Row";
        Sb: DotNet ZSb;
        Me: Text;
    begin
        L.Put('ZF5-C1');
        R.K := 'ZF5-R';
        Codeunit.Run(Codeunit::"Z Poster", R);
        Page.Run(Page::"Z Page");
        L.Put('ZF5-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF5'));
    end;
}


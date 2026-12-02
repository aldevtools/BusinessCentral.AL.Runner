// Neighbors of fix rounds 11 and 13 (review of the PR of assumption sequence-committed-before-failure, al-testrun
// isolation/failed_test.rs committed_after_insert): what a test body calls after the Commit() of the earlier test. The
// failed tests of corpus PR 1713 (SqEarlierCommit.al EC-EF, SqTestPageAfterCommit.al TA-TM, SqCalledCommit.al CA-CR) write
// Records, run Pages and TestPages and raise an error of a text there; one runs a codeunit by id on a record unguarded (CJ
// :710, F5). A test that passes between them (EB :105) runs a codeunit through a codeunit variable, guarded and without a
// record, then calls GetLastErrorText() and ClearLastError() (SqMixedAccessFixture.al:486-488, F7). None calls
// IsolatedStorage, a session builtin or a DotNet method, runs a codeunit by id guarded or through a codeunit variable on a
// record, or raises an ErrorInfo. Here a test inserts a sequence and commits, a failing test writes a Record, makes one
// extra call and raises an error, and the last test reads the sequence. Written for this app, no code copied from the
// corpus or from Microsoft.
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

// A codeunit without TableNo that writes a row and ends with Error('').
codeunit 53470 "Z Engine"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Put('ZE-RUN');
        Error('');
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


// F6: Codeunit.Run by id without a record, guarded, in the failed test's body after the Commit(). No cell runs this there.
codeunit 53471 "F6 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF6');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        if Codeunit.Run(Codeunit::"Z Engine") then;
        L.Put('ZF6-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZF6-C2');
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
        Error('OBS %1', L.State('ZF6'));
    end;
}

// F7: the posting preview form of SqEarlierCommit.al EB (EBb, through SqMixedAccessFixture.al RunPreview) in a test that
// passes between the Commit() and the failed test: a guarded run through a codeunit variable without a record, whose OnRun
// ends with Error(''), then GetLastErrorText() and ClearLastError().
codeunit 53472 "F7 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        Pv: Text;

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZF7');
    end;

    [Test]
    procedure B_PreviewPasses()
    var
        Engine: Codeunit "Z Engine";
        Ok: Boolean;
    begin
        Ok := Engine.Run();
        Pv := Format(Ok) + ':' + GetLastErrorText();
        ClearLastError();
        L.Put('ZF7-D1');
    end;

    [Test]
    procedure C_WritesFails()
    begin
        L.Put('ZF7-C1');
        Commit();
        L.Put('ZF7-C2');
        Error('C deliberate');
    end;

    [Test]
    procedure D_Reads()
    begin
        Error('OBS %1', L.State('ZF7'));
    end;
}

// F8: Error of an ErrorInfo raises the failure of the failed test's body. The ErrorInfo is made before the sequence's insert,
// so no ErrorInfo method runs after the Commit(). Every cell fails with Error('<text>').
codeunit 53473 "F8 Body Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        EI: ErrorInfo;

    [Test]
    procedure A_Inserts()
    begin
        EI := ErrorInfo.Create('B deliberate');
        L.Make('ZF8');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZF8-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZF8-C2');
        Error(EI);
    end;

    [PageHandler]
    procedure Close(var P: TestPage "Z Page")
    begin
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZF8'));
    end;
}

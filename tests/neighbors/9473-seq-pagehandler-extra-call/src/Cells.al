// Neighbors of fix round 10 (Copilot comment on the PR of assumption sequence-committed-before-failure, al-vm
// sequence_start/side_code.rs): what a [PageHandler] does after the Commit(). The only handler of the cells, EG of corpus
// PR 1713 SqEarlierCommit.al :536, closes its page. Here a test inserts a sequence and commits, a later failing test runs
// a page whose handler closes it and also calls a builtin, and the last test reads the sequence. Written for this app, no
// code copied from the corpus or from Microsoft.
table 53450 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

page 53450 "Z Page"
{
    PageType = Card;
    SourceTable = "Z Row";
}

codeunit 53450 "Z Lib"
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

// PH1: the handler closes its page (EG), the control, served.
codeunit 53451 "PH1 Close Only"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH1');
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZPH1-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH1-C2');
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
        Error('OBS %1', L.State('ZPH1'));
    end;
}

// PH2: the handler sets IsolatedStorage, then closes.
codeunit 53452 "PH2 IsolatedStorage"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH2');
    end;

    [Test]
    [HandlerFunctions('SetAndClose')]
    procedure B_WritesFails()
    begin
        L.Put('ZPH2-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH2-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure SetAndClose(var P: TestPage "Z Page")
    begin
        IsolatedStorage.Set('ZPH2', 'x');
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPH2'));
    end;
}

// PH3: the handler calls a session builtin (UserId), then closes.
codeunit 53453 "PH3 Session Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH3');
    end;

    [Test]
    [HandlerFunctions('CallAndClose')]
    procedure B_WritesFails()
    var
        Me: Text;
    begin
        L.Put('ZPH3-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH3-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure CallAndClose(var P: TestPage "Z Page")
    var
        Me: Text;
    begin
        Me := UserId();
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPH3'));
    end;
}

// PH4: the handler calls a builtin of a kind the stretch does not reach (Sleep), then closes.
codeunit 53454 "PH4 Builtin Kind"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH4');
    end;

    [Test]
    [HandlerFunctions('SleepAndClose')]
    procedure B_WritesFails()
    begin
        L.Put('ZPH4-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH4-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure SleepAndClose(var P: TestPage "Z Page")
    begin
        Sleep(1);
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPH4'));
    end;
}

// PH5: the handler reads a Record (no write), then closes.
codeunit 53455 "PH5 Record Read"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH5');
    end;

    [Test]
    [HandlerFunctions('ReadAndClose')]
    procedure B_WritesFails()
    begin
        L.Put('ZPH5-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH5-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure ReadAndClose(var P: TestPage "Z Page")
    var
        R: Record "Z Row";
    begin
        if R.FindFirst() then;
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPH5'));
    end;
}

// PH6: the handler calls NumberSequence.Next, then closes.
codeunit 53457 "PH6 Sequence Call"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        L.Make('ZPH6');
    end;

    [Test]
    [HandlerFunctions('CallAndClose')]
    procedure B_WritesFails()
    begin
        L.Put('ZPH6-C1');
        Page.Run(Page::"Z Page");
        L.Put('ZPH6-C2');
        Error('B deliberate');
    end;

    [PageHandler]
    procedure CallAndClose(var P: TestPage "Z Page")
    begin
        NumberSequence.Next('ZPH6');
        P.Close();
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPH6'));
    end;
}

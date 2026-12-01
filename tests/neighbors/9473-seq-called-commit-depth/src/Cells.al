// Neighbors of fix round 6 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// measured_commit): the frame depth of the Commit() that ends the insert's transaction. The cells of corpus PR 1713,
// commit 73d16905c, SqCalledCommit.al measure the depths 1, 2, 3, 4 and 7 outside a guarded run (the test method's own
// frame counted), 7 and 9 inside one guarded run. In each codeunit an earlier test makes the sequence and commits through
// a chain, a test writes a row and fails, and the last test reads the sequence (its error text is the reading). Written
// for this app, no code copied from the corpus or from Microsoft.
table 53200 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53200 "Z Lib"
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
    end;

    procedure State(N: Text): Text
    begin
        if not NumberSequence.Exists(N) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(N), NumberSequence.Next(N)));
    end;
}

// Down(Levels) calls itself Levels times, then commits: Down(n) puts n + 1 frames on the stack.
codeunit 53201 "Z Chain"
{
    procedure Down(Levels: Integer)
    begin
        if Levels = 0 then
            Commit()
        else
            Down(Levels - 1);
    end;
}

codeunit 53202 "Z Run Down 1"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(1);
    end;
}

codeunit 53203 "Z Run Down 2"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(2);
    end;
}

codeunit 53204 "Z Run Down 3"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(3);
    end;
}

// A guarded run whose OnRun commits three procedure calls down (the Commit() at depth 5), with no row written after.
codeunit 53205 "Z Guarded Down"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(2);
    end;
}

// D3: three procedure calls below the body: depth 4 (as CC).
codeunit 53210 "D3 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZD3');
        C.Down(2);
        L.Put('D3-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZD3-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZD3'));
    end;
}

// D4: four procedure calls below the body: depth 5, no cell.
codeunit 53211 "D4 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZD4');
        C.Down(3);
        L.Put('D4-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZD4-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZD4'));
    end;
}

// D5: five procedure calls below the body: depth 6, no cell.
codeunit 53212 "D5 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZD5');
        C.Down(4);
        L.Put('D5-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZD5-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZD5'));
    end;
}

// D6: six procedure calls below the body: depth 7 (CD has it with a Codeunit.Run in the chain).
codeunit 53213 "D6 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZD6');
        C.Down(5);
        L.Put('D6-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZD6-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZD6'));
    end;
}

// R3: Codeunit.Run into a chain of two: depth 4 (as CL, CR).
codeunit 53214 "R3 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZR3');
        Codeunit.Run(Codeunit::"Z Run Down 1");
        L.Put('R3-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZR3-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR3'));
    end;
}

// R4: Codeunit.Run into a chain of three: depth 5, no cell.
codeunit 53215 "R4 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZR4');
        Codeunit.Run(Codeunit::"Z Run Down 2");
        L.Put('R4-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZR4-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR4'));
    end;
}

// R5: Codeunit.Run into a chain of four: depth 6, no cell.
codeunit 53216 "R5 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZR5');
        Codeunit.Run(Codeunit::"Z Run Down 3");
        L.Put('R5-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZR5-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR5'));
    end;
}

// G5: a guarded Codeunit.Run into a chain of three: depth 5 then the run's end at 1, no cell.
codeunit 53217 "G5 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";
        C: Codeunit "Z Chain";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZG5');
        if Codeunit.Run(Codeunit::"Z Guarded Down") then;
        L.Put('G5-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZG5-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZG5'));
    end;
}

// Neighbors of fix rounds 6 to 9 of assumption sequence-committed-before-failure (al-testrun isolation/failed_test.rs
// measured_commit): the frame sequence (procedure P or Codeunit.Run's OnRun R, from the body down) of the Commit() that ends
// the insert's transaction. The cells of corpus PR 1713, commit 73d16905c, SqCalledCommit.al measure P, PP, PPP, PPPP, PPRP,
// PPPR and PPPRPPP outside a guarded run, PPPRPPP and PPPRPRPPP inside one guarded run. In each codeunit an earlier test makes the sequence and commits through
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

// A Commit() directly in the OnRun, and one procedure below it.
codeunit 53206 "Z Run Commit"
{
    trigger OnRun()
    begin
        Commit();
    end;
}

codeunit 53207 "Z Run Down 0"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(0);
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

codeunit 53208 "Z Run Down 4"
{
    trigger OnRun()
    var
        C: Codeunit "Z Chain";
    begin
        C.Down(4);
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

// D6: six procedure calls below the body: depth 7 with no Codeunit.Run (CD has depth 7 only with one): main's answer.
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

// R3: Codeunit.Run from the body into a chain of two: depth 4 with the Run first (PRPP; CL is PPRP, CR is PPPR): main's answer.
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

// R7: Codeunit.Run from the body into a chain of five: depth 7 with the Run first (PRPPPPP; CD-CK are PPPRPPP): main's answer.
codeunit 53220 "R7 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZR7');
        Codeunit.Run(Codeunit::"Z Run Down 4");
        L.Put('R7-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZR7-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR7'));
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

// U1: Codeunit.Run from the body, the OnRun commits: depth 2 with one run frame (CA has depth 2 only with none): main's answer.
codeunit 53218 "U1 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZU1');
        Codeunit.Run(Codeunit::"Z Run Commit");
        L.Put('U1-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZU1-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZU1'));
    end;
}

// R2: Codeunit.Run into one procedure that commits: depth 3 with one run frame (CN has depth 3 only with none): main's answer.
codeunit 53219 "R2 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Makes()
    begin
        L.Make('ZR2');
        Codeunit.Run(Codeunit::"Z Run Down 0");
        L.Put('R2-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZR2-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZR2'));
    end;
}

// Frames that are no procedure and no codeunit OnRun, still open at the Commit() because they were entered before the
// insert (a trigger other than a codeunit's OnRun, a handler, a page routine; no cell has one): main's answer.
// TG1: a table's OnInsert trigger takes the sequence, writes a row and commits.
table 53201 "Z Trigger Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        L: Codeunit "Z Lib";
    begin
        NumberSequence.Insert('ZTG1', 1, 1);
        NumberSequence.Next('ZTG1');
        L.Put('TG1-B1');
        Commit();
    end;
}

codeunit 53221 "TG1 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    var
        T: Record "Z Trigger Row";
    begin
        T.K := 'TG1';
        T.Insert(true);
        L.Put('TG1-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZTG1-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZTG1'));
    end;
}

// HG1: a MessageHandler takes the sequence, writes a row and commits.
codeunit 53222 "HG1 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    [HandlerFunctions('InsertAndCommit')]
    procedure A_Inserts()
    begin
        Message('go');
        L.Put('HG1-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZHG1-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZHG1'));
    end;

    [MessageHandler]
    procedure InsertAndCommit(Msg: Text[1024])
    begin
        NumberSequence.Insert('ZHG1', 1, 1);
        NumberSequence.Next('ZHG1');
        L.Put('HG1-B1');
        Commit();
    end;
}

// PG1: the OnOpenPage of a Card page takes the sequence, writes a row and commits.
page 53200 "Z Seq Card"
{
    PageType = Card;
    SourceTable = "Z Row";

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { }
        }
    }

    trigger OnOpenPage()
    var
        L: Codeunit "Z Lib";
    begin
        NumberSequence.Insert('ZPG1', 1, 1);
        NumberSequence.Next('ZPG1');
        L.Put('PG1-B1');
        Commit();
    end;
}

codeunit 53223 "PG1 Depth"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Opens()
    var
        TP: TestPage "Z Seq Card";
    begin
        TP.OpenView();
        TP.Close();
        L.Put('PG1-B2');
    end;

    [Test]
    procedure B_WritesFails()
    begin
        L.Put('ZPG1-C1');
        Error('B deliberate');
    end;

    [Test]
    procedure C_Reads()
    begin
        Error('OBS %1', L.State('ZPG1'));
    end;
}

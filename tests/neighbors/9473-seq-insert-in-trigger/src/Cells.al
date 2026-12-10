// Neighbors of fix round 10 (Copilot comment on the PR of assumption sequence-committed-before-failure, al-testrun
// isolation/failed_test.rs committed_after_insert): the frame the NumberSequence.Insert ran in. Every cell of corpus PR 1647
// SqMixedAccess.al MA, PR 1713 SqEarlierCommit.al EA-EG and SqCalledCommit.al CA-CR inserts in the body or in a procedure
// it calls; none inserts inside a trigger. Here a table's OnInsert trigger takes the sequence and returns, then the body
// writes a row and commits, a test writes a row, runs a page (its handler closes it, as EG of corpus PR 1713 does) and fails, and the last test reads the sequence. Written for this app, no
// code copied from the corpus or from Microsoft.
table 53400 "Z Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

page 53400 "Z Page"
{
    PageType = Card;
    SourceTable = "Z Row";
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

    procedure Take(N: Text)
    begin
        NumberSequence.Insert(N, 1, 1);
        NumberSequence.Next(N);
    end;

    procedure State(N: Text): Text
    begin
        if not NumberSequence.Exists(N) then
            exit('missing');
        exit(StrSubstNo('cur=%1 next=%2', NumberSequence.Current(N), NumberSequence.Next(N)));
    end;
}

// TI1: the trigger inserts the sequence (and takes a number) and returns before the body's stretch and Commit().
table 53401 "Z Trigger Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    begin
        NumberSequence.Insert('ZTI1', 1, 1);
        NumberSequence.Next('ZTI1');
    end;
}

codeunit 53401 "TI1 Trigger Insert"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    var
        T: Record "Z Trigger Row";
    begin
        T.K := 'TI1';
        T.Insert(true);
        L.Put('TI1-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI1-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI1'));
    end;
}

// TI2, the control: the body inserts the sequence itself (the cells' shape), served.
codeunit 53402 "TI2 Body Insert"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    begin
        NumberSequence.Insert('ZTI2', 1, 1);
        NumberSequence.Next('ZTI2');
        L.Put('TI2-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI2-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI2'));
    end;
}

// TI3: an event subscriber inserts the sequence and returns before the body's stretch and Commit().
codeunit 53403 "TI3 Subscriber Insert"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    var
        T: Record "Z Sub Row";
    begin
        T.K := 'TI3';
        T.Insert(true);
        L.Put('TI3-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI3-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI3'));
    end;

    [EventSubscriber(ObjectType::Table, Database::"Z Sub Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure TakeSequence()
    begin
        NumberSequence.Insert('ZTI3', 1, 1);
        NumberSequence.Next('ZTI3');
    end;
}

table 53402 "Z Sub Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// TI4: the trigger calls a library procedure that inserts the sequence (an insert in a procedure below a trigger).
table 53404 "Z Proc Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        L: Codeunit "Z Lib";
    begin
        L.Take('ZTI4');
    end;
}

// TI4: insert in a procedure below a trigger
codeunit 53404 "TI4 Procedure Below Trigger"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    var
        T: Record "Z Proc Row";
    begin
        T.K := 'TI4';
        T.Insert(true);
        L.Put('TI4-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI4-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI4'));
    end;
}

// TI5: the sequence is inserted in a [PageHandler] of the body that runs before the Commit().
table 53405 "Z Plain Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// TI5: insert in a PageHandler
codeunit 53405 "TI5 PageHandler Insert"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    [HandlerFunctions('TakeAndClose')]
    procedure A_Inserts()
    var
        T: Record "Z Plain Row";
    begin
        Page.Run(Page::"Z Page");
        L.Put('TI5-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI5-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI5'));
    end;

    [PageHandler]
    procedure TakeAndClose(var P: TestPage "Z Page")
    begin
        L.Take('ZTI5');
        P.Close();
    end;
}

// TI6: the trigger runs a codeunit by Codeunit.Run whose OnRun inserts the sequence.
codeunit 53407 "Z Taker"
{
    trigger OnRun()
    var
        L: Codeunit "Z Lib";
    begin
        L.Take('ZTI6');
    end;
}

table 53406 "Z Run Row"
{
    fields { field(1; K; Code[30]) { } }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    begin
        Codeunit.Run(Codeunit::"Z Taker");
    end;
}

// TI6: insert below Codeunit.Run below a trigger
codeunit 53406 "TI6 Run Below Trigger"
{
    Subtype = Test;

    var
        L: Codeunit "Z Lib";

    [Test]
    procedure A_Inserts()
    var
        T: Record "Z Run Row";
    begin
        T.K := 'TI6';
        T.Insert(true);
        L.Put('TI6-B1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('Close')]
    procedure B_WritesFails()
    begin
        L.Put('ZTI6-C1');
        Page.Run(Page::"Z Page");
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
        Error('OBS %1', L.State('ZTI6'));
    end;
}

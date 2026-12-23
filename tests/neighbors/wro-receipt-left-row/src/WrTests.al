codeunit 50130 "WR Receipt Lines Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "WR Log";
        Cell: Text;
        Steps: Text;
        Phase: Integer;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdP2()
    begin
        Check(CellW(true, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_DateOne()
    begin
        Check(CellW(true, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=LookupOK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps A3 and B4: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_DateTwo()
    begin
        Check(CellW(true, 'date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-2=ok:A3:[A1 ]A1 A3 B4 A3|all=A3:A3 S(A3,B4,) A3 A3 B4 A3|ok=ok|res=LookupOK:|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=Yes:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, the vendor field: the three filters are cleared, none is set, A1 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_Clear()
    begin
        Check(CellW(true, 'vend:V1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|vend:V1=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A3 A3 A4 A5 B1 B2 B3 B4 B5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, order filter P1: A1 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdP1()
    begin
        Check(CellW(true, 'ord:P1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P1=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,) A1 A1 A2 A3 A4 A5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,|ok=ok|res=LookupOK:A5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,) A3 A3 A4 A5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A1, the item header field I3 (one value, no key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_ItemI3()
    begin
        Check(CellW(true, 'item:I3'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|item:I3=ok:A3:[A1 ]A1 A3 B3 A3|all=A3:A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=LookupOK:|got=A3,B3, || first=Yes:A3:|rows=A3,B3,|ok=ok|res=LookupOK:B3|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A3,B3,) B3 B3 A3|ok=ok|res=LookupOK:B3|got=A3,B3,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from the last row B5, order filter P1: B5 leaves, no row after it: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_LastOrdP1()
    begin
        Check(CellW(true, 'goto:B5;ord:P1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:B5=ok:B5:|ord:P1=ok:A5:B5 [B5 ]B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,|ok=ok|res=LookupOK:A5|got= || next=No:A5:|next2=No:A5:|sel=ok:A5:A5 v:A5|allupd=A5:A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from the last row B5, date range that keeps A3 and B4: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_LastDateTwo()
    begin
        Check(CellW(true, 'goto:B5;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:B5=ok:B5:|date:-2=ok:B4:B5 [B5 ]B5 B4 A3|all=B4:B4 B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A5, date range that keeps A3 and B4: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_MidDateTwo()
    begin
        Check(CellW(true, 'goto:A5;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:A5=ok:A5:|date:-2=ok:B4:A5 [A5 ]A5 B4 A3|all=B4:B4 B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, from A3, order filter P2: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_MidOrdP2()
    begin
        Check(CellW(true, 'goto:A3;ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:A3=ok:A3:|ord:P2=ok:B1:A3 [A3 ]A3 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, order filter P2, then the date range: B1 leaves, B4 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdP2DateTwo()
    begin
        Check(CellW(true, 'ord:P2;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|date:-2=ok:B4:[B1 ]B1 B4|all=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4, || first=Yes:B4:|rows=B4,|ok=ok|res=LookupOK:|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:v:B4|allupd=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, order filter P2, then the order field set to blank: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdP2Blank()
    begin
        Check(CellW(true, 'ord:P2;ord:'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|ord:=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B1|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, order filter P9 (empty view), then the order field set to blank: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_OrdNoneBlank()
    begin
        Check(CellW(true, 'ord:P9;ord:'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B5:B5 B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B5|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=No:B5:|next2=No:B5:|sel=ok:B5:B5 v:B5|allupd=B5:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B5|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, only Filter.SetFilter on the item field from the test, no header field: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_FsItem()
    begin
        Check(CellW(true, 'fsno:I3'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=LookupOK:|got=A3,B3, || first=Yes:A3:|rows=A3,B3,|ok=ok|res=LookupOK:|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|allupd=B3:B3 S(A3,B3,) B3 B3 A3|ok=ok|res=LookupOK:B3|got=A3,B3,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, Filter.SetFilter on the item field from the test, then the date range: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_FsItemDateTwo()
    begin
        Check(CellW(true, 'fsno:I3;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|date:-2=ok:A3:A3 [A3 ]A3 A3 B4 A3|all=A3:A3 S(A3,B4,) A3 A3 B4 A3|ok=ok|res=LookupOK:|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=Yes:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, Filter.SetFilter on the item field from the test, then order filter P2: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_FsItemOrdP2()
    begin
        Check(CellW(true, 'fsno:I3;ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|ord:P2=ok:B1:A3 [A3 ]A3 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, LookupMode(true) before RunModal, Filter.SetFilter on the order field from the test, then the vendor field (clear only): the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_Lookup_FsDocClear()
    begin
        Check(CellW(true, 'fsdoc:P2;vend:V1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsdoc:P2=ok:B1:B1 B2 B3 B4 B5|vend:V1=ok:B1:B1 [B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B1|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdP2()
    begin
        Check(CellX(true, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_DateOne()
    begin
        Check(CellX(true, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=LookupOK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps A3 and B4: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_DateTwo()
    begin
        Check(CellX(true, 'date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-2=ok:A3:[A1 ]A1 A3 B4 A3|all=A3:A3 S(A3,B4,) A3 A3 B4 A3|ok=ok|res=LookupOK:|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=Yes:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, the vendor field: the three filters are cleared, none is set, A1 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_Clear()
    begin
        Check(CellX(true, 'vend:V1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|vend:V1=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A3 A3 A4 A5 B1 B2 B3 B4 B5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, order filter P1: A1 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdP1()
    begin
        Check(CellX(true, 'ord:P1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P1=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,) A1 A1 A2 A3 A4 A5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,|ok=ok|res=LookupOK:A5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,) A3 A3 A4 A5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, the item header field I3 (one value, no key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_ItemI3()
    begin
        Check(CellX(true, 'item:I3'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|item:I3=TestFieldNotFound:A1:|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A3 A3 A4 A5 B1 B2 B3 B4 B5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from the last row B5, order filter P1: B5 leaves, no row after it: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_LastOrdP1()
    begin
        Check(CellX(true, 'goto:B5;ord:P1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:B5=ok:B5:|ord:P1=ok:A5:B5 [B5 ]B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,|ok=ok|res=LookupOK:A5|got= || next=No:A5:|next2=No:A5:|sel=ok:A5:A5 v:A5|allupd=A5:A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from the last row B5, date range that keeps A3 and B4: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_LastDateTwo()
    begin
        Check(CellX(true, 'goto:B5;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:B5=ok:B5:|date:-2=ok:B4:B5 [B5 ]B5 B4 A3|all=B4:B4 B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A5, date range that keeps A3 and B4: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_MidDateTwo()
    begin
        Check(CellX(true, 'goto:A5;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:A5=ok:A5:|date:-2=ok:B4:A5 [A5 ]A5 B4 A3|all=B4:B4 B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A3, order filter P2: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_MidOrdP2()
    begin
        Check(CellX(true, 'goto:A3;ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:A3=ok:A3:|ord:P2=ok:B1:A3 [A3 ]A3 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, order filter P2, then the date range: B1 leaves, B4 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdP2DateTwo()
    begin
        Check(CellX(true, 'ord:P2;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|date:-2=ok:B4:[B1 ]B1 B4|all=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4, || first=Yes:B4:|rows=B4,|ok=ok|res=LookupOK:|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:v:B4|allupd=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, order filter P2, then the order field set to blank: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdP2Blank()
    begin
        Check(CellX(true, 'ord:P2;ord:'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|ord:=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B1|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, order filter P9 (empty view), then the order field set to blank: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdNoneBlank()
    begin
        Check(CellX(true, 'ord:P9;ord:'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|ord:=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B5:B5 B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B5|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=No:B5:|next2=No:B5:|sel=ok:B5:B5 v:B5|allupd=B5:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B5|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, only Filter.SetFilter on the item field from the test, no header field: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_FsItem()
    begin
        Check(CellX(true, 'fsno:I3'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=LookupOK:|got=A3,B3, || first=Yes:A3:|rows=A3,B3,|ok=ok|res=LookupOK:|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|allupd=B3:B3 S(A3,B3,) B3 B3 A3|ok=ok|res=LookupOK:B3|got=A3,B3,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, Filter.SetFilter on the item field from the test, then the date range: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_FsItemDateTwo()
    begin
        Check(CellX(true, 'fsno:I3;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|date:-2=ok:A3:A3 [A3 ]A3 A3 B4 A3|all=A3:A3 S(A3,B4,) A3 A3 B4 A3|ok=ok|res=LookupOK:|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=Yes:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, Filter.SetFilter on the item field from the test, then order filter P2: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_FsItemOrdP2()
    begin
        Check(CellX(true, 'fsno:I3;ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|ord:P2=ok:B1:A3 [A3 ]A3 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, Filter.SetFilter on the order field from the test, then the vendor field (clear only): the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_FsDocClear()
    begin
        Check(CellX(true, 'fsdoc:P2;vend:V1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsdoc:P2=ok:B1:B1 B2 B3 B4 B5|vend:V1=ok:B1:B1 [B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B1|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:B3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, from A1, the extension's header field: container filter C1, A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_ContC1()
    begin
        Check(CellX(true, 'cont:C1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|cont:C1=ok:A2:{A1 }A1 A2 B2 B3 A2|all=A2:A2 S(A2,B2,B3,) A2 A2 B2 B3 A2|ok=ok|res=LookupOK:|got=A2,B2,B3, || first=Yes:A2:|rows=A2,B2,B3,|ok=ok|res=LookupOK:B3|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A2,B2,B3,) B3 B3 B2 A2|ok=ok|res=LookupOK:B3|got=A2,B2,B3,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, the extension's container filter C1, then order filter P2: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_ContC1OrdP2()
    begin
        Check(CellX(true, 'cont:C1;ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|cont:C1=ok:A2:{A1 }A1 A2 B2 B3 A2|ord:P2=ok:B2:[A2 ]A2 B2 B3 B2|all=B2:B2 S(B2,B3,) B2 B2 B3 B2|ok=ok|res=LookupOK:|got=B2,B3, || first=Yes:B2:|rows=B2,B3,|ok=ok|res=LookupOK:B3|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B2,B3,) B3 B3 B2|ok=ok|res=LookupOK:B3|got=B2,B3,');
    end;

    // CLAIM: Worksheet with the page extension, LookupMode(true) before RunModal, order filter P2, then the extension's container filter C1: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_Lookup_OrdP2ContC1()
    begin
        Check(CellX(true, 'ord:P2;cont:C1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|cont:C1=ok:B2:{B1 }B1 B2 B3 B2|all=B2:B2 S(B2,B3,) B2 B2 B3 B2|ok=ok|res=LookupOK:|got=B2,B3, || first=Yes:B2:|rows=B2,B3,|ok=ok|res=LookupOK:B3|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B2,B3,) B3 B3 B2|ok=ok|res=LookupOK:B3|got=B2,B3,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_OrdP2()
    begin
        Check(CellL(true, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_DateOne()
    begin
        Check(CellL(true, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=LookupOK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, from A1, the vendor field: the three filters are cleared, none is set, A1 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_Clear()
    begin
        Check(CellL(true, 'vend:V1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|vend:V1=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=LookupOK:|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:A2:|next2=Yes:A3:|sel=ok:A3:A3 v:A3|allupd=A3:A3 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A3 A3 A4 A5 B1 B2 B3 B4 B5 A3 A2 A1|ok=ok|res=LookupOK:A3|got=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, from A1, order filter P9: no row stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_OrdNone()
    begin
        Check(CellL(true, 'ord:P9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, from the last row B5, order filter P1: B5 leaves, no row after it: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_LastOrdP1()
    begin
        Check(CellL(true, 'goto:B5;ord:P1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|goto:B5=ok:B5:|ord:P1=ok:A5:B5 [B5 ]B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5, || first=Yes:A1:|rows=A1,A2,A3,A4,A5,|ok=ok|res=LookupOK:A5|got= || next=No:A5:|next2=No:A5:|sel=ok:A5:A5 v:A5|allupd=A5:A5 S(A1,A2,A3,A4,A5,) A5 A5 A4 A3 A2 A1|ok=ok|res=LookupOK:A5|got=A1,A2,A3,A4,A5,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, order filter P2, then the date range: B1 leaves, B4 stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_OrdP2DateTwo()
    begin
        Check(CellL(true, 'ord:P2;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|date:-2=ok:B4:[B1 ]B1 B4|all=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4, || first=Yes:B4:|rows=B4,|ok=ok|res=LookupOK:|got= || next=No:B4:|next2=No:B4:|sel=ok:B4:v:B4|allupd=B4:B4 S(B4,) B4 B4|ok=ok|res=LookupOK:|got=B4,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, only Filter.SetFilter on the item field from the test, no header field: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_FsItem()
    begin
        Check(CellL(true, 'fsno:I3'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|all=A3:A3 A3 S(A3,B3,) A3 A3 B3 A3|ok=ok|res=LookupOK:|got=A3,B3, || first=Yes:A3:|rows=A3,B3,|ok=ok|res=LookupOK:|got= || next=Yes:B3:|next2=No:B3:|sel=ok:B3:v:B3|allupd=B3:B3 S(A3,B3,) B3 B3 A3|ok=ok|res=LookupOK:B3|got=A3,B3,');
    end;

    // CLAIM: List without an extension, LookupMode(true) before RunModal, Filter.SetFilter on the item field from the test, then the date range: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_Lookup_FsItemDateTwo()
    begin
        Check(CellL(true, 'fsno:I3;date:-2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|fsno:I3=ok:A3:A3 B3|date:-2=ok:A3:A3 [A3 ]A3 A3 B4 A3|all=A3:A3 S(A3,B4,) A3 A3 B4 A3|ok=ok|res=LookupOK:|got=A3,B4, || first=Yes:A3:|rows=A3,B4,|ok=ok|res=LookupOK:B4|got= || next=Yes:B4:|next2=No:B4:|sel=ok:B4:B4 v:B4|allupd=B4:B4 S(A3,B4,) B4 B4 A3|ok=ok|res=LookupOK:B4|got=A3,B4,');
    end;

    // CLAIM: List with the page extension, LookupMode(true) before RunModal, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerLX')]
    procedure WR_LX_Lookup_OrdP2()
    begin
        Check(CellLX(true, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=LookupOK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=LookupOK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=LookupOK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: List with the page extension, LookupMode(true) before RunModal, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerLX')]
    procedure WR_LX_Lookup_DateOne()
    begin
        Check(CellLX(true, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=LookupOK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=LookupOK:|got=A3,');
    end;

    // CLAIM: List with the page extension, LookupMode(true) before RunModal, from A1, order filter P9: no row stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerLX')]
    procedure WR_LX_Lookup_OrdNone()
    begin
        Check(CellLX(true, 'ord:P9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|all=:S()|ok=TestActionNotFound|res=LookupCancel:|got= || first=No::|rows=|ok=TestActionNotFound|res=LookupCancel:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=TestActionNotFound|res=LookupCancel:|got=,');
    end;

    // CLAIM: List with the page extension, LookupMode(true) before RunModal, from A1, the extension's header field: container filter C1, A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerLX')]
    procedure WR_LX_Lookup_ContC1()
    begin
        Check(CellLX(true, 'cont:C1'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|cont:C1=ok:A2:{A1 }A1 A2 B2 B3 A2|all=A2:A2 S(A2,B2,B3,) A2 A2 B2 B3 A2|ok=ok|res=LookupOK:|got=A2,B2,B3, || first=Yes:A2:|rows=A2,B2,B3,|ok=ok|res=LookupOK:B3|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(A2,B2,B3,) B3 B3 B2 A2|ok=ok|res=LookupOK:B3|got=A2,B2,B3,');
    end;

    // CLAIM: Worksheet without an extension, no LookupMode, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_NoLookup_OrdP2()
    begin
        Check(CellW(false, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=OK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet without an extension, no LookupMode, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_NoLookup_DateOne()
    begin
        Check(CellW(false, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=OK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=OK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=OK:|got=A3,');
    end;

    // CLAIM: Worksheet without an extension, no LookupMode, from A1, order filter P9: no row stays: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerW')]
    procedure WR_W_NoLookup_OrdNone()
    begin
        Check(CellW(false, 'ord:P9'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P9=ok::[A1 ]A1|all=:S()|ok=ok|res=OK:|got= || first=No::|rows=|ok=ok|res=OK:|got= || next=No::|next2=No::|sel=TestRowNotFound::v:|allupd=:S()|ok=ok|res=OK:|got=,');
    end;

    // CLAIM: Worksheet with the page extension, no LookupMode, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_NoLookup_OrdP2()
    begin
        Check(CellX(false, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=OK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // CLAIM: Worksheet with the page extension, no LookupMode, from A1, date range 0D..d that keeps only A3: A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerX')]
    procedure WR_X_NoLookup_DateOne()
    begin
        Check(CellX(false, 'date:-5'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|date:-5=ok:A3:[A1 ]A1 A3|all=A3:A3 S(A3,) A3 A3|ok=ok|res=OK:|got=A3, || first=Yes:A3:|rows=A3,|ok=ok|res=OK:|got= || next=No:A3:|next2=No:A3:|sel=ok:A3:v:A3|allupd=A3:A3 S(A3,) A3 A3|ok=ok|res=OK:|got=A3,');
    end;

    // CLAIM: List without an extension, no LookupMode, from the first row A1, order filter P2 (one value on a key field): A1 leaves: the trigger logs, the row the page stands on after each step, the rows the action reads, First(), the rows, Next(), OK and the rows the caller gets are as the Expect line states.
    [Test]
    [HandlerFunctions('HandlerL')]
    procedure WR_L_NoLookup_OrdP2()
    begin
        Check(CellL(false, 'ord:P2'), 'open=A1:O A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK:|got=B1,B2,B3,B4,B5, || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5|got= || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|allupd=B3:B3 S(B1,B2,B3,B4,B5,) B3 B3 B4 B5 B3 B2 B1|ok=ok|res=OK:B3|got=B1,B2,B3,B4,B5,');
    end;

    // Rows (Tag order line item date container): A1..A5 = P1 10000..50000, B1..B5 = P2 10000..50000, item I<n>, date 2026-01-20 except A3 (5 days before) and B4 (3 days before), container C1 on A2, B2, B3.
    local procedure Fill(var TempLine: Record "WR Line" temporary)
    var
        Doc: Integer;
        N: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 5 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine."Buy-from Vendor No." := 'V1';
                TempLine."No." := 'I' + Format(N);
                TempLine."Planned Receipt Date" := 20260120D;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                case TempLine.Tag of
                    'A3':
                        TempLine."Planned Receipt Date" := 20260115D;
                    'B4':
                        TempLine."Planned Receipt Date" := 20260117D;
                end;
                if TempLine.Tag in ['A2', 'B2', 'B3'] then
                    TempLine."WR Container No." := 'C1';
                TempLine.Insert();
            end;
    end;

    local procedure GotoDoc(RowTag: Text): Code[20]
    begin
        if CopyStr(RowTag, 1, 1) = 'A' then
            exit('P1');
        exit('P2');
    end;

    local procedure GotoLine(RowTag: Text) LineNo: Integer
    begin
        Evaluate(LineNo, CopyStr(RowTag, 2, 1));
        LineNo *= 10000;
    end;

    local procedure RunW(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines W";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    // Fails with the value the runner gave when it is not the value BC gave for the cell (corpus pull request 2571).
    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('OBS %1', Got);
    end;

    local procedure CellW(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunW(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepW(var P: TestPage "WR Lines W"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkW(var P: TestPage "WR Lines W")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectW(var P: TestPage "WR Lines W")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerW(var P: TestPage "WR Lines W")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepW(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectW(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkW(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunX(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines X";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellX(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunX(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepX(var P: TestPage "WR Lines X"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
            'cont':
                P.ContainerNoFld.SetValue(Arg);
        end;
    end;

    [TryFunction]
    local procedure TryOkX(var P: TestPage "WR Lines X")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectX(var P: TestPage "WR Lines X")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerX(var P: TestPage "WR Lines X")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepX(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectX(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkX(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunC(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines C";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellC(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunC(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepC(var P: TestPage "WR Lines C"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkC(var P: TestPage "WR Lines C")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectC(var P: TestPage "WR Lines C")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerC(var P: TestPage "WR Lines C")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepC(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectC(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkC(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunL(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines L";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellL(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunL(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepL(var P: TestPage "WR Lines L"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
        end;
    end;

    [TryFunction]
    local procedure TryOkL(var P: TestPage "WR Lines L")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectL(var P: TestPage "WR Lines L")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerL(var P: TestPage "WR Lines L")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepL(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectL(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkL(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

    local procedure RunLX(Lookup: Boolean)
    var
        TempLine: Record "WR Line" temporary;
        TempGot: Record "WR Line" temporary;
        Lines: Page "WR Lines LX";
        Result: Action;
        Got: Text;
    begin
        Fill(TempLine);
        if TempLine.FindSet() then;
        if Lookup then
            Lines.LookupMode(true);
        Lines.SetVendorNo('V1');
        Lines.SetLinesToDisplay(TempLine);
        Lines.Editable(true);
        Result := Lines.RunModal();
        Lines.GetSelectedLines(TempGot);
        if TempGot.FindSet() then
            repeat
                Got += TempGot.Tag + ',';
            until TempGot.Next() = 0;
        Cell += '|res=' + Format(Result) + ':' + Log.Take() + '|got=' + Got;
    end;

    // One cell: three runs of the same steps. Run 1 is the sequence of the report (steps, the action, OK); run 2 reads First() and the rows; run 3 Next() twice, the Selected field and the action that ends with an update.
    local procedure CellLX(Lookup: Boolean; NewSteps: Text): Text
    begin
        Cell := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Cell += ' || ';
            Log.Reset();
            RunLX(Lookup);
        end;
        exit(Cell);
    end;

    [TryFunction]
    local procedure TryStepLX(var P: TestPage "WR Lines LX"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord':
                P.OrderNoFld.SetValue(Arg);
            'vend':
                P.VendorNoFld.SetValue(Arg);
            'item':
                P.ItemNoFld.SetValue(Arg);
            'date':
                begin
                    Evaluate(Days, Arg);
                    P.PlannedDateFld.SetValue(20260120D + Days);
                end;
            'fsno':
                P.Filter.SetFilter("No.", Arg);
            'fsdoc':
                P.Filter.SetFilter("Document No.", Arg);
            'goto':
                P.GoToKey(GotoDoc(Arg), GotoLine(Arg));
            'cont':
                P.ContainerNoFld.SetValue(Arg);
        end;
    end;

    [TryFunction]
    local procedure TryOkLX(var P: TestPage "WR Lines LX")
    begin
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TrySelectLX(var P: TestPage "WR Lines LX")
    begin
        P.Selected.SetValue(true);
    end;

    [ModalPageHandler]
    procedure HandlerLX(var P: TestPage "WR Lines LX")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
        Moved: Boolean;
    begin
        if Phase = 1 then
            Cell += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do begin
            if TryStepLX(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            if Phase = 1 then
                Cell += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        end;
        Log.Reset();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Cell += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Moved := P.First();
                    Cell += 'first=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.First() then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Cell += '|rows=' + Rows;
                    Log.Reset();
                end;
            3:
                begin
                    Moved := P.Next();
                    Cell += 'next=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Moved := P.Next();
                    Cell += '|next2=' + Format(Moved) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TrySelectLX(P) then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Cell += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                    P.SelectAllUpdAction.Invoke();
                    Cell += '|allupd=' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOkLX(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Cell += '|ok=' + Outcome;
    end;

}

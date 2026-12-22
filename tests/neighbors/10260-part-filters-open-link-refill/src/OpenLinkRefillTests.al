codeunit 80268 "NPF Tests"
{
    Subtype = Test;

    var
        NPFLog: Codeunit "NPF Log";
        NoRowTok: Label 'no row', Locked = true;
        OpenCurrTok: Label 'open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;AGCR(I1);', Locked = true;
        OpenPlainTok: Label 'open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;', Locked = true;

    // PartRefillCurrRec.al GoToRecord_LogCard_RefillOnI1_LogsKeptView.
    [Test]
    procedure LogCard_RefillOnI1_GoToRecordI2_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Seen += '|first=' + FirstOf(Card) + ':' + NPFLog.Take();
        Expect(OpenCurrTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:', Seen);
    end;

    // PartRefillCurrRec.al GoToRecord_LogCard_NoRefillOnI1_LogsOpenView.
    [Test]
    procedure LogCard_NoRefillOnI1_GoToRecordI2_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Seen += '|first=' + FirstOf(Card) + ':' + NPFLog.Take();
        Expect(OpenCurrTok + '|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=];reset[g4=,g0=];n=1;AGCR(I2);|first=I2:', Seen);
    end;

    // PartRefillCurrRec.al GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill.
    [Test]
    procedure LogPlainCard_RefillOnI1_GoToRecordI2_Log()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogPlainCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Seen += '|first=' + FirstOfPlain(Card) + ':' + NPFLog.Take();
        Expect(OpenPlainTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|goto:AGR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|first=I2:', Seen);
    end;

    // PartRefillCurrRec.al SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill.
    [Test]
    procedure LogPlainCard_SetTwiceOnI1_Log()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogPlainCard(Card);
        NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen := 'set2:' + NPFLog.Take();
        Expect('set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // PartRefillCurrRec.al GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView.
    [Test]
    procedure LogCard_NoRefillOnI1_GoToRecordI2_ThenSet_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Card.GoToRecord(Host('I2'));
        NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Expect('set:VAL(I2);RF(I2)[g4=I2,g0=];reset[g4=,g0=];n=1;', Seen);
    end;

    // PartRefillCurrRec.al OpenEdit_LogCard_SetOnI1_LogsOpenView.
    [Test]
    procedure LogCard_OpenEdit_SetOnI1_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Expect('set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;', Seen);
    end;

    // The link after the field's refill on the OpenEdit route: not measured, main's path (the link stays cleared).
    [Test]
    procedure LogPlainCard_OpenEdit_SetTwiceOnI1_KeepsMainsPath()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Card.RequiredQty.SetValue(5);
        NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen := 'set2:' + NPFLog.Take();
        Expect('set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // A part the test typed into before the move: the opened view does not come back at the move (main's path).
    [Test]
    procedure LogCard_PartWrite_GoToRecordI2_ThenSet_KeepsMainsPath()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Card.Lines."Line No.".SetValue(20000);
        Card.GoToRecord(Host('I2'));
        NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Expect('set:VAL(I2);RF(I2)[g4=I2,g0=I2];reset[g4=,g0=];n=1;', Seen);
    end;

    // A host Next instead of GoToRecord, nothing kept: the opened view does not come back at the move (main's path).
    [Test]
    procedure LogCard_NoRefillOnI1_NextToI2_ThenSet_KeepsMainsPath()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Card.Next();
        NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Expect('set:VAL(I2);RF(I2)[g4=I2,g0=I2];reset[g4=,g0=];n=1;', Seen);
    end;

    // A part whose refill runs no CurrPage.Update: BC's log (corpus PR 1953 SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill)
    // drops the refill's filter at the open and after the field, and has the link back at the second refill. Not served: main's
    // path on both binaries, which fails here (left open: al-runner issue 10328).
    [Test]
    procedure QuietLogCard_SetTwiceOnI1_Log()
    var
        Card: TestPage "NPF Quiet Log Card";
        Seen: Text;
        CardPage: Page "NPF Quiet Log Card";
        NPFHost: Record "NPF Host";
    begin
        Initialize();
        ViewOnI1(NPFHost);
        CardPage.SetTableView(NPFHost);
        CardPage.SetRecord(NPFHost);
        Card.Trap();
        CardPage.Run();
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NPFLog.Take();
        Expect('set:' + OpenCurrTok.Substring(6) + 'VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;', Seen);
    end;

    // Review round 1 of PR 10320. PartRefillCurrRec.al SetTwice_LogPlainCard_PartSameValueFirst_LogsSecondRefill (corpus PR
    // 1953): the part's own value typed into it before the field's first refill; the link is still back at the second refill.
    [Test]
    procedure LogPlainCard_PartSameValueFirst_SetTwiceOnI1_Log()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogPlainCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.Lines."Line No.".SetValue(10000);
        Seen += '|same:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NPFLog.Take();
        Expect(OpenPlainTok + '|same:|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // PartRefillCurrRec.al GoToRecord_LogCard_PartSameValueFirst_RefillOnI1_LogsKeptView (corpus PR 1953): the same, then GoToRecord(I2).
    [Test]
    procedure LogCard_PartSameValueFirst_RefillOnI1_GoToRecordI2_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.Lines."Line No.".SetValue(10000);
        Seen += '|same:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Seen += '|first=' + FirstOf(Card) + ':' + NPFLog.Take();
        Expect(OpenCurrTok + '|same:|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:', Seen);
    end;

    // Not measured: a part the test filtered before the field's first refill. The link does not come back at any later
    // refill, though each refill's Update keeps a view (main's path).
    [Test]
    procedure LogPlainCard_PartFiltered_SetThriceOnI1_KeepsMainsPath()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogPlainCard(Card);
        NPFLog.Take();
        Card.Lines.Filter.SetFilter("Line No.", '10000');
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NPFLog.Take();
        Card.RequiredQty.SetValue(7);
        Seen += '|set3:' + NPFLog.Take();
        Expect('set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;|set3:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // Review round 2 of PR 10320. PartRefillCurrRec.al SetTwice_LogPlainCard_PartLinkValueFirst_LogsSecondRefill (corpus PR
    // 1953): the host row key typed into the part's link field before the field's first refill.
    [Test]
    procedure LogPlainCard_PartLinkValueFirst_SetTwiceOnI1_Log()
    var
        Card: TestPage "NPF Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogPlainCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.Lines."Item No.".SetValue('I1');
        Seen += '|link:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NPFLog.Take();
        Expect(OpenPlainTok + '|link:|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // PartRefillCurrRec.al SetTwice_LogCard_PartLinkValueFirst_LogsSecondRefill (corpus PR 1953): the same on the logging card.
    [Test]
    procedure LogCard_PartLinkValueFirst_SetTwiceOnI1_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.Lines."Item No.".SetValue('I1');
        Seen += '|link:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NPFLog.Take();
        Expect(OpenCurrTok + '|link:|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // PartRefillCurrRec.al GoToRecord_LogCard_PartLinkValueFirst_RefillOnI1_LogsKeptView (corpus PR 1953): the same, then the
    // field on I1 and GoToRecord(I2).
    [Test]
    procedure LogCard_PartLinkValueFirst_RefillOnI1_GoToRecordI2_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.Lines."Item No.".SetValue('I1');
        Seen += '|link:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Seen += '|first=' + FirstOf(Card) + ':' + NPFLog.Take();
        Expect(OpenCurrTok + '|link:|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:', Seen);
    end;

    // Last of the codeunit, so no later test runs after its refusal (ran-after-refused-step).
    // PartRefillCurrRec.al GoToRecord_LogCard_RefillOnI1_ThenGoToRecordAgain_LogsRowTriggersAgain (corpus PR 1953): a GoToRecord onto the row
    // the card stands on reruns AGR(I1) with a refill, then AGR(I1), AGCR(I1), AGR(I2) with a refill; the runner runs none of
    // them on a stayed move, so it refuses.
    [Test]
    procedure LogCard_RefillOnI1_GoToRecordI2Twice_Log()
    var
        Card: TestPage "NPF Log Card";
        Seen: Text;
    begin
        Initialize();
        OpenLogCard(Card);
        Seen := 'open:' + NPFLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|goto:' + NPFLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen += '|again:' + NPFLog.Take();
        Seen += '|first=' + FirstOf(Card) + ':' + NPFLog.Take();
        Expect(OpenCurrTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|again:AGR(I1);RF(I1)[g4=I2,g0=I1];reset[g4=,g0=];n=1;AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:', Seen);
    end;

    local procedure OpenLogCard(var Card: TestPage "NPF Log Card")
    var
        NPFHost: Record "NPF Host";
        CardPage: Page "NPF Log Card";
    begin
        ViewOnI1(NPFHost);
        CardPage.SetTableView(NPFHost);
        CardPage.SetRecord(NPFHost);
        Card.Trap();
        CardPage.Run();
    end;

    local procedure OpenLogPlainCard(var Card: TestPage "NPF Log Plain Card")
    var
        NPFHost: Record "NPF Host";
        CardPage: Page "NPF Log Plain Card";
    begin
        ViewOnI1(NPFHost);
        CardPage.SetTableView(NPFHost);
        CardPage.SetRecord(NPFHost);
        Card.Trap();
        CardPage.Run();
    end;

    local procedure ViewOnI1(var NPFHost: Record "NPF Host")
    begin
        NPFHost.SetFilter("No.", 'I1|I2');
        NPFHost.FindFirst();
    end;

    local procedure FirstOf(var Card: TestPage "NPF Log Card"): Text
    begin
        if not Card.Lines.First() then
            exit(NoRowTok);
        exit(Card.Lines."Item No.".Value());
    end;

    local procedure FirstOfPlain(var Card: TestPage "NPF Log Plain Card"): Text
    begin
        if not Card.Lines.First() then
            exit(NoRowTok);
        exit(Card.Lines."Item No.".Value());
    end;

    local procedure Host(No: Code[20]) NPFHost: Record "NPF Host"
    begin
        NPFHost.Get(No);
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('Expected %1, got %2', Want, Got);
    end;

    local procedure Initialize()
    var
        NPFHost: Record "NPF Host";
    begin
        NPFHost.DeleteAll();
        NPFLog.Take();
        NPFHost."No." := 'I1';
        NPFHost.Insert();
        NPFHost."No." := 'I2';
        NPFHost.Insert();
    end;
}

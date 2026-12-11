codeunit 80340 "NQR Tests"
{
    Subtype = Test;

    var
        NQRLog: Codeunit "NQR Log";
        OpenCurrTok: Label 'open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;AGCR(I1);', Locked = true;
        OpenPlainTok: Label 'open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;', Locked = true;

    // PartRefillCurrRec.al SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill (corpus PR 1953): the refill's own filter is gone
    // after the open and after the field, and the link is back at the second refill.
    [Test]
    procedure QuietLogCard_SetTwiceOnI1_Log()
    var
        Card: TestPage "NQR Quiet Log Card";
        CardPage: Page "NQR Quiet Log Card";
        NQRHost: Record "NQR Host";
        Seen: Text;
    begin
        Initialize();
        ViewOnI1(NQRHost);
        CardPage.SetTableView(NQRHost);
        CardPage.SetRecord(NQRHost);
        Card.Trap();
        CardPage.Run();
        Seen := 'open:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Seen += '|first=' + FirstOfQuiet(Card);
        Expect(OpenCurrTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|first=I1', Seen);
    end;

    // PartRefillCurrRec.al SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill (corpus PR 1953): the same on the card
    // without OnAfterGetCurrRecord.
    [Test]
    procedure QuietLogPlainCard_SetTwiceOnI1_Log()
    var
        Card: TestPage "NQR Quiet Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenQuietPlain(Card);
        Seen := 'open:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Seen += '|first=' + FirstOfQuietPlain(Card);
        Expect(OpenPlainTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|first=I1', Seen);
    end;

    // The card without OnAfterGetCurrRecord over the part with the Update (PartRefillCurrRec.al
    // SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill): the refill's filter stays at the open and after the field.
    [Test]
    procedure LogPlainCard_SetTwiceOnI1_Log()
    var
        Card: TestPage "NQR Log Plain Card";
        CardPage: Page "NQR Log Plain Card";
        NQRHost: Record "NQR Host";
        Seen: Text;
    begin
        Initialize();
        ViewOnI1(NQRHost);
        CardPage.SetTableView(NQRHost);
        CardPage.SetRecord(NQRHost);
        Card.Trap();
        CardPage.Run();
        Seen := 'open:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Expect(OpenPlainTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // Not measured: the OpenEdit route over the quiet part. Main's path at the open and after the field.
    [Test]
    procedure QuietLogPlainCard_OpenEdit_SetTwiceOnI1_KeepsMainsPath()
    var
        Card: TestPage "NQR Quiet Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        Card.OpenEdit();
        Seen := 'open:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Expect(OpenPlainTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // Not measured: a value typed into the quiet part before the field. The open runs through the opened view (no call on
    // the part yet); the refresh after the field keeps main's path.
    [Test]
    procedure QuietLogPlainCard_PartWrite_SetTwiceOnI1_MainsPathAfterOpen()
    var
        Card: TestPage "NQR Quiet Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenQuietPlain(Card);
        NQRLog.Take();
        Card.Lines."Line No.".SetValue(10000);
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Expect('set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // Not measured: the quiet part filtered before the field. The open runs through the opened view; the refresh after the
    // field keeps main's path.
    [Test]
    procedure QuietLogPlainCard_PartFiltered_SetTwiceOnI1_MainsPathAfterOpen()
    var
        Card: TestPage "NQR Quiet Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenQuietPlain(Card);
        NQRLog.Take();
        Card.Lines.Filter.SetFilter("Line No.", '10000');
        Card.RequiredQty.SetValue(5);
        Seen := 'set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Expect('set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    // Not measured: a host GoToRecord before the field. The open runs through the opened view; the move and the field keep
    // main's path.
    [Test]
    procedure QuietLogPlainCard_GoToRecordI2_ThenSet_MainsPathAfterOpen()
    var
        Card: TestPage "NQR Quiet Log Plain Card";
        Seen: Text;
    begin
        Initialize();
        OpenQuietPlain(Card);
        NQRLog.Take();
        Card.GoToRecord(Host('I2'));
        Seen := 'goto:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Expect('goto:AGR(I1);AGR(I2);RF(I2)[g4=I1,g0=];reset[g4=,g0=];n=1;|set:VAL(I2);RF(I2)[g4=I2,g0=I2];reset[g4=,g0=];n=1;', Seen);
    end;

    // Not measured: a quiet refill with one more filter, on another page. Main's path at the open and after the field.
    [Test]
    procedure QuietNarrowCard_SetTwiceOnI1_KeepsMainsPath()
    var
        Card: TestPage "NQR Quiet Narrow Card";
        CardPage: Page "NQR Quiet Narrow Card";
        NQRHost: Record "NQR Host";
        Seen: Text;
    begin
        Initialize();
        ViewOnI1(NQRHost);
        CardPage.SetTableView(NQRHost);
        CardPage.SetRecord(NQRHost);
        Card.Trap();
        CardPage.Run();
        Seen := 'open:' + NQRLog.Take();
        Card.RequiredQty.SetValue(5);
        Seen += '|set:' + NQRLog.Take();
        Card.RequiredQty.SetValue(6);
        Seen += '|set2:' + NQRLog.Take();
        Expect(OpenPlainTok + '|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;', Seen);
    end;

    local procedure OpenQuietPlain(var Card: TestPage "NQR Quiet Log Plain Card")
    var
        NQRHost: Record "NQR Host";
        CardPage: Page "NQR Quiet Log Plain Card";
    begin
        ViewOnI1(NQRHost);
        CardPage.SetTableView(NQRHost);
        CardPage.SetRecord(NQRHost);
        Card.Trap();
        CardPage.Run();
    end;

    local procedure ViewOnI1(var NQRHost: Record "NQR Host")
    begin
        NQRHost.SetFilter("No.", 'I1|I2');
        NQRHost.FindFirst();
    end;

    local procedure FirstOfQuiet(var Card: TestPage "NQR Quiet Log Card"): Text
    begin
        if not Card.Lines.First() then
            exit('no row');
        exit(Card.Lines."Item No.".Value());
    end;

    local procedure FirstOfQuietPlain(var Card: TestPage "NQR Quiet Log Plain Card"): Text
    begin
        if not Card.Lines.First() then
            exit('no row');
        exit(Card.Lines."Item No.".Value());
    end;

    local procedure Host(No: Code[20]) NQRHost: Record "NQR Host"
    begin
        NQRHost.Get(No);
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('Expected %1, got %2', Want, Got);
    end;

    local procedure Initialize()
    var
        NQRHost: Record "NQR Host";
    begin
        NQRHost.DeleteAll();
        NQRLog.Take();
        NQRHost."No." := 'I1';
        NQRHost.Insert();
        NQRHost."No." := 'I2';
        NQRHost.Insert();
    end;
}

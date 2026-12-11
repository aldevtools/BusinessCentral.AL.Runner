// The cells of al-runner issue 10489 (part_open_pins.rs) read the part a second time at the host's open, as BC does: copies of
// corpus PR 2007 OpenEdit_Open_PartReadsTwice, probe PRs 2050, 2071 and 2118. Every shape next to them, one fact changed,
// keeps main's single read (review of runner PR 10509, round 2): those tests expect main's values.
codeunit 51481 "NB10489 Tests"
{
    Subtype = Test;

    // Host rows A, B, C, ... (Rows of them); the part's procedure asks Updates Update(Saves) and empties the rows.
    local procedure Seed(Rows: Integer; Updates: Integer; Saves: Boolean)
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Once: Codeunit "NB10489 Once";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := CopyStr('ABC', i, 1);
            HostRow.Insert();
        end;
        Walker.SetAsk(Updates, Saves, false);
        Walker.Take();
        Once.Reset();
    end;

    // The find part's read from day 30: day 30, forward to day 49, day 30 again, back to day 10.
    local procedure Window() Result: Text
    var
        Day: Integer;
    begin
        Result := 'R30;';
        for Day := 31 to 49 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'R30;';
        for Day := 29 downto 10 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
    end;

    // The plain part's read from its first row: day 1 to day 20, then day 1.
    local procedure PlainRead() Result: Text
    var
        Day: Integer;
    begin
        for Day := 1 to 20 do
            Result += 'P' + Format(Day) + ';';
        Result += 'P1;';
    end;

    local procedure OneRead(Who: Text): Text
    begin
        exit('U(' + Who + ');F(=><)=Y:30;' + Window());
    end;

    local procedure TwoReads(): Text
    begin
        exit(OneRead('G') + 'R30;F(=>)=Y:30;' + Window());
    end;

    // The part's read when a host move's OnAfterGetRecord asks its Update again after the second read (probe PR 2118).
    local procedure Refill(): Text
    begin
        exit('U(G);R30;F(=>)=Y:30;' + Window());
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    var
        At: Integer;
    begin
        if Got = Want then
            exit;
        At := 1;
        while (At <= StrLen(Got)) and (At <= StrLen(Want)) and (CopyStr(Got, At, 1) = CopyStr(Want, At, 1)) do
            At += 1;
        Error('%1 at %2: got [%3] want [%4]', What, At, CopyStr(Got, At, 60), CopyStr(Want, At, 60));
    end;

    // Corpus PR 2007 OpenEdit_Open_PartReadsTwice.
    [Test]
    procedure OpenEdit_PeriodHost_ReadsTwice()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Period Walker";
        Host: TestPage "NB10489 Period Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Take();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(),
            '30|U(G/0):0;F(=><)=Y:30;' + Window() + 'R30;F(=>)=Y:30;' + Window());
        Host.Close();
    end;

    // Probe PR 2050 OpenEdit_Open_PartReadsTwice.
    [Test]
    procedure OpenEdit_ListHost_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|' + TwoReads());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2050 OpenView_Open_PartReadsTwice.
    [Test]
    procedure OpenView_ListHost_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2050 OpenEdit_UpdateTrue_PartReadsTwice.
    [Test]
    procedure OpenEdit_UpdateTrue_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, true);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    // Probe PR 2050 OpenEdit_TwoUpdates_PartReadsTwice.
    [Test]
    procedure OpenEdit_TwoUpdates_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 2, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    // Probe PR 2050 OpenEdit_CardHost_PartReadsTwice.
    [Test]
    procedure OpenEdit_CardHost_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    // Probe PR 2050 OpenView_CardHost_PartReadsTwice.
    [Test]
    procedure OpenView_CardHost_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    // Probe PR 2050 OpenEdit_PlainPart_ReadsAgainFromFirstRow.
    [Test]
    procedure OpenEdit_PlainPart_ReadsAgain()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '1|U(G);' + PlainRead() + PlainRead());
        Host.Close();
        Check('close', Walker.Take(), '');
    end;

    // Probe PR 2071 OpenEdit_ListPlus_PartEmptyOnOpenPage.
    [Test]
    procedure OpenEdit_EmptyOnOpenPage_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Empty Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|' + TwoReads());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2071 OpenEdit_HostOwnUpdateAfterPart (review of runner PR 10509, round 2, H4).
    [Test]
    procedure OpenEdit_HostOwnUpdateAfterPart_ReadsAsBC()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Own After Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(),
            '30|H;U(G);HU;F(=><)=Y:30;' + Window() + 'R30;F(=)=Y:30;R30;H;U(G);F(=>)=Y:30;' + Window());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2071 OpenEdit_HostOwnUpdateBeforePart.
    [Test]
    procedure OpenEdit_HostOwnUpdateBeforePart_ReadsAsBC()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Own Before Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(),
            '30|H;HU;U(G);F(=><)=Y:30;' + Window() + 'R30;F(=)=Y:30;R30;H;U(G);F(=>)=Y:30;' + Window());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2050 OpenEdit_PartNext_ReadsNothing.
    [Test]
    procedure OpenEdit_PartNext_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Host.Close();
        Check('close', Walker.Take(), 'R31;');
    end;

    // Probe PR 2050 OpenEdit_PartPrevious_ReadsNothing.
    [Test]
    procedure OpenEdit_PartPrevious_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('previous', Format(Host.Lines.Previous()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|29|');
        Host.Close();
        Check('close', Walker.Take(), 'R29;');
    end;

    // Probe PR 2050 OpenEdit_TwoHostRows_HostNextRefillsThePart: the host's Next after the open, then Close (review of runner
    // PR 10509, round 2, MED 2).
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
        Moved: Boolean;
    begin
        Seed(2, 1, false);
        Host.OpenEdit();
        Check('open', Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'A|30|' + TwoReads());
        Moved := Host.Next();
        Check('hostnext', Format(Moved) + '|' + Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(),
            'Yes|B|30|U(G);R30;F(=>)=Y:30;' + Window());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2050 OpenEdit_NoUpdate_PartReadsOnce: no Update, one read, as main.
    [Test]
    procedure OpenEdit_NoUpdate_OneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 0, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // Probe PR 2050 OpenEdit_AskFromOnOpenPage_PartReadsOnce: the host's OnOpenPage asks the Update, one read, as main (review of
    // runner PR 10509, round 2, MED 1).
    [Test]
    procedure OpenEdit_AskFromHostOnOpenPage_OneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Open Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|' + OneRead('O'));
        Host.Close();
    end;

    // Round 2, H1: the find part whose OnOpenPage ends with FindFirst (probe PR 2071 OpenEdit_ListPlus_PartFindFirst) is no
    // cell: main's single read with '=><'.
    [Test]
    procedure OpenEdit_FindFirstPart_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 First Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|O28;' + OneRead('G'));
        Host.Close();
    end;

    // The same on the Card host by OpenView (probe PR 2071 OpenView_CardHost_PartFindFirst).
    [Test]
    procedure OpenView_FindFirstPartCardHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 First Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|O28;' + OneRead('G'));
        Host.Close();
    end;

    // The part whose OnOpenPage ends with Get on day 29 (probe PR 2071 OpenView_CardHost_PartGetDay29).
    [Test]
    procedure OpenView_GetPartCardHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Get Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|O29;' + OneRead('G'));
        Host.Close();
    end;

    // Round 2, H2: the find part whose OnOpenPage sorts descending.
    [Test]
    procedure OpenEdit_KeyPart_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Key Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // H2: the find part whose procedure puts a row back before it asks.
    [Test]
    procedure OpenEdit_ReplacePart_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Replace Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // H2: the plain part whose OnOpenPage sorts descending before FindFirst: main's single read from day 60.
    [Test]
    procedure OpenEdit_DescPlainPart_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Desc Plain Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + CopyStr(Walker.Take(), 1, 20), '60|U(G);P60;P59;P58;P57');
        Host.Close();
    end;

    // Three host rows are a cell since probe PR 2118 (its `open` with three rows, OpenEdit_HostNextTwice_ThenClose).
    [Test]
    procedure OpenEdit_ThreeHostRows_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(3, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    // H3: a SubPageView on the part control, no SubPageLink.
    [Test]
    procedure OpenEdit_SubPageViewHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 View Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // H3: the Card host by OpenView with two asks (the two-ask cell is the ListPlus host by OpenEdit).
    [Test]
    procedure OpenView_CardHostTwoUpdates_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Card Host";
    begin
        Seed(1, 2, false);
        Host.OpenView();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // H4: the host's own Update(true).
    [Test]
    procedure OpenEdit_HostOwnUpdateTrue_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Own True Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'H;U(G);HU;F(=><)=Y:30;' + Window());
        Host.Close();
    end;

    // H4: the host that asks its own Update as a Card by OpenView.
    [Test]
    procedure OpenView_HostOwnUpdateCardHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Own Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Walker.Take(), 'H;U(G);HU;F(=><)=Y:30;' + Window());
        Host.Close();
    end;

    // Probe PR 2118 OpenEdit_HostGoToRecordThenNext_ThenClose: GoToRecord to the second host row refills the part twice, the
    // host's Next to the third once, and Close reads the row the part stands on.
    [Test]
    procedure OpenEdit_ThreeHostRows_GoToRecordThenHostNext()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(3, 1, false);
        Host.OpenEdit();
        Walker.Take();
        HostRow.Get('B');
        Check('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill() + Refill());
        Check('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|C|' + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_HostNextTwice_ThenClose: each Next of the host refills the part.
    [Test]
    procedure OpenEdit_ThreeHostRows_HostNextTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(3, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill());
        Check('next2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|C|' + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_HostGoToRecordSecondRow_ThenClose (review of runner PR 10509, round 3: was refused).
    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordThenClose()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2, 1, false);
        Host.OpenEdit();
        Walker.Take();
        HostRow.Get('B');
        Check('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill() + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_HostNextThenGoToRecord_ThenClose (round 3: was refused).
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextThenGoToRecord()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill());
        HostRow.Get('A');
        Check('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|A|' + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_PartNextTwice_ThenClose (round 3: was refused).
    [Test]
    procedure OpenEdit_PartNextTwice_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Check('next2', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|32|');
        Host.Close();
        Check('close', Walker.Take(), 'R32;');
    end;

    // Round 1: the test opens no TestPage itself (RunModal), so no cell.
    [Test]
    [HandlerFunctions('ListHostHandler')]
    procedure RunModal_ListHost_MainsRead()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
    begin
        Seed(1, 1, false);
        HostRow.Get('A');
        Page.RunModal(Page::"NB10489 List Host", HostRow);
        Check('open', Walker.Take(), OneRead('G'));
    end;

    [ModalPageHandler]
    procedure ListHostHandler(var Host: TestPage "NB10489 List Host")
    begin
        Host.OK().Invoke();
    end;

    // Round 1: a trapped Page.Run, no cell.
    [Test]
    procedure TrapPageRun_ListHost_MainsRead()
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        HostRow.Get('A');
        Host.Trap();
        Page.Run(Page::"NB10489 List Host", HostRow);
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // Round 1: the host has an (empty) OnAfterGetCurrRecord.
    [Test]
    procedure OpenEdit_CurrHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Curr Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // Round 2, MED 1, kept: the host has an empty OnOpenPage, and OnAfterGetRecord still asks.
    [Test]
    procedure OpenEdit_EmptyHostOnOpenPage_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Open Page Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // Round 1: the host has a second part; the first part's read is main's.
    [Test]
    procedure OpenEdit_TwoPartHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Two Part Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', CopyStr(Walker.Take(), 1, StrLen(OneRead('G'))), OneRead('G'));
        Host.Close();
    end;

    // Round 1: the part has an OnAfterGetCurrRecord; no second Find('=>') after the open read.
    [Test]
    procedure OpenEdit_PartWithCurrRecord_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Curr Part Host";
        Log: Text;
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Log := Walker.Take();
        if StrPos(Log, 'F(=>)') <> 0 then
            Error('open: %1', CopyStr(Log, 1, 250));
        Host.Close();
    end;

    // Round 1: three asks (the cells ask once or twice).
    [Test]
    procedure OpenEdit_ThreeUpdates_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 3, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead('G'));
        Host.Close();
    end;

    // Round 1: the plain part asked Update(true) (its cells ask Update(false)).
    [Test]
    procedure OpenEdit_PlainPartUpdateTrue_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Host";
    begin
        Seed(1, 1, true);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U(G);' + PlainRead());
        Host.Close();
    end;

    // Round 1: the plain part on a Card host.
    [Test]
    procedure OpenEdit_PlainPartCardHost_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Card Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U(G);' + PlainRead());
        Host.Close();
    end;

    // Round 1: the plain part's OnOpenPage ends with Get on day 2 (probe PR 2071 OpenEdit_ListPlus_PlainPartGetDay2). Main
    // reads it from day 1, unlike BC (issue 10534).
    [Test]
    procedure OpenEdit_PlainGetPart_MainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Get Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U(G);' + PlainRead());
        Host.Close();
    end;
}

// The host's moves after the second read at the open that no cell measured yet (probe PR 2118 measures them in its second
// round): main reads as after its single read; the head refuses the host's close. In a codeunit of their own, so no other test runs after a refused step.
codeunit 51482 "NB10489 Refused Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer)
    var
        HostRow: Record "NB10489 Day Host";
        Walker: Codeunit "NB10489 Walker";
        i: Integer;
    begin
        HostRow.DeleteAll();
        for i := 1 to Rows do begin
            HostRow.Code := CopyStr('ABC', i, 1);
            HostRow.Insert();
        end;
        Walker.SetAsk(1, false, false);
        Walker.Take();
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: got [%2] want [%3]', What, CopyStr(Got, 1, 60), CopyStr(Want, 1, 60));
    end;

    // The host's GoToKey to the second row, then Close.
    [Test]
    procedure OpenEdit_HostGoToKeyThenClose_Refused()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2);
        Host.OpenEdit();
        Host.GoToKey('B');
        Walker.Take();
        Host.Close();
        Check('close', Walker.Take(), '');
    end;

    // The host's Next on its only row, then Close.
    [Test]
    procedure OpenEdit_HostNextOnLastRowThenClose_Refused()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1);
        Host.OpenEdit();
        Check('next', Format(Host.Next()), 'No');
        Walker.Take();
        Host.Close();
        Check('close', Walker.Take(), '');
    end;

    // The host's Next, then Previous back to the first row, then Close.
    [Test]
    procedure OpenEdit_HostNextThenPreviousThenClose_Refused()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2);
        Host.OpenEdit();
        Host.Next();
        Check('previous', Format(Host.Previous()) + '|' + Host.Code.Value(), 'Yes|A');
        Walker.Take();
        Host.Close();
        Check('close', Walker.Take(), '');
    end;
}

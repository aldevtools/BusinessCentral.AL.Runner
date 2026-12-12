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
    local procedure Window(): Text
    begin
        exit(WindowFrom(30));
    end;

    // The find part's read from day From: day From, forward 19 days, day From again, back 20 days.
    local procedure WindowFrom(From: Integer) Result: Text
    var
        Day: Integer;
    begin
        Result := 'R' + Format(From) + ';';
        for Day := From + 1 to From + 19 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'R' + Format(From) + ';';
        for Day := From - 1 downto From - 20 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
    end;

    // The part's Next onto the last row its window holds (day 49): it reads days 48 and 49, then on to day 60 and past it.
    local procedure ReadOn() Result: Text
    var
        Day: Integer;
    begin
        Result := 'R48;R49;';
        for Day := 50 to 60 do
            Result += 'N(1)=1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'N(1)=0:60;';
    end;

    // The part's Previous on the top row its window holds (day 10): it steps up to day 1 and answers No.
    local procedure StepUp() Result: Text
    var
        Day: Integer;
    begin
        for Day := 9 downto 1 do
            Result += 'N(-1)=-1:' + Format(Day) + ';R' + Format(Day) + ';';
        Result += 'N(-1)=0:1;';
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
        exit(RefillFrom(30));
    end;

    // The same with the part on day Day.
    local procedure RefillFrom(Day: Integer): Text
    begin
        exit('U(G);R' + Format(Day) + ';F(=>)=Y:' + Format(Day) + ';' + WindowFrom(Day));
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

    // Probe PR 2118 OpenEdit_HostGoToKey_ThenClose: GoToKey to the second host row refills the part twice, as GoToRecord does.
    [Test]
    procedure OpenEdit_TwoHostRows_GoToKeyThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('gotokey', Format(Host.GoToKey('B')) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill() + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_HostNextOnLastRow_ThenClose: the host's Next on its only row answers No and reads nothing.
    [Test]
    procedure OpenEdit_HostNextOnLastRow_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'No|A|');
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Probe PR 2118 OpenEdit_HostNextThenPrevious_ThenClose: Previous after the host's Next refills the part once.
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextThenPrevious()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(2, 1, false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|B|' + Refill());
        Check('previous', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Walker.Take(), 'Yes|A|' + Refill());
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    // Review of runner PR 10509, third pass round 2, HIGH 1: value reads read nothing (probe PR 2118: each step reads the
    // host's and the part's field, and the logs show no read for them), however many; after 40 of them, more than the 32 calls
    // a page's call history keeps, the part's Next and Close read as after none (OpenEdit_PartNext_ThenClose).
    [Test]
    procedure OpenEdit_ManyValueReads_ThenPartNextThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
        Seen: Text;
        i: Integer;
    begin
        Seed(1, 1, false);
        Host.OpenEdit();
        Walker.Take();
        for i := 1 to 40 do
            Seen := Host.Lines."Day No.".Value();
        Check('reads', Seen + '|' + Walker.Take(), '30|');
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Host.Close();
        Check('close', Walker.Take(), 'R31;');
    end;

    // Review of runner PR 10509, third pass round 2, HIGH 3: probe PR 2126 OpenView_ListPlus_PartNext_ThenClose and
    // OpenView_ListPlus_PartNextTwice_ThenClose, the OpenView twins of OpenEdit_PartNext_ThenClose and
    // OpenEdit_PartNextTwice_ThenClose: the part's Next reads nothing, and the Close reads the row it landed on.
    [Test]
    procedure OpenView_PartNext_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Walker.Take(), TwoReads());
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Host.Close();
        Check('close', Walker.Take(), 'R31;');
    end;

    [Test]
    procedure OpenView_PartNextTwice_ThenClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
    begin
        Seed(1, 1, false);
        Host.OpenView();
        Check('open', Walker.Take(), TwoReads());
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Check('next2', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|32|');
        Host.Close();
        Check('close', Walker.Take(), 'R32;');
    end;

    // Rows host rows by OpenEdit, the part's Next to day 31 first when PartNext; then the test changes what the part's procedure
    // asks (Updates Update(Saves), the rows kept when KeepRows) and makes the Steps, separated by '/': the host's Next ('NEXT'),
    // Previous, First or Last, GoToRecord to the row it stands on ('SAME'), to the second row ('SECOND') or to a row the table
    // does not hold ('MISSING'), GoToKey to the second row ('GOTOKEY'); the part's Next, Previous, First or Last ('PARTNEXT',
    // ...), Next 19 times ('PARTNEXT19') or Previous 21 times ('PARTPREVIOUS21'); then Close. Moves gets each step's answer
    // (for a part step how many landed), the rows shown and the reads, '/' between steps; Closes the reads of the Close.
    local procedure MoveAfterAsk(Rows: Integer; PartNext: Boolean; Updates: Integer; Saves: Boolean; KeepRows: Boolean; Steps: Text; var Moves: Text; var Closes: Text)
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
        Step: Text;
    begin
        Seed(Rows, 1, false);
        Host.OpenEdit();
        Check('open', Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'A|30|' + TwoReads());
        if PartNext then
            Check('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Walker.SetAsk(Updates, Saves, KeepRows);
        Moves := '';
        foreach Step in Steps.Split('/') do begin
            if Moves <> '' then
                Moves += '/';
            if Step.StartsWith('PART') then
                Moves += Format(PartStep(Host, Step))
            else
                Moves += HostStep(Host, Step);
            Moves += '|' + Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take();
        end;
        Host.Close();
        Closes := Walker.Take();
    end;

    local procedure HostStep(var Host: TestPage "NB10489 List Host"; Step: Text): Text
    var
        HostRow: Record "NB10489 Day Host";
    begin
        case Step of
            'SAME', 'SECOND', 'MISSING':
                begin
                    case Step of
                        'SAME':
                            HostRow.Get('A');
                        'SECOND':
                            HostRow.Get('B');
                        else
                            HostRow.Code := 'Z';
                    end;
                    exit(Format(Host.GoToRecord(HostRow)));
                end;
            'GOTOKEY':
                exit(Format(Host.GoToKey('B')));
            'PREVIOUS':
                exit(Format(Host.Previous()));
            'FIRST':
                exit(Format(Host.First()));
            'LAST':
                exit(Format(Host.Last()));
            else
                exit(Format(Host.Next()));
        end;
    end;

    // The part's step: how many of its moves landed.
    local procedure PartStep(var Host: TestPage "NB10489 List Host"; Step: Text) Landed: Integer
    var
        i: Integer;
    begin
        case Step of
            'PARTNEXT19':
                for i := 1 to 19 do
                    if Host.Lines.Next() then
                        Landed += 1;
            'PARTPREVIOUS21':
                for i := 1 to 21 do
                    if Host.Lines.Previous() then
                        Landed += 1;
            'PARTPREVIOUS':
                if Host.Lines.Previous() then
                    Landed := 1;
            'PARTFIRST':
                if Host.Lines.First() then
                    Landed := 1;
            'PARTLAST':
                if Host.Lines.Last() then
                    Landed := 1;
            else
                if Host.Lines.Next() then
                    Landed := 1;
        end;
    end;

    // The part's Next (Forward) or Previous Times times after the second read, by OpenEdit or OpenView of one host row, then
    // Close. Moves gets how many landed, the part's row and the reads; Closes the reads of the Close.
    local procedure PartMovesThenClose(View: Boolean; Forward: Boolean; Times: Integer; var Moves: Text; var Closes: Text)
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 List Host";
        Landed: Integer;
        i: Integer;
    begin
        Seed(1, 1, false);
        if View then
            Host.OpenView()
        else
            Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        for i := 1 to Times do
            if Forward then begin
                if Host.Lines.Next() then
                    Landed += 1;
            end else
                if Host.Lines.Previous() then
                    Landed += 1;
        Moves := Format(Landed) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.Close();
        Closes := Walker.Take();
    end;

    // Review of runner PR 10509, third pass round 2, HIGH 2: probe PR 2126 OpenEdit_TwoHostRows_HostNextAsksUpdateTrue,
    // ..AsksTwoUpdates and ..KeepsRows: the host's Next refills the part as one Update(false) does, on each supported major.
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 1, true, false, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksTwoUpdates()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 2, false, false, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextKeepsRows()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 1, false, true, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    // Probe PR 2126 OpenEdit_TwoHostRows_HostNextAsksNoUpdate: with no Update asked and the part's rows emptied, BC 29 still
    // refills the part on the host's Next and BC 27 and 28 read nothing of it (#if BC29PLUS there); the Close reads R30; on
    // each. A neighbor app gets no per-major preprocessor symbol, so this test takes either measured move; al-version
    // host_move_refills_emptied_part holds which major reads which.
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksNoUpdate()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 0, false, false, 'NEXT', Moves, Closes);
        if Moves <> 'Yes|B|30|U(G);' then
            Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    // Review of runner PR 10509, third pass, round 3, HIGH 1 (refused in round 2): two Update(true) and three Update(false)
    // refill as one Update(false) does (probe PR 2146 OpenEdit_HostNext_AsksTwoUpdateTrue_ThenClose and
    // OpenEdit_HostNext_AsksThreeUpdates_ThenClose, the same on BC 27.5, 28.5 and 29.0).
    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksTwoUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 2, true, false, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksThreeUpdates()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 3, false, false, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    // HIGH 2: the asks on the other moves and row states (probe PR 2146 OpenEdit_<move>_Asks<asks>_ThenClose, the same on each
    // supported major): GoToRecord to the row the host stands on refills once, to the second row twice; Next over three rows
    // once per Next.
    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSameRowAsksUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 1, true, false, 'SAME', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|A|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSameRowAsksTwoUpdates()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 2, false, false, 'SAME', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|A|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSecondRowAsksUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 1, true, false, 'SECOND', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|B|30|' + Refill() + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSecondRowAsksTwoUpdates()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 2, false, false, 'SECOND', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|B|30|' + Refill() + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_ThreeHostRows_HostNextTwiceAsksUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(3, false, 1, true, false, 'NEXT/NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill() + '/Yes|C|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_ThreeHostRows_HostNextTwiceAsksTwoUpdates()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(3, false, 2, false, false, 'NEXT/NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|' + Refill() + '/Yes|C|30|' + Refill());
        Check('close', Closes, 'R30;');
    end;

    // Rows kept: an ask refills as with the rows emptied (OpenEdit_HostGoToRecordSecondRow_AsksUpdateTrue_KeepsRows_ThenClose);
    // no ask reads nothing of the part on each supported major, and the moves' reads of the parts leave it alone too
    // (OpenEdit_HostNext_AsksNoUpdate_KeepsRows_ThenClose, OpenEdit_HostGoToRecordSecondRow_AsksNoUpdate_KeepsRows_ThenClose).
    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSecondRowAsksUpdateTrueKeepsRows()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 1, true, true, 'SECOND', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|B|30|' + Refill() + Refill());
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextAsksNoUpdateKeepsRows()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 0, false, true, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|30|U(G);');
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSecondRowAsksNoUpdateKeepsRows()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 0, false, true, 'SECOND', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|B|30|U(G);U(G);');
        Check('close', Closes, 'R30;');
    end;

    // No ask with the rows emptied: BC 29 refills on each host read, BC 27 and 28 read nothing
    // (OpenEdit_HostGoToRecordSecondRow_AsksNoUpdate_ThenClose, #if BC29PLUS; al-version host_move_refills_emptied_part).
    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSecondRowAsksNoUpdate()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, false, 0, false, false, 'SECOND', Moves, Closes);
        if Moves <> 'Yes|B|30|U(G);U(G);' then
            Check('gotorecord', Moves, 'Yes|B|30|' + Refill() + Refill());
        Check('close', Closes, 'R30;');
    end;

    // The part moved off day 30 by its Next first: the host's move refills it from day 31
    // (OpenEdit_PartNextThenHostNext_AsksUpdateTrue_ThenClose, OpenEdit_PartNextThenHostGoToRecordSecondRow_AsksTwoUpdates_KeepsRows_ThenClose).
    [Test]
    procedure OpenEdit_TwoHostRows_PartNextThenHostNextAsksUpdateTrue()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, true, 1, true, false, 'NEXT', Moves, Closes);
        Check('hostnext', Moves, 'Yes|B|31|' + RefillFrom(31));
        Check('close', Closes, 'R31;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_PartNextThenGoToRecordSecondRowAsksTwoUpdatesKeepsRows()
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(2, true, 2, false, true, 'SECOND', Moves, Closes);
        Check('gotorecord', Moves, 'Yes|B|31|' + RefillFrom(31) + RefillFrom(31));
        Check('close', Closes, 'R31;');
    end;

    // HIGH 3: the part's moves past the rows its window holds (probe PR 2146 <cell>_PartNext<k>Times_ThenClose and
    // _PartPrevious<k>Times_ThenClose, the same on every open cell and each supported major). Next 18 times stays inside the
    // window; the 19th reads on to the end of the rows, the 20th lands without reading; Close reads the row the part stands on.
    [Test]
    procedure OpenEdit_PartNext18Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(false, true, 18, Moves, Closes);
        Check('next', Moves, '18|48|');
        Check('close', Closes, 'R48;');
    end;

    [Test]
    procedure OpenEdit_PartNext19Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(false, true, 19, Moves, Closes);
        Check('next', Moves, '19|49|' + ReadOn());
        Check('close', Closes, 'R49;');
    end;

    [Test]
    procedure OpenEdit_PartNext20Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(false, true, 20, Moves, Closes);
        Check('next', Moves, '20|50|' + ReadOn());
        Check('close', Closes, 'R50;');
    end;

    [Test]
    procedure OpenView_PartNext18Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(true, true, 18, Moves, Closes);
        Check('next', Moves, '18|48|');
        Check('close', Closes, 'R48;');
    end;

    [Test]
    procedure OpenView_PartNext19Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(true, true, 19, Moves, Closes);
        Check('next', Moves, '19|49|' + ReadOn());
        Check('close', Closes, 'R49;');
    end;

    [Test]
    procedure OpenView_PartNext20Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(true, true, 20, Moves, Closes);
        Check('next', Moves, '20|50|' + ReadOn());
        Check('close', Closes, 'R50;');
    end;

    // Previous 20 times lands on the top row the window holds; the 21st steps up to day 1 and answers No, and Close reads the
    // row the part stands on; a 22nd then lands on day 9.
    [Test]
    procedure OpenEdit_PartPrevious21Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(false, false, 21, Moves, Closes);
        Check('previous', Moves, '20|10|' + StepUp());
        Check('close', Closes, 'R10;');
    end;

    [Test]
    procedure OpenView_PartPrevious21Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(true, false, 21, Moves, Closes);
        Check('previous', Moves, '20|10|' + StepUp());
        Check('close', Closes, 'R10;');
    end;

    [Test]
    procedure OpenEdit_PartPrevious22Times_ThenClose()
    var
        Moves: Text;
        Closes: Text;
    begin
        PartMovesThenClose(false, false, 22, Moves, Closes);
        Check('previous', Moves, '21|9|' + StepUp());
        Check('close', Closes, 'R9;');
    end;

    // Review of runner PR 10509, third pass, round 4, HIGH 1: each other host move with the part's rows kept (probe PR 2158
    // OpenEdit_<move>_AsksNoUpdate_KeepsRows_ThenClose, _AsksUpdateTrue_KeepsRows_ and _AsksTwoUpdates_KeepsRows_, the same on
    // each supported major). Want holds the steps' answers with '#' for each host read: no Update reads nothing of the part
    // (U(G);), one Update(true) and two Update(false) refill it once per host read; Close reads R30;.
    local procedure CheckKeptRows(Rows: Integer; Steps: Text; Want: Text)
    var
        Moves: Text;
        Closes: Text;
    begin
        MoveAfterAsk(Rows, false, 0, false, true, Steps, Moves, Closes);
        Check(Steps + ' no update', Moves, Want.Replace('#', 'U(G);'));
        Check('close', Closes, 'R30;');
        MoveAfterAsk(Rows, false, 1, true, true, Steps, Moves, Closes);
        Check(Steps + ' update true', Moves, Want.Replace('#', Refill()));
        Check('close', Closes, 'R30;');
        MoveAfterAsk(Rows, false, 2, false, true, Steps, Moves, Closes);
        Check(Steps + ' two updates', Moves, Want.Replace('#', Refill()));
        Check('close', Closes, 'R30;');
    end;

    [Test]
    procedure OpenEdit_ThreeHostRows_HostNextTwiceKeepsRows()
    begin
        CheckKeptRows(3, 'NEXT/NEXT', 'Yes|B|30|#/Yes|C|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordSameRowKeepsRows()
    begin
        CheckKeptRows(2, 'SAME', 'Yes|A|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToRecordMissingRowKeepsRows()
    begin
        CheckKeptRows(2, 'MISSING', 'No|A|30|###');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_GoToKeyKeepsRows()
    begin
        CheckKeptRows(2, 'GOTOKEY', 'Yes|B|30|##');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextThenPreviousKeepsRows()
    begin
        CheckKeptRows(2, 'NEXT/PREVIOUS', 'Yes|B|30|#/Yes|A|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostNextThenFirstKeepsRows()
    begin
        CheckKeptRows(2, 'NEXT/FIRST', 'Yes|B|30|#/Yes|A|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostLastKeepsRows()
    begin
        CheckKeptRows(2, 'LAST', 'Yes|B|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostFirstKeepsRows()
    begin
        CheckKeptRows(2, 'FIRST', 'Yes|A|30|#');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_HostPreviousKeepsRows()
    begin
        CheckKeptRows(2, 'PREVIOUS', 'No|A|30|');
    end;

    [Test]
    procedure OpenEdit_OneHostRow_HostNextKeepsRows()
    begin
        CheckKeptRows(1, 'NEXT', 'No|A|30|');
    end;

    // HIGH 2: the part's moves after a host Next or GoToRecord to the second row whose read asks no Update, the part's rows
    // emptied or kept (probe PR 2158 OpenEdit_HostNext_AsksNoUpdate_Then<part move>_ThenClose, its _KeepsRows_ twin and the
    // same for OpenEdit_HostGoToRecordSecondRow_): the part moves as it did before the host move, on each supported major.
    // The host read itself reads nothing of the part with the rows kept; with them emptied BC 29 refills it and BC 27 and 28
    // read nothing (#if BC29PLUS there; al-version host_move_refills_emptied_part), so this takes either. The part's Last:
    // codeunit "NB10489 Refused Tests".
    local procedure CheckPartAfterNoAsk(PartStep: Text; Want: Text; WantClose: Text)
    var
        Moves: Text;
        Closes: Text;
        HostWant: Text;
        Refilled: Text;
        Second: Boolean;
        KeepRows: Boolean;
        Cell: Integer;
    begin
        for Cell := 0 to 3 do begin
            Second := Cell >= 2;
            KeepRows := Cell mod 2 = 1;
            if Second then begin
                MoveAfterAsk(2, false, 0, false, KeepRows, 'SECOND/' + PartStep, Moves, Closes);
                HostWant := 'Yes|B|30|U(G);U(G);';
                Refilled := 'Yes|B|30|' + Refill() + Refill();
            end else begin
                MoveAfterAsk(2, false, 0, false, KeepRows, 'NEXT/' + PartStep, Moves, Closes);
                HostWant := 'Yes|B|30|U(G);';
                Refilled := 'Yes|B|30|' + Refill();
            end;
            if not KeepRows and (Moves <> HostWant + '/' + Want) then
                HostWant := Refilled;
            Check(PartStep, Moves, HostWant + '/' + Want);
            Check('close', Closes, WantClose);
        end;
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartNext()
    begin
        CheckPartAfterNoAsk('PARTNEXT', '1|B|31|', 'R31;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartPrevious()
    begin
        CheckPartAfterNoAsk('PARTPREVIOUS', '1|B|29|', 'R29;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartFirst()
    begin
        CheckPartAfterNoAsk('PARTFIRST', '1|B|1|R30;R10;' + StepUp(), '');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartNext19Times()
    begin
        CheckPartAfterNoAsk('PARTNEXT19', '19|B|49|' + ReadOn(), 'R49;');
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_NoAskThenPartPrevious21Times()
    begin
        CheckPartAfterNoAsk('PARTPREVIOUS21', '20|B|10|' + StepUp(), 'R10;');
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

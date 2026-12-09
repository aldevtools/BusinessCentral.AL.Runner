// The measured shapes read the part twice at the open, as BC does (corpus PR 2007 OpenEdit_Open_PartReadsTwice; corpus PR 2050
// for OpenView, a Card host, Update(true), two updates, two host rows, the plain part, and what Close and Next do after it).
// Every shape next to them that no cell measures, one fact changed, keeps main's single read: those tests expect main's values.
codeunit 51461 "NB10489 Tests"
{
    Subtype = Test;

    local procedure Seed(TwoRows: Boolean)
    var
        HostRow: Record "NB10489 Host";
        Walker: Codeunit "NB10489 Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        if TwoRows then begin
            HostRow.Code := 'B';
            HostRow.Insert();
        end;
        Walker.SetAsk(1, false);
        Walker.Take();
    end;

    // The part's read from day 30: 20 rows on, day 30 again, 20 rows back.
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

    local procedure OneRead(): Text
    begin
        exit('U;F(=><)=Y:30;' + Window());
    end;

    local procedure TwoReads(): Text
    begin
        exit(OneRead() + 'R30;F(=>)=Y:30;' + Window());
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: %2', What, CopyStr(Got, 1, 250));
    end;

    [Test]
    procedure OpenEdit_Measured_PartReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Host.Lines."Day No.".Value() + '|' + Walker.Take(), '30|' + TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_Measured_ThenClose_ReadsTheRowItStandsOn()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Walker.Take();
        Host.Close();
        Check('close', Walker.Take(), 'R30;');
    end;

    [Test]
    procedure OpenEdit_Measured_ThenPartNext_ReadsNothing()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Host.Close();
        Check('close', Walker.Take(), 'R31;');
    end;

    [Test]
    procedure OpenEdit_NoUpdate_OneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(0, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenView_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenView();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure RunModal_KeepsOneRead()
    var
        HostRow: Record "NB10489 Host";
        Walker: Codeunit "NB10489 Walker";
    begin
        Seed(false);
        HostRow.Get('A');
        Page.RunModal(Page::"NB10489 Host", HostRow);
        Check('open', Walker.Take(), OneRead());
    end;

    [ModalPageHandler]
    procedure HostHandler(var Host: TestPage "NB10489 Host")
    begin
        Host.OK().Invoke();
    end;

    [Test]
    procedure TrapPageRun_KeepsOneRead()
    var
        HostRow: Record "NB10489 Host";
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        HostRow.Get('A');
        Host.Trap();
        Page.Run(Page::"NB10489 Host", HostRow);
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_UpdateTrue_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(1, true);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_TwoUpdates_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(2, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(true);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardHost_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Card Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CurrHost_OneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Curr Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_OpenPageHost_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Open Page Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_TwoPartHost_KeepsMainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Two Part Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', CopyStr(Walker.Take(), 1, StrLen(OneRead())), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_PartWithCurrRecord_KeepsMainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Curr Part Host";
        Log: Text;
    begin
        Seed(false);
        Host.OpenEdit();
        Log := Walker.Take();
        // Main's read of such a part: no second Find('=>') after the open read.
        if StrPos(Log, 'F(=>)') <> 0 then
            Error('open: %1', CopyStr(Log, 1, 250));
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_ThreeUpdates_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(3, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    local procedure PlainRead() Result: Text
    var
        Day: Integer;
    begin
        for Day := 1 to 20 do
            Result += 'P' + Format(Day) + ';';
        Result += 'P1;';
    end;

    [Test]
    procedure OpenEdit_PlainPart_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U;' + PlainRead() + PlainRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_PlainPart_UpdateTrue_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Host";
    begin
        Seed(false);
        Walker.SetAsk(1, true);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U;' + PlainRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_PlainPartCardHost_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Card Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U;' + PlainRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_PartWithEmptyOnOpenPage_ReadsTwice()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Open Page Part Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), TwoReads());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_PlainPartOnDayTwo_KeepsMainsRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Plain Day Two Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), 'U;' + PlainRead());
        Host.Close();
    end;
}

// The host asks its own CurrPage.Update with its part's at the open (probe PR 2071 OpenEdit_HostOwnUpdateAfterPart and
// ..BeforePart): refused. A codeunit of their own, so no other test runs after a refused step.
codeunit 51471 "NB10489 Refused Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        HostRow: Record "NB10489 Host";
        Walker: Codeunit "NB10489 Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetAsk(1, false);
        Walker.Take();
    end;

    // The part's read from day 30: 20 rows on, day 30 again, 20 rows back.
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

    local procedure OneRead(): Text
    begin
        exit('U;F(=><)=Y:30;' + Window());
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: %2', What, CopyStr(Got, 1, 250));
    end;

    [Test]
    procedure OpenEdit_HostUpdateAfterPart_Refused()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Self After Host";
    begin
        Seed();
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_HostUpdateBeforePart_Refused()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Self Before Host";
    begin
        Seed();
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;
}

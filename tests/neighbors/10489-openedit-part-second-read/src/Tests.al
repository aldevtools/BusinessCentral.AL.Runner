// The measured shape reads the part twice at OpenEdit, as BC does (corpus PR 2007 OpenEdit_Open_PartReadsTwice). Every shape
// next to it, one fact changed, keeps main's single read: the values those tests expect are main's.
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
    procedure OpenEdit_Measured_ThenClose_MainsClose()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Walker.Take();
        Host.Close();
        Check('close', Walker.Take(), '');
    end;

    [Test]
    procedure OpenEdit_Measured_ThenPartNext_MainsMove()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Walker.Take();
        Check('next', Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take(), 'Yes|31|');
        Host.Close();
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
    procedure OpenView_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Host.OpenView();
        Check('open', Walker.Take(), OneRead());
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
    procedure OpenEdit_UpdateTrue_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(1, true);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_TwoUpdates_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(false);
        Walker.SetAsk(2, false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_TwoHostRows_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Host";
    begin
        Seed(true);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardHost_KeepsMainsOneRead()
    var
        Walker: Codeunit "NB10489 Walker";
        Host: TestPage "NB10489 Card Host";
    begin
        Seed(false);
        Host.OpenEdit();
        Check('open', Walker.Take(), OneRead());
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
}

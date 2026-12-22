// Neighbor shapes of al-runner PR 10673 (issue 10668): a part's second read and a Card's call-source field at the host's row
// read, served by state (pages/part_find_again_at_open.rs), over pages that are no probe's. A test that serves expects the
// second read; a test of a state no cell measures expects main's one read. Each test opens its page itself before the open
// it checks, since only an open of a page the session opened before is served.
codeunit 70663 "PF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PF Log";

    local procedure Seed(Mode: Integer)
    var
        H: Record "PF Stored Host";
        L: Record "PF Part Row";
    begin
        H.DeleteAll();
        L.DeleteAll();
        H.Init(); H.Code := 'H1'; H.Title := 'One'; H.Note := 'N1'; H.Insert();
        Log.SetMode(Mode);
        Log.Clear();
    end;

    local procedure Check(Have: Text; Want: Text)
    begin
        if Have <> Want then
            Error('have %1, want %2', Have, Want);
    end;

    [Test]
    procedure StoredCard_FactBox_FiveRows_ReadsTwice()
    var
        C: TestPage "PF Card Stored";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'U;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;F:=>=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    [Test]
    procedure LinkedPart_ReadsOnce()
    var
        C: TestPage "PF Card Linked";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'LU;LF:=><=No;');
    end;

    [Test]
    procedure ListHost_ReadsOnce()
    var
        C: TestPage "PF List Host";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'U;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    [Test]
    procedure TwoAsks_ReadsOnce()
    var
        C: TestPage "PF Card Two Asks";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'U1;U2;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    [Test]
    procedure UpdateTrue_ReadsOnce()
    var
        C: TestPage "PF Card Save Ask";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'US;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    [Test]
    procedure PartRecNotOnFirstRow_ReadsOnce()
    var
        C: TestPage "PF Card Stored";
    begin
        Seed(1);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        // One find only: the part is not read a second time.
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure EmptyPart_ReadsOnce()
    var
        C: TestPage "PF Card Stored";
    begin
        Seed(2);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'U;F:=><=No;');
    end;

    [Test]
    procedure FirstOpenInSession_ReadsOnce()
    var
        C: TestPage "PF Card Cold";
    begin
        Seed(0);
        C.OpenView();
        Check(Log.Dump(), 'U;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    [Test]
    procedure OpenEdit_Reopen_ReadsOnce()
    var
        C: TestPage "PF Card Stored";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenEdit();
        Check(Log.Dump(), 'U;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;');
    end;

    // The field's source ran at the open: a later read runs nothing.
    [Test]
    procedure PartWithAfterGetCurrRecord_ReadsOnce()
    var
        C: TestPage "PF Card Curr";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure PartRowsPastTheWindow_ReadsOnce()
    var
        C: TestPage "PF Card Many";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure SecondFindNoRow_OpenPasses()
    var
        C: TestPage "PF Card Find Once";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        Check(Log.Dump(), 'U;F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;F:=>=No;');
    end;

    [Test]
    procedure ListPartInFactBoxes_ReadsOnce()
    var
        C: TestPage "PF Card FactBox List";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure TwoPartsAsked_ReadsOnce()
    var
        C: TestPage "PF Card Two Parts";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure EarlierOpenEdit_ReadsOnce()
    var
        C: TestPage "PF Card Stored";
    begin
        Seed(0);
        C.OpenEdit();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure PartExtAfterGetCurrRecord_ReadsOnce()
    var
        C: TestPage "PF Card Ext";
    begin
        Seed(0);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        if StrPos(Log.Dump(), 'F:=>=') <> 0 then
            Error('log %1', Log.Dump());
    end;
}

// Each test opens its host and reads the part. The shapes the probe did not measure are refused by the head; what row BC
// opens on there is not known, so those tests read the part and assert nothing about it (review of runner PR 10543, round 1,
// H1). The tests whose head keeps main's path assert main's result; they are in a codeunit of their own, so no refusal runs
// before them. The probe's own cell and the shapes one fact away from it: Cell.al.
codeunit 70540 "NB534 Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB534 Log";

    local procedure Initialize()
    var
        HostRow: Record "NB534 Host";
        StoredRow: Record "NB534 Stored Row";
        No: Integer;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        StoredRow.DeleteAll();
        for No := 1 to 3 do begin
            StoredRow.Code := 'A';
            StoredRow."No." := No;
            StoredRow.Insert();
        end;
        Log.Take();
    end;

    // The probe's shape on objects that are not the probe's (rows 1 to 30, Ask(Save)): not the cell.
    [Test]
    procedure OpenEdit_AskHost_GetPart_Refused()
    var
        Host: TestPage "NB534 Ask Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    [Test]
    procedure OpenView_AskHost_GetPart_Refused()
    var
        Host: TestPage "NB534 Ask Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenView();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_AskTrueHost_GetPart_Refused()
    var
        Host: TestPage "NB534 Ask True Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    // H3: the part's own OnOpenPage gets row 2.
    [Test]
    procedure OpenEdit_QuietHost_GetPart_Refused()
    var
        Host: TestPage "NB534 Quiet Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardAskHost_GetPart_Refused()
    var
        Host: TestPage "NB534 Card Ask Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardPartHost_CardPartGet_Refused()
    var
        Host: TestPage "NB534 Card Part Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    // H3: the extension's OnOpenPage gets row 2.
    [Test]
    procedure OpenEdit_ExtHost_ExtensionOnOpenPageGet_Refused()
    var
        Host: TestPage "NB534 Ext Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_StoredHost_LinkedPartGet_Refused()
    var
        Host: TestPage "NB534 Stored Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    // H2: the same Card host on a row.
    [Test]
    procedure OpenView_TwoRowCardHost_OnARow_Refused()
    var
        Host: TestPage "NB534 Two Row Card Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenView();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    // H4: Get of row 0 (the blank key) after row -1.
    [Test]
    procedure OpenEdit_ZeroGetHost_Refused()
    var
        Host: TestPage "NB534 Zero Get Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;

    // H4: Get of row 1 after rows -1 and 0.
    [Test]
    procedure OpenEdit_OneGetHost_Refused()
    var
        Host: TestPage "NB534 One Get Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value();
        Host.Close();
    end;
}

// The head keeps main's path: each asserts main's result.
codeunit 70541 "NB534 Control Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB534 Log";

    local procedure Initialize()
    var
        HostRow: Record "NB534 Host";
        StoredRow: Record "NB534 Stored Row";
        No: Integer;
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        StoredRow.DeleteAll();
        for No := 1 to 3 do begin
            StoredRow.Code := 'A';
            StoredRow."No." := No;
            StoredRow.Insert();
        end;
        Log.Take();
    end;

    local procedure Check(What: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: %2', What, Actual);
    end;

    [Test]
    procedure OpenEdit_FirstHost_FirstPart_OpensOnRowOne()
    var
        Host: TestPage "NB534 First Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        Check('shown', Host.Lines."No.".Value(), '1');
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_FindHost_FindPartGet_KeepsItsPath()
    var
        Host: TestPage "NB534 Find Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        // The row OnFindRecord('=><') finds from Rec.
        Check('shown', Host.Lines."No.".Value(), '2');
        Host.Close();
    end;

    // H2: a Card host opened for view on no row shows no row of its part, whatever row the part's OnOpenPage got (the blank
    // landing, pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist).
    [Test]
    procedure OpenView_TwoRowCardHost_NoHostRow_ShowsNoRow()
    var
        HostRow: Record "NB534 Host";
        Host: TestPage "NB534 Two Row Card Host";
    begin
        Initialize();
        HostRow.DeleteAll();
        Host.OpenView();
        Check('shown', Host.Lines."No.".Value(), '');
        Check('log', Log.Take(), 'N;C0;');
        Host.Close();
    end;

    // H3: the host's OnOpenPage fills the part and gets row 2; the part's OnOpenPage only logs.
    [Test]
    procedure OpenEdit_HostFillHost_KeepsMainsRead()
    var
        Host: TestPage "NB534 Host Fill Host";
    begin
        Initialize();
        Host.OpenEdit();
        Check('shown', Host.Lines."No.".Value(), '1');
        Host.Close();
    end;

    // H3: the same with the extension's OnOpenPage only logging.
    [Test]
    procedure OpenEdit_HostFillExtHost_KeepsMainsRead()
    var
        Host: TestPage "NB534 Host Fill Ext Host";
    begin
        Initialize();
        Host.OpenEdit();
        Check('shown', Host.Lines."No.".Value(), '1');
        Host.Close();
    end;

    // H4: rows -1 and 0 inserted, Rec left on the blank key it had, no row read.
    [Test]
    procedure OpenEdit_ZeroKeptHost_KeepsMainsRead()
    var
        Host: TestPage "NB534 Zero Kept Host";
    begin
        Initialize();
        Host.OpenEdit();
        Check('shown', Host.Lines."No.".Value(), '-1');
        Host.Close();
    end;

    // MED 1: the stored part whose OnOpenPage ends with FindFirst: its first row, with no read of the guard before the
    // open's own. (The SQL counters across a page open are unknown to the runner, on main and on the head alike: a comparison
    // of them is skipped, so this control cannot count statements.)
    [Test]
    procedure OpenEdit_StoredFirstHost_OpensOnRowOne()
    var
        Host: TestPage "NB534 Stored First Host";
    begin
        Initialize();
        Host.OpenEdit();
        Check('shown', Host.Lines."No.".Value(), '1');
        Host.Close();
    end;
}

// Each test opens its host once and closes it (a warm open, as the probe does), opens it again and reads the part. The tests
// of a part whose OnOpenPage leaves Rec on row 2 expect that row, as BC shows in the probe's shape. The controls (a part whose
// OnOpenPage leaves Rec on its first row, a find part) are in a codeunit of their own, so no refusal runs before them.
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

    local procedure Window() Result: Text
    var
        No: Integer;
    begin
        for No := 2 to 21 do
            Result += 'P' + Format(No) + ';';
        Result += 'P2;P1;';
    end;

    // The probe's cell (PR 2071 OpenEdit_ListPlus_PlainPartGetDay2).
    [Test]
    procedure OpenEdit_AskHost_GetPart_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Ask Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Log.Take();
        Host.OpenEdit();
        Shown := Host.Lines."No.".Value() + '|' + Log.Take();
        Host.Close();
        if Shown <> '2|O2;U;' + Window() + 'P2;' + Window() then
            Error('open: %1', Shown);
        if Log.Take() <> 'P2;' then
            Error('close');
    end;

    [Test]
    procedure OpenView_AskHost_GetPart_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Ask Host";
    begin
        Initialize();
        Host.OpenView();
        Host.Close();
        Host.OpenView();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_AskTrueHost_GetPart_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Ask True Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_QuietHost_GetPart_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Quiet Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardAskHost_GetPart_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Card Ask Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_CardPartHost_CardPartGet_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Card Part Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_ExtHost_ExtensionOnOpenPageGet_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Ext Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;

    [Test]
    procedure OpenEdit_StoredHost_LinkedPartGet_OpensOnRowTwo()
    var
        Host: TestPage "NB534 Stored Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;
}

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

    [Test]
    procedure OpenEdit_FirstHost_FirstPart_OpensOnRowOne()
    var
        Host: TestPage "NB534 First Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Host.OpenEdit();
        if Host.Lines."No.".Value() <> '1' then
            Error('shown %1', Host.Lines."No.".Value());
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
        // The row OnFindRecord('=><') finds from Rec: main's answer, which this change keeps.
        if Host.Lines."No.".Value() <> '2' then
            Error('shown %1', Host.Lines."No.".Value());
        Host.Close();
    end;
}

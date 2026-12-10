codeunit 79670 "NB HNR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB HNR Log";

    local procedure Expect(Current: Text; Want: Text; Reads: Boolean)
    var
        Dump: Text;
    begin
        Dump := Log.Dump();
        if Current <> Want then
            Error('current [%1], want [%2]; log [%3]', Current, Want, Dump);
        if Reads <> (StrPos(Dump, 'R:R3;') > 0) then
            Error('reads %1; log [%2]', Reads, Dump);
    end;

    // The served shape: corpus PR 2072 OpenFirstRowWhich.al:989. The part reads its three rows and shows R1.
    [Test]
    procedure Card_OpenView_SelfFilledPart_Reads()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(0);
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_Twice_SelfFilledPart_Reads()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(0);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;

    // Neighbors: each keeps main's "no row".
    [Test]
    procedure Document_OpenView_SelfFilledPart_NoRow()
    var
        H: TestPage "NB HNR Document";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure ListPlus_OpenView_SelfFilledPart_NoRow()
    var
        H: TestPage "NB HNR ListPlus";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_LinkedPart_NoRow()
    var
        H: TestPage "NB HNR Card Linked";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure StoredCard_OpenView_SelfFilledPart_NoRow()
    var
        H: TestPage "NB HNR Card Stored";
        Row: Record "NB HNR Row";
    begin
        Row.DeleteAll();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure CardWithOnOpenPage_OpenView_SelfFilledPart_NoRow()
    var
        H: TestPage "NB HNR Card OnOpen";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_EmptyPart_NoRow()
    var
        H: TestPage "NB HNR Card Empty Part";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_PartWithCurrRecordTrigger_NoRow()
    var
        H: TestPage "NB HNR Card CurRec Part";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_ReadOnlyPartControl_NoRow()
    var
        H: TestPage "NB HNR Card RO Part";
    begin
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_StoredPartWithRows_NoRow()
    var
        H: TestPage "NB HNR Card Stored Part";
        Row: Record "NB HNR Row";
    begin
        Row.DeleteAll();
        Row."No." := 'S1';
        Row.Insert();
        Row."No." := 'S2';
        Row.Insert();
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_PartWithOnlyOnOpenPage_NoRow()
    var
        H: TestPage "NB HNR Card Open Only Part";
    begin
        Log.Clear();
        H.OpenView();
        if H.Lines.NoCtl.Value() <> '' then
            Error('current [%1]', H.Lines.NoCtl.Value());
        H.Close();
    end;

    [Test]
    procedure Card_OpenView_PartLeftOnLastRow_NoRow()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(1);
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
        Log.SetMode(0);
    end;

    [Test]
    procedure Card_OpenView_PartDescendingKey_NoRow()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(2);
        Log.Clear();
        H.OpenView();
        Expect(H.Lines.NoCtl.Value(), '', false);
        H.Close();
        Log.SetMode(0);
    end;

    [Test]
    procedure Card_OpenEdit_SelfFilledPart()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(0);
        Log.Clear();
        H.OpenEdit();
        Expect(H.Lines.NoCtl.Value(), 'R1', true);
        H.Close();
    end;
}

// A call of the test lands the part again: refused on the head. In a codeunit of its own, so that no other test runs after it.
codeunit 79671 "NB HNR Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB HNR Log";

    [Test]
    procedure Card_OpenView_SelfFilledPart_FilterLandsAgain()
    var
        H: TestPage "NB HNR Card";
    begin
        Log.SetMode(0);
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2');
        if StrPos(Log.Dump(), 'R:R3;') = 0 then
            Error('log [%1]', Log.Dump());
        if H.Lines.NoCtl.Value() <> '' then
            Error('current [%1]', H.Lines.NoCtl.Value());
        H.Close();
    end;
}

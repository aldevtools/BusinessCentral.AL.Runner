codeunit 52010 "NB4B Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB4B Log";

    local procedure Start()
    var
        Loc: Record Location;
    begin
        Loc.SetFilter(Code, 'NB4B*');
        Loc.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Expect(Index: Integer; Expected: Text)
    begin
        if Log.Count() < Index then
            Error('line %1 missing, %2 lines', Index, Log.Count());
        if Log.Line(Index) <> Expected then
            Error('line %1: %2 <> %3', Index, Log.Line(Index), Expected);
    end;

    // Probe XRecPageCallerTests.al Card_OpenNew_CodeAndName: xRec is the blank new record in all three insert triggers.
    [Test]
    procedure CardOpenNewCodeAndName()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Name.SetValue('PAGE');
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
        Expect(2, 'I r=NB4B1| x=| f=No');
        Expect(3, 'AI r=NB4B1| x=| f=No');
    end;

    [Test]
    procedure CardOpenNewCodeOnly()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
        Expect(3, 'AI r=NB4B1| x=| f=No');
    end;

    // Card_OpenNew_NameThenCode: a Name typed before the key is in Rec, xRec stays blank.
    [Test]
    procedure CardOpenNewNameThenCode()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Name.SetValue('PAGE');
        Card.Code.SetValue('NB4B1');
        Card.Close();
        Expect(1, 'BI r=NB4B1|PAGE x=| f=No');
    end;

    // CardDef_OpenNew_OnNewRecord: xRec is the record after the page's OnNewRecord, before the key.
    [Test]
    procedure CardOpenNewOnNewRecord()
    var
        Card: TestPage "NB4B Card Def";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
        Expect(1, 'BI r=NB4B1|DEF x=|DEF f=No');
    end;

    // CardTrig_OpenNew_OnInsertRecord_Modifies: the page's OnInsertRecord changing Rec does not reach xRec.
    [Test]
    procedure CardOpenNewOnInsertRecordModifies()
    var
        Card: TestPage "NB4B Card Trig";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
        Expect(1, 'BI r=NB4B1|TRIG x=| f=No');
    end;

    // Not measured: a method on that xRec refuses.
    [Test]
    procedure CardOpenNewXRecCount()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Log.SetMode('count');
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
    end;

    // Not measured: a write to that xRec refuses.
    [Test]
    procedure CardOpenNewXRecWrite()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Log.SetMode('write');
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
    end;

    // Not measured: a copy from that xRec refuses.
    [Test]
    procedure CardOpenNewXRecCopy()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Log.SetMode('copy');
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
    end;

    // Measured by the same probe, not served: a list's New() after First() (xRec is the row the cursor was on).
    [Test]
    procedure ListNewAfterFirst()
    var
        Loc: Record Location;
        List: TestPage "NB4B List";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        List.OpenEdit();
        List.GoToKey('NB4B1');
        List.New();
        List.Code.SetValue('NB4B2');
        List.Close();
        Expect(1, 'BI r=NB4B2| x=NB4B1|ONE f=No');
    end;

    // The AL statement Rec.Insert(true) in a test: its own pinned rule (xRec equals Rec), unchanged by this entry.
    [Test]
    procedure DirectInsertTrue()
    var
        Loc: Record Location;
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'DIRECT';
        Loc.Insert(true);
        Expect(1, 'BI r=NB4B1|DIRECT x=NB4B1|DIRECT f=Yes');
    end;

    // The page's own Modify after the insert is not part of this entry: only the insert triggers log.
    [Test]
    procedure Control()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}

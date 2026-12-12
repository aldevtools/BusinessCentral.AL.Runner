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

    local procedure ExpectCount(Expected: Integer)
    begin
        if Log.Count() <> Expected then
            Error('%1 lines, expected %2', Log.Count(), Expected);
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

    // CardDel_OpenNew_Key_Close: DelayedInsert, the row is inserted at Close, xRec is blank.
    [Test]
    procedure DelayedKeyClose()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        ExpectCount(0);
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
        Expect(3, 'AI r=NB4B1| x=| f=No');
    end;

    // CardDel_OpenNew_KeyName_Close: Rec holds the Name typed, xRec stays blank.
    [Test]
    procedure DelayedKeyNameClose()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Name.SetValue('PAGE');
        Card.Close();
        Expect(1, 'BI r=NB4B1|PAGE x=| f=No');
    end;

    // CardDel_OpenNew_Key_Action: the action stores the row, 3 trigger lines exist before Close.
    [Test]
    procedure DelayedKeyAction()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Noop.Invoke();
        Expect(3, 'AI r=NB4B1| x=| f=No');
        Card.Close();
    end;

    // CardDel_OpenNew_Key_New: New() stores the row.
    [Test]
    procedure DelayedKeyNew()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.New();
        Expect(3, 'AI r=NB4B1| x=| f=No');
        Card.Close();
    end;

    // Card_OpenNew_Key_New: no DelayedInsert, New() stores the row.
    [Test]
    procedure CardKeyNew()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.New();
        Expect(3, 'AI r=NB4B1| x=| f=No');
        Card.Close();
    end;

    // CardOnNewKey_OpenNew_Name: the key comes from OnNewRecord, the first field edit inserts, xRec equals Rec after OnNewRecord.
    [Test]
    procedure OnNewKeyName()
    var
        Card: TestPage "NB4B Card OnNew Key";
    begin
        Start();
        Card.OpenNew();
        ExpectCount(0);
        Card.Name.SetValue('PAGE');
        Expect(3, 'AI r=NB4B1| x=NB4B1| f=Yes');
        Card.Close();
    end;

    // CardDelOnNewKey_OpenNew_Name_Close: DelayedInsert, the key from OnNewRecord, Name, Close.
    [Test]
    procedure DelayedOnNewKeyNameClose()
    var
        Card: TestPage "NB4B Card Del OnNew Key";
    begin
        Start();
        Card.OpenNew();
        Card.Name.SetValue('PAGE');
        Card.Close();
        Expect(1, 'BI r=NB4B1|PAGE x=NB4B1| f=No');
    end;

    // Not measured: a DelayedInsert card, key and Name typed, then an action (when the row is stored is not measured).
    [Test]
    procedure DelayedKeyNameAction()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Name.SetValue('PAGE');
        Card.Noop.Invoke();
        Card.Close();
        Expect(1, 'BI r=NB4B1|PAGE x=| f=No');
    end;

    // Not measured: a card without DelayedInsert, key typed, then an action.
    [Test]
    procedure CardKeyAction()
    var
        Card: TestPage "NB4B Card Act";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Noop.Invoke();
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
    end;

    // Not measured: Next() after the key is typed.
    [Test]
    procedure CardKeyNext()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        if Card.Next() then;
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
    end;

    // Not measured: a value read between the key and Close.
    [Test]
    procedure CardKeyRead()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        if Card.Code.Value() = '' then;
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
    end;

    // Not measured: the key typed a second time before the insert.
    [Test]
    procedure CardKeyTwice()
    var
        Card: TestPage "NB4B Card";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Code.SetValue('NB4B2');
        Card.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
    end;

    // Measured (CardDel_OpenNew_Key_Action) up to the action; a Name typed afterwards modifies the stored row.
    [Test]
    procedure DelayedKeyActionThenName()
    var
        Card: TestPage "NB4B Card Delayed";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Noop.Invoke();
        Card.Name.SetValue('PAGE');
        Card.Close();
        Expect(3, 'AI r=NB4B1| x=| f=No');
    end;

    // Key set by OnNewRecord, no field edit: the runtime inserts no row; no cell measures it, so main's result stays (ExpectCount(0) is main's, not a pin).
    [Test]
    procedure OnNewKeyClose()
    var
        Card: TestPage "NB4B Card OnNew Key";
    begin
        Start();
        Card.OpenNew();
        Card.Close();
        ExpectCount(0);
    end;

    // Key set by OnNewRecord, an action only (no DelayedInsert).
    [Test]
    procedure OnNewKeyAction()
    var
        Card: TestPage "NB4B Card OnNew Key";
    begin
        Start();
        Card.OpenNew();
        Card.Noop.Invoke();
        Card.Close();
        ExpectCount(0);
    end;

    // Key set by OnNewRecord on a DelayedInsert card, an action only.
    [Test]
    procedure DelayedOnNewKeyAction()
    var
        Card: TestPage "NB4B Card Del OnNew Key";
    begin
        Start();
        Card.OpenNew();
        Card.Noop.Invoke();
        Card.Close();
        ExpectCount(0);
    end;

    // Key set by OnNewRecord on a DelayedInsert card, Close only.
    [Test]
    procedure DelayedOnNewKeyClose()
    var
        Card: TestPage "NB4B Card Del OnNew Key";
    begin
        Start();
        Card.OpenNew();
        Card.Close();
        ExpectCount(0);
    end;

    // Refused neighbor (issue 10758): page code Delete(true) in a card action.
    [Test]
    procedure PageCodeCardDeleteAction()
    var
        Loc: Record Location;
        Card: TestPage "NB4B Card Code";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        Card.OpenEdit();
        Card.GoToKey('NB4B1');
        Card.DeleteTrue.Invoke();
        Expect(1, 'D r=NB4B1|ONE x=NB4B1|ONE f=Yes');
    end;

    // Refused neighbor (issue 10758): page code Delete(true) in a list action.
    [Test]
    procedure PageCodeListDeleteAction()
    var
        Loc: Record Location;
        List: TestPage "NB4B List Code";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        List.OpenEdit();
        List.GoToKey('NB4B1');
        List.DeleteTrue.Invoke();
        Expect(1, 'D r=NB4B1|ONE x=NB4B1|ONE f=Yes');
    end;

    // Refused neighbor (issue 10758): page code that inserts another row.
    [Test]
    procedure PageCodeInsertOtherRowAction()
    var
        Loc: Record Location;
        Card: TestPage "NB4B Card Code";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        Card.OpenEdit();
        Card.GoToKey('NB4B1');
        Card.InsertWithCode.Invoke();
        Expect(1, 'BI r=NB4B2|ACT x=NB4B1|ONE f=No');
    end;

    // Refused neighbor (issue 10758): OnInsertRecord that inserts the row itself.
    [Test]
    procedure PageCodeOnInsertRecordInsertsItself()
    var
        Card: TestPage "NB4B Card Self";
    begin
        Start();
        Card.OpenNew();
        Card.Code.SetValue('NB4B1');
        Card.Close();
        Expect(1, 'BI r=NB4B1|SELF x=NB4B1|SELF f=Yes');
    end;

    // Refused neighbor: a Modify caller (page code), the OnModify trigger reads xRec.
    [Test]
    procedure PageCodeModifyCaller()
    var
        Loc: Record Location;
        Card: TestPage "NB4B Card Code";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        Card.OpenEdit();
        Card.GoToKey('NB4B1');
        Card.ModifyTrue.Invoke();
        ExpectCount(1);
    end;

    // Refused neighbor: a Rename caller (page code).
    [Test]
    procedure PageCodeRenameCaller()
    var
        Loc: Record Location;
        Card: TestPage "NB4B Card Code";
    begin
        Start();
        Loc.Init();
        Loc.Code := 'NB4B1';
        Loc.Name := 'ONE';
        Loc.Insert(false);
        Log.Reset();
        Card.OpenEdit();
        Card.GoToKey('NB4B1');
        Card.RenameTo.Invoke();
        Expect(1, 'R r=NB4B2|ONE x=NB4B1|ONE f=No');
    end;

    // Refused neighbor: a RecordRef caller of Insert(true) from a test method.
    [Test]
    procedure RecordRefInsertCaller()
    var
        RecRef: RecordRef;
    begin
        Start();
        RecRef.Open(Database::Location);
        RecRef.Field(1).Value := 'NB4B1';
        RecRef.Insert(true);
        Expect(1, 'BI r=NB4B1| x=NB4B1| f=Yes');
    end;

    // Refused neighbor: a list opened on no row, New(), a typed key.
    [Test]
    procedure ListNewEmptyList()
    var
        List: TestPage "NB4B List";
    begin
        Start();
        List.OpenEdit();
        List.New();
        List.Code.SetValue('NB4B1');
        List.Close();
        Expect(1, 'BI r=NB4B1| x=| f=No');
    end;

    // The page's own Modify after the insert is not part of this entry: only the insert triggers log.
    [Test]
    procedure Control()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}

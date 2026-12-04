// Shapes whose opening row is not pinned and that run on the head: a move that does not depend on that row comes first
// (al-runner issue 10012). No refused test runs before them in this codeunit.
codeunit 81252 "OR Pass Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "OR Seen";
        RowsSeen: Integer;
        FirstId: Integer;
        ReadId: Integer;

    local procedure Add(var TempRow: Record "OR Row" temporary; Id: Integer; Grp: Code[10])
    begin
        TempRow.Init();
        TempRow.Id := Id;
        TempRow.Grp := Grp;
        TempRow.Insert();
    end;

    local procedure Fill(var TempRow: Record "OR Row" temporary)
    begin
        Add(TempRow, 1, 'B');
        Add(TempRow, 2, 'A');
        Add(TempRow, 3, 'A');
        Add(TempRow, 4, 'A');
        Add(TempRow, 5, 'B');
    end;

    local procedure SeedDb()
    var
        Row: Record "OR Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Grp := 'B';
        Row.Insert();
        Row.Id := 2;
        Row.Grp := 'A';
        Row.Insert();
        Row.Id := 3;
        Row.Grp := 'A';
        Row.Insert();
        Row.Id := 4;
        Row.Grp := 'A';
        Row.Insert();
        Row.Id := 5;
        Row.Grp := 'B';
        Row.Insert();
    end;

    local procedure RunPick(LookupMode: Boolean; BackToFirst: Boolean)
    var
        TempRow: Record "OR Row" temporary;
        PickList: Page "OR Pick List";
    begin
        Seen.Reset();
        RowsSeen := 0;
        FirstId := 0;
        ReadId := 0;
        Fill(TempRow);
        PickList.SetRows(TempRow, BackToFirst);
        PickList.LookupMode(LookupMode);
        PickList.RunModal();
    end;

    local procedure Expect(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('FirstThenCountHandler')]
    procedure Lookup_LastMarked_FirstThenWalk()
    begin
        RunPick(true, false);
        Expect(3, RowsSeen, 'rows');
        Expect(2, FirstId, 'first');
    end;

    [Test]
    [HandlerFunctions('FirstThenCountHandler')]
    procedure NoLookup_LastMarked_FirstThenWalk()
    begin
        RunPick(false, false);
        Expect(3, RowsSeen, 'rows');
        Expect(2, FirstId, 'first');
    end;

    [Test]
    [HandlerFunctions('FirstThenCountHandler')]
    procedure Lookup_FirstMarked_FirstThenWalk()
    begin
        RunPick(true, true);
        Expect(3, RowsSeen, 'rows');
        Expect(2, FirstId, 'first');
    end;

    [Test]
    [HandlerFunctions('LastThenBackHandler')]
    procedure Lookup_LastMarked_LastThenWalkBack()
    begin
        RunPick(true, false);
        Expect(3, RowsSeen, 'rows');
        Expect(4, FirstId, 'last');
    end;

    [Test]
    [HandlerFunctions('GoToKeyThenNextHandler')]
    procedure Lookup_LastMarked_GoToKeyThenNext()
    begin
        RunPick(true, false);
        Expect(3, FirstId, 'goto');
        Expect(4, ReadId, 'next');
    end;

    [Test]
    [HandlerFunctions('GoToRecordHandler')]
    procedure Lookup_LastMarked_GoToRecordThenRead()
    begin
        RunPick(true, false);
        Expect(2, FirstId, 'gotorecord');
    end;

    [Test]
    [HandlerFunctions('FirstThenOKHandler')]
    procedure Lookup_LastMarked_FirstOKThenGetRecord()
    var
        TempRow: Record "OR Row" temporary;
        Picked: Record "OR Row" temporary;
        PickList: Page "OR Pick List";
    begin
        Fill(TempRow);
        PickList.SetRows(TempRow, false);
        PickList.LookupMode(true);
        if PickList.RunModal() <> Action::LookupOK then
            Error('not LookupOK');
        PickList.GetRecord(Picked);
        Expect(2, Picked.Id, 'picked');
    end;

    [Test]
    [HandlerFunctions('DbKeyFirstHandler')]
    procedure DbListKey_RunModal_FirstThenRead()
    var
        P: Page "OR Db List Key";
    begin
        SeedDb();
        P.RunModal();
        Expect(2, FirstId, 'first');
    end;

    [Test]
    [HandlerFunctions('TempKeyFirstHandler')]
    procedure TempListKey_RunModal_FirstThenWalk()
    var
        P: Page "OR Temp List Key";
    begin
        P.RunModal();
        Expect(2, FirstId, 'first');
        Expect(4, RowsSeen, 'rows');
    end;

    [Test]
    procedure Document_OpenView_FirstThenRead()
    var
        Doc: TestPage "OR Doc";
    begin
        SeedDb();
        Doc.OpenView();
        Doc.First();
        Expect(1, Doc.IdCtl.AsInteger(), 'first');
        Doc.Close();
    end;

    [Test]
    procedure Document_OpenView_TestEndWithoutMove()
    var
        Doc: TestPage "OR Doc";
    begin
        SeedDb();
        Doc.OpenView();
    end;

    [Test]
    [HandlerFunctions('ErrorAtOnceHandler')]
    procedure Lookup_LastMarked_HandlerErrors()
    begin
        asserterror RunPick(true, false);
        Expect(0, RowsSeen, 'rows');
    end;

    [ModalPageHandler]
    procedure FirstThenCountHandler(var PickList: TestPage "OR Pick List")
    begin
        RowsSeen := 0;
        if PickList.First() then begin
            FirstId := PickList.IdCtl.AsInteger();
            repeat
                RowsSeen += 1;
            until not PickList.Next();
        end;
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure LastThenBackHandler(var PickList: TestPage "OR Pick List")
    begin
        RowsSeen := 0;
        if PickList.Last() then begin
            FirstId := PickList.IdCtl.AsInteger();
            repeat
                RowsSeen += 1;
            until not PickList.Previous();
        end;
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure GoToKeyThenNextHandler(var PickList: TestPage "OR Pick List")
    begin
        if PickList.GoToKey(3) then
            FirstId := PickList.IdCtl.AsInteger();
        if PickList.Next() then
            ReadId := PickList.IdCtl.AsInteger();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure GoToRecordHandler(var PickList: TestPage "OR Pick List")
    var
        TempRow: Record "OR Row" temporary;
    begin
        TempRow.Id := 2;
        TempRow.Grp := 'A';
        if PickList.GoToRecord(TempRow) then
            FirstId := PickList.IdCtl.AsInteger();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure FirstThenOKHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure DbKeyFirstHandler(var P: TestPage "OR Db List Key")
    begin
        P.First();
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TempKeyFirstHandler(var P: TestPage "OR Temp List Key")
    begin
        RowsSeen := 0;
        if P.First() then begin
            FirstId := P.IdCtl.AsInteger();
            repeat
                RowsSeen += 1;
            until not P.Next();
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ErrorAtOnceHandler(var PickList: TestPage "OR Pick List")
    begin
        Error('handler error');
    end;

    [Test]
    [HandlerFunctions('OpenSubHandler')]
    procedure Lookup_SubscriberOnOpenPageEvent()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List OpenSub";
    begin
        Seen.Reset();
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
        Expect(4, Seen.Get('opensub'), 'opensub');
    end;

    [ModalPageHandler]
    procedure OpenSubHandler(var P: TestPage "OR Pick List OpenSub")
    begin
        P.First();
        P.OK().Invoke();
    end;
}

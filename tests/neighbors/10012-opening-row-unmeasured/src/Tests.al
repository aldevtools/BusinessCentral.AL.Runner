// Shapes whose opening row is not pinned and that read it, or observe it at the open: refused on main and on the head
// (al-runner issue 10012).
codeunit 81250 "OR Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "OR Seen";
        PickListG: Page "OR Pick List";
        PickListGetRecord: Page "OR Pick List";
        PickListSelection: Page "OR Pick List";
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
    [HandlerFunctions('ReadThenFirstHandler')]
    procedure Lookup_LastMarked_ReadBeforeMove()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('NextFirstHandler')]
    procedure Lookup_LastMarked_NextFromOpeningRow()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('PreviousFirstHandler')]
    procedure Lookup_LastMarked_PreviousFromOpeningRow()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('OKAtOnceHandler')]
    procedure Lookup_LastMarked_OKAtOnce()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('CancelAtOnceHandler')]
    procedure Lookup_LastMarked_CancelAtOnce()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('ReturnAtOnceHandler')]
    procedure Lookup_LastMarked_HandlerReturns()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('PageVarReadHandler')]
    procedure Lookup_LastMarked_PageProcedureReadsRec()
    var
        TempRow: Record "OR Row" temporary;
    begin
        Fill(TempRow);
        PickListG.SetRows(TempRow, false);
        PickListG.LookupMode(true);
        PickListG.RunModal();
    end;

    [Test]
    [HandlerFunctions('GoToKeyMissThenReadHandler')]
    procedure Lookup_LastMarked_GoToKeyMissThenRead()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('FilterThenReadHandler')]
    procedure Lookup_LastMarked_SetFilterThenRead()
    begin
        RunPick(true, false);
    end;

    [Test]
    [HandlerFunctions('PageVarGetRecordHandler')]
    procedure Lookup_LastMarked_PageVarGetRecordInHandler()
    var
        TempRow: Record "OR Row" temporary;
    begin
        Fill(TempRow);
        PickListGetRecord.SetRows(TempRow, false);
        PickListGetRecord.LookupMode(true);
        PickListGetRecord.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageVarSelectionHandler')]
    procedure Lookup_LastMarked_PageVarSetSelectionFilterInHandler()
    var
        TempRow: Record "OR Row" temporary;
    begin
        Fill(TempRow);
        PickListSelection.SetRows(TempRow, false);
        PickListSelection.LookupMode(true);
        PickListSelection.RunModal();
    end;

    [Test]
    [HandlerFunctions('FindFirstFieldHandler')]
    procedure Lookup_LastMarked_FindFirstField()
    begin
        RunPick(true, false);
        Expect(3, FirstId, 'findfirstfield');
    end;

    [Test]
    [HandlerFunctions('AGRHandler')]
    procedure Lookup_OnAfterGetRecord()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List AGR";
    begin
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('AGCRHandler')]
    procedure Lookup_OnAfterGetCurrRecord()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List AGCR";
    begin
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('ExtHandler')]
    procedure Lookup_ExtensionOnAfterGetRecord()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List Ext";
    begin
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('SubHandler')]
    procedure Lookup_SubscriberOnAfterGetCurrRecordEvent()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List Sub";
    begin
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('PartReadHandler')]
    procedure Lookup_PartReadBeforeMove()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List Part";
    begin
        SeedDb();
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('PartReadAfterFirstHandler')]
    procedure Lookup_PartReadAfterFirst()
    var
        TempRow: Record "OR Row" temporary;
        P: Page "OR Pick List Part";
    begin
        SeedDb();
        Fill(TempRow);
        P.SetRows(TempRow);
        P.LookupMode(true);
        P.RunModal();
        Expect(2, ReadId, 'part');
    end;

    [Test]
    [HandlerFunctions('DbKeyReadHandler')]
    procedure DbListKey_RunModal_ReadBeforeMove()
    var
        P: Page "OR Db List Key";
    begin
        SeedDb();
        P.RunModal();
    end;

    [Test]
    [HandlerFunctions('TempKeyReadHandler')]
    procedure TempListKey_RunModal_ReadBeforeMove()
    var
        P: Page "OR Temp List Key";
    begin
        P.RunModal();
    end;

    [Test]
    procedure Document_OpenView_ReadBeforeMove()
    var
        Doc: TestPage "OR Doc";
    begin
        SeedDb();
        Doc.OpenView();
        Expect(3, Doc.IdCtl.AsInteger(), 'opening');
    end;

    [Test]
    procedure Document_OpenView_CloseWithoutMove()
    var
        Doc: TestPage "OR Doc";
    begin
        SeedDb();
        Doc.OpenView();
        Doc.Close();
    end;

    [ModalPageHandler]
    procedure ReadThenFirstHandler(var PickList: TestPage "OR Pick List")
    begin
        ReadId := PickList.IdCtl.AsInteger();
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NextFirstHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.Next();
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PreviousFirstHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.Previous();
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure OKAtOnceHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CancelAtOnceHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ReturnAtOnceHandler(var PickList: TestPage "OR Pick List")
    begin
    end;

    [ModalPageHandler]
    procedure PageVarReadHandler(var PickList: TestPage "OR Pick List")
    begin
        ReadId := PickListG.CurrentId();
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure GoToKeyMissThenReadHandler(var PickList: TestPage "OR Pick List")
    begin
        if PickList.GoToKey(1) then
            Error('row 1 is outside the marked view');
        ReadId := PickList.IdCtl.AsInteger();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure FilterThenReadHandler(var PickList: TestPage "OR Pick List")
    begin
        PickList.Filter.SetFilter(Id, '2..3');
        ReadId := PickList.IdCtl.AsInteger();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PageVarGetRecordHandler(var PickList: TestPage "OR Pick List")
    var
        Row: Record "OR Row" temporary;
    begin
        PickListGetRecord.GetRecord(Row);
        ReadId := Row.Id;
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PageVarSelectionHandler(var PickList: TestPage "OR Pick List")
    var
        Row: Record "OR Row" temporary;
    begin
        PickListSelection.SetSelectionFilter(Row);
        ReadId := Row.Count();
        PickList.First();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure FindFirstFieldHandler(var PickList: TestPage "OR Pick List")
    begin
        if PickList.FindFirstField(IdCtl, 3) then
            FirstId := PickList.IdCtl.AsInteger();
        PickList.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure AGRHandler(var P: TestPage "OR Pick List AGR")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure AGCRHandler(var P: TestPage "OR Pick List AGCR")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ExtHandler(var P: TestPage "OR Pick List Ext")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure SubHandler(var P: TestPage "OR Pick List Sub")
    begin
        P.First();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PartReadHandler(var P: TestPage "OR Pick List Part")
    begin
        ReadId := P.Lines.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PartReadAfterFirstHandler(var P: TestPage "OR Pick List Part")
    begin
        P.First();
        ReadId := P.Lines.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure DbKeyReadHandler(var P: TestPage "OR Db List Key")
    begin
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TempKeyReadHandler(var P: TestPage "OR Temp List Key")
    begin
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;
}

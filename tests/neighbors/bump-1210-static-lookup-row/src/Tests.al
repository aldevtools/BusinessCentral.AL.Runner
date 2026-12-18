codeunit 79701 "NS Static Lookup Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NS Log";

    local procedure Start(Rows: Integer)
    var
        Hdr: Record "NS Hdr";
    begin
        Hdr.DeleteAll();
        if Rows >= 1 then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        if Rows >= 2 then begin
            Hdr."No." := 'ORD-002';
            Hdr.Insert(false);
        end;
        Log.Reset();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NS List")
    begin
        Log.Add('H');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListOK(var P: TestPage "NS List")
    begin
        Log.Add('H');
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TempCancel(var P: TestPage "NS List Temp")
    begin
        Log.Add('H');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure EdCancel(var P: TestPage "NS List Ed")
    begin
        Log.Add('H');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure FindCancel(var P: TestPage "NS List Find")
    begin
        Log.Add('H');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardCancel(var P: TestPage "NS Card Temp")
    begin
        Log.Add('H');
        P.Cancel().Invoke();
    end;

    // Rule 1, served.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_OneRowNoFilter_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;AGR(ORD-001);AGCR(ORD-001);Close', Log.Value());
    end;

    // Rule 1, refused: a filter off the key alone is measured by no pin; main's result stays (no re-read before the close).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_OneRowNonKeyFilter_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("Group Code", '');
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1, refused: two filters.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_OneRowTwoFilters_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-001');
        Hdr.SetRange("Doc Type", Hdr."Doc Type"::Order);
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1, refused: a range of two values on the key.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_OneRowRangeFilter_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-000', 'ORD-009');
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1, served: a page over a temporary table.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowKeyFilter_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-001');
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;AGR(ORD-001);AGCR(ORD-001);Close', Log.Value());
    end;

    // Rule 1: OK reads nothing.
    [Test]
    [HandlerFunctions('ListOK')]
    procedure RunModal0_OneRow_OK_NoReread()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1: two rows are not measured (which row the cursor stands on).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_TwoRows_Cancel_NoReread()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(2);
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1: two rows in the table, a filter shows one of them.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_TwoRowsFilteredToOne_Cancel_NoReread()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(2);
        Hdr.SetRange("No.", 'ORD-001');
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1: an editable List.
    [Test]
    [HandlerFunctions('EdCancel')]
    procedure RunModalId_EditableList_Cancel_NoReread()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Result := Page.RunModal(Page::"NS List Ed", Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1: a List with OnFindRecord keeps its own path.
    [Test]
    [HandlerFunctions('FindCancel')]
    procedure RunModalId_OnFindRecordList_Cancel_NoReread()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Result := Page.RunModal(Page::"NS List Find", Hdr);
        Check('Find;AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 1: used as a statement, the page is not in lookup mode.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_Statement_OneRow_Cancel_NoReread()
    var
        Hdr: Record "NS Hdr";
    begin
        Start(1);
        Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    // Rule 2: no filter on a temporary List keeps main's blank page.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowNoFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: a filter off the primary key.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowNonKeyFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("Group Code", '');
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: two filters.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowTwoFilters()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-001');
        Hdr.SetRange("Doc Type", Hdr."Doc Type"::Order);
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: a range of two values.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowRangeFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-000', 'ORD-009');
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: two rows in the table.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_TwoRowsKeyFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(2);
        Hdr.SetRange("No.", 'ORD-001');
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: the filter hides the one row.
    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowFilteredAway()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-X');
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;

    // Rule 2: a Card keeps its own rule (Y61StoredRecToTempCard.al).
    [Test]
    [HandlerFunctions('CardCancel')]
    procedure RunModalId_TempCard_OneRowKeyFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("No.", 'ORD-001');
        Result := Page.RunModal(Page::"NS Card Temp", Hdr);
        Check('AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;
    // Rules 1 and 2, refused: the one key filter stands on the first key field, not on "No." as in the pins.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_OneRowFirstKeyFieldFilter_Cancel()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("Doc Type", Hdr."Doc Type"::Order);
        Result := Page.RunModal(0, Hdr);
        Check('AGR(ORD-001);AGR(ORD-001);AGCR(ORD-001);H;Close', Log.Value());
    end;

    [Test]
    [HandlerFunctions('TempCancel')]
    procedure RunModalId_TempPage_OneRowFirstKeyFieldFilter()
    var
        Hdr: Record "NS Hdr";
        Result: Action;
    begin
        Start(1);
        Hdr.SetRange("Doc Type", Hdr."Doc Type"::Order);
        Result := Page.RunModal(Page::"NS List Temp", Hdr);
        Check('AGCR();H;Close', Log.Value());
    end;
}

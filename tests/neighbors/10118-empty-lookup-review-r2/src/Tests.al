codeunit 79640 "NR ELK2 Close Tests"
{
    Subtype = Test;

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NR ELK2 Hdr";
    begin
        Hdr.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        ClearLastError();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Show(var R: Record "NR ELK2 Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5|%6', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note, R.GetFilters()));
    end;

    local procedure PageVarGetRecord(WithRow: Boolean; ExpectError: Boolean): Text
    var
        Hdr: Record "NR ELK2 Hdr";
        Cur: Record "NR ELK2 Hdr";
        P: Page "NR ELK2 List";
    begin
        Start(WithRow);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        if ExpectError then
            asserterror P.RunModal()
        else
            P.RunModal();
        P.GetRecord(Cur);
        exit(Show(Cur) + '|' + GetLastErrorCode());
    end;

    // 1882 GetRecordPageVarCloseKinds.al PageVar_Empty_KeyFg0_*_TpNoAction: the values of the test's Cancel.
    [Test]
    [HandlerFunctions('ListNoAction')]
    procedure PageVar_TpNoAction()
    begin
        Check('Quote/ORD-X//V-ORD-X/N-ORD-X||', PageVarGetRecord(false, false));
    end;

    // 1882 PageVar_Empty_KeyFg0_*_TpOKCaught: the same values; the last error is the caught OK error.
    [Test]
    [HandlerFunctions('ListOKCaught')]
    procedure PageVar_TpOKCaught()
    begin
        Check('Quote/ORD-X//V-ORD-X/N-ORD-X||TestActionNotFound', PageVarGetRecord(false, false));
    end;

    // 1882 PageVar_Hidden_KeyFg0_*_TpNoAction: the same over a row the filter hides.
    [Test]
    [HandlerFunctions('ListNoAction')]
    procedure PageVar_Hidden_TpNoAction()
    begin
        Check('Quote/ORD-X//V-ORD-X/N-ORD-X||', PageVarGetRecord(true, false));
    end;

    // 1882 PageVar_Empty_KeyFg0_*_TpOK: RunModal raises, GetRecord blank.
    [Test]
    [HandlerFunctions('ListOK')]
    procedure PageVar_TpOK()
    begin
        Check('Quote////||TestActionNotFound', PageVarGetRecord(false, true));
    end;

    // Not measured: the handler raises its own error. Keeps main's blank record.
    [Test]
    [HandlerFunctions('ListOwnError')]
    procedure PageVar_HandlerOwnError()
    begin
        Check('Quote////||Dialog', PageVarGetRecord(false, true));
    end;

    // Not measured: the page's own code closes it (CurrPage.Close()). Keeps main's answer.
    [Test]
    [HandlerFunctions('CloseListAction')]
    procedure PageVar_PageCodeClose()
    var
        Hdr: Record "NR ELK2 Hdr";
        Cur: Record "NR ELK2 Hdr";
        P: Page "NR ELK2 Close List";
        A: Action;
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        A := P.RunModal();
        P.GetRecord(Cur);
        Check('LookupCancel:Quote/ORD-X///|', Format(A) + ':' + Show(Cur));
    end;

    local procedure RunModal0Caller(WithRow: Boolean; ExpectError: Boolean): Text
    var
        Hdr: Record "NR ELK2 Hdr";
        A: Action;
    begin
        Start(WithRow);
        Hdr.SetRange("No.", 'ORD-X');
        if ExpectError then
            asserterror A := Page.RunModal(0, Hdr)
        else
            A := Page.RunModal(0, Hdr);
        exit(Format(A) + ':' + Show(Hdr) + '|' + GetLastErrorCode());
    end;

    // 1882 GetRecordRunModal0CloseKinds.al RunModal0_Empty_KeyFg0_*_TpNoAction: the caller takes the page's Rec.
    [Test]
    [HandlerFunctions('ListNoAction')]
    procedure RunModal0_TpNoAction()
    begin
        Check('LookupCancel:Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X|', RunModal0Caller(false, false));
    end;

    local procedure RunModalIdCaller(PageId: Integer; WithRow: Boolean; ExpectError: Boolean): Text
    var
        Hdr: Record "NR ELK2 Hdr";
        A: Action;
    begin
        Start(WithRow);
        Hdr.SetRange("No.", 'ORD-X');
        if ExpectError then
            asserterror A := Page.RunModal(PageId, Hdr)
        else
            A := Page.RunModal(PageId, Hdr);
        exit(Format(A) + ':' + Show(Hdr) + '|' + GetLastErrorCode());
    end;

    // 1882 GetRecordRunModalIdCloseKinds.al RunModalId_Empty_KeyFg0_*_TpCancel.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalId_TpCancel()
    begin
        Check('LookupCancel:Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 List", false, false));
    end;

    // 1882 RunModalId_Empty_KeyFg0_*_TpNoAction.
    [Test]
    [HandlerFunctions('ListNoAction')]
    procedure RunModalId_TpNoAction()
    begin
        Check('LookupCancel:Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 List", false, false));
    end;

    // 1882 RunModalId_Empty_KeyFg0_*_TpOKCaught.
    [Test]
    [HandlerFunctions('ListOKCaught')]
    procedure RunModalId_TpOKCaught()
    begin
        Check('LookupCancel:Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X|TestActionNotFound', RunModalIdCaller(Page::"NR ELK2 List", false, false));
    end;

    // 1882 RunModalId_Hidden_KeyFg0_*_TpCancel: the open is served over a row the filter hides.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalId_Hidden_TpCancel()
    begin
        Check('LookupCancel:Quote/ORD-X//V-ORD-X/N-ORD-X|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 List", true, false));
    end;

    // Not the List of 1882 (an editable List): the caller keeps main's answer.
    [Test]
    [HandlerFunctions('EdListCancel')]
    procedure RunModalId_EdList_TpCancel()
    begin
        Check('LookupCancel:Quote////|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 Ed List", false, false));
    end;

    // An editable List over a hidden row: not a served open, main's answer.
    [Test]
    [HandlerFunctions('EdListCancel')]
    procedure RunModalId_EdList_Hidden_TpCancel()
    begin
        Check('LookupCancel:Quote////|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 Ed List", true, false));
    end;

    // A SourceTableTemporary List: the caller keeps main's answer.
    [Test]
    [HandlerFunctions('TempListCancel')]
    procedure RunModalId_TempList_TpCancel()
    begin
        Check('LookupCancel:Quote////|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 Temp List", false, false));
    end;

    // The page's own code closes it: the caller keeps main's answer.
    [Test]
    [HandlerFunctions('CloseListAction')]
    procedure RunModalId_PageCodeClose()
    begin
        Check('LookupCancel:Quote////|No.: ORD-X|', RunModalIdCaller(Page::"NR ELK2 Close List", false, false));
    end;

    // A temporary record handed: not a served open, main's answer.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalId_TempRec_TpCancel()
    var
        Tmp: Record "NR ELK2 Hdr" temporary;
        A: Action;
    begin
        Start(false);
        Tmp.SetRange("No.", 'ORD-X');
        A := Page.RunModal(Page::"NR ELK2 List", Tmp);
        Check('LookupCancel:Quote////|No.: ORD-X', Format(A) + ':' + Show(Tmp));
    end;

    [ModalPageHandler]
    procedure ListNoAction(var P: TestPage "NR ELK2 List")
    begin
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NR ELK2 List")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListOK(var P: TestPage "NR ELK2 List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListOKCaught(var P: TestPage "NR ELK2 List")
    begin
        asserterror P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListOwnError(var P: TestPage "NR ELK2 List")
    begin
        Error('NR ELK2 handler error');
    end;

    [ModalPageHandler]
    procedure CloseListAction(var P: TestPage "NR ELK2 Close List")
    begin
        P.CloseIt.Invoke();
    end;

    [ModalPageHandler]
    procedure EdListCancel(var P: TestPage "NR ELK2 Ed List")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure TempListCancel(var P: TestPage "NR ELK2 Temp List")
    begin
        P.Cancel().Invoke();
    end;
}

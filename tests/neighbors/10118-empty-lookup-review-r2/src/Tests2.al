// Shapes head refuses as main does, apart from the served tests of "NR ELK2 Close Tests" so that their refusals mark no
// later test there.
codeunit 79641 "NR ELK2 Refused Tests"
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

    local procedure StatementTpClose(PageId: Integer; WithRow: Boolean; Filter: Text): Text
    var
        Hdr: Record "NR ELK2 Hdr";
    begin
        Start(WithRow);
        Hdr.SetFilter("No.", Filter);
        asserterror Page.RunModal(PageId, Hdr);
        exit(Show(Hdr) + '|' + GetLastErrorCode());
    end;

    // 1882 RunModal0_Empty_KeyFg0_*_TpOK: RunModal raises, the caller keeps its values.
    [Test]
    [HandlerFunctions('ListOK')]
    procedure RunModal0_TpOK()
    begin
        Check(' :Quote////|No.: ORD-X|TestActionNotFound', RunModal0Caller(false, true));
    end;

    // Not measured: the same close with the return value used. Refused as on main.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModal0_Lookup_TpClose()
    begin
        Check(' :Quote////|No.: ORD-X|TestCodeUnit', RunModal0Caller(false, true));
    end;

    // Not measured: the return value used, after a served open. Refused as on main.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModalId_Lookup_TpClose()
    begin
        Check(' :Quote////|No.: ORD-X|TestCodeUnit', RunModalIdCaller(Page::"NR ELK2 List", false, true));
    end;

    // A TestPage.Close() in the handler of an editable List called as a statement: refused as on main.
    [Test]
    [HandlerFunctions('EdListClose')]
    procedure RunModalId_EdList_Statement_TpClose()
    begin
        Check('Quote////|No.: ORD-X|TestCodeUnit', StatementTpClose(Page::"NR ELK2 Ed List", false, 'ORD-X'));
    end;

    // Not measured: the view shows a row. Refused as on main.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModalId_Statement_ViewWithRow_TpClose()
    begin
        Check('Quote////|No.: ORD-001|TestCodeUnit', StatementTpClose(Page::"NR ELK2 List", true, 'ORD-001'));
    end;

    [ModalPageHandler]
    procedure ListOK(var P: TestPage "NR ELK2 List")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListClose(var P: TestPage "NR ELK2 List")
    begin
        P.Close();
    end;

    [ModalPageHandler]
    procedure EdListClose(var P: TestPage "NR ELK2 Ed List")
    begin
        P.Close();
    end;
}

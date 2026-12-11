// The served TestPage.Close() shapes, which main refuses: apart from "NR ELK2 Close Tests" so that main's refusals mark no
// test there.
codeunit 79642 "NR ELK2 TpClose Tests"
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

    local procedure StatementTpClose(PageId: Integer; WithRow: Boolean; Filter: Text): Text
    var
        Hdr: Record "NR ELK2 Hdr";
    begin
        Start(WithRow);
        Hdr.SetFilter("No.", Filter);
        asserterror Page.RunModal(PageId, Hdr);
        exit(Show(Hdr) + '|' + GetLastErrorCode());
    end;

    // 1882 PageVar_Empty_KeyFg0_*_TpClose: RunModal raises, GetRecord blank.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure PageVar_TpClose()
    begin
        Check('Quote////||TestCodeUnit', PageVarGetRecord(false, true));
    end;

    // 1882 RunModal0_Empty_KeyFg0_*_TpClose: called as a statement.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModal0_Statement_TpClose()
    var
        Hdr: Record "NR ELK2 Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        asserterror Page.RunModal(0, Hdr);
        Check('Quote////|No.: ORD-X|TestCodeUnit', Show(Hdr) + '|' + GetLastErrorCode());
    end;

    // 1882 RunModalId_Empty_KeyFg0_*_TpClose and RunModalId_Hidden_KeyFg0_*_TpClose: called as a statement.
    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModalId_Statement_TpClose()
    begin
        Check('Quote////|No.: ORD-X|TestCodeUnit', StatementTpClose(Page::"NR ELK2 List", false, 'ORD-X'));
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure RunModalId_Statement_Hidden_TpClose()
    begin
        Check('Quote////|No.: ORD-X|TestCodeUnit', StatementTpClose(Page::"NR ELK2 List", true, 'ORD-X'));
    end;

    [ModalPageHandler]
    procedure ListClose(var P: TestPage "NR ELK2 List")
    begin
        P.Close();
    end;
}

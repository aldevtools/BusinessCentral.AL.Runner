// Page.RunModal(0, Rec) over a temporary caller record: 1882 measured only stored records, so the caller's record keeps
// main's answer (unchanged) after each close.
codeunit 79680 "NR ELK3 Temp Tests"
{
    Subtype = Test;

    local procedure Show(var R: Record "NR ELK2 Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5|%6', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note, R.GetFilters()));
    end;

    local procedure Run0Temp(HiddenRow: Boolean): Text
    var
        Hdr: Record "NR ELK2 Hdr";
        Tmp: Record "NR ELK2 Hdr" temporary;
        A: Action;
    begin
        Hdr.DeleteAll();
        if HiddenRow then begin
            Tmp."No." := 'ORD-Y';
            Tmp.Insert();
        end;
        Tmp.SetRange("No.", 'ORD-X');
        A := Page.RunModal(0, Tmp);
        exit(Format(A) + ':' + Show(Tmp) + '|n=' + Format(Tmp.Count()));
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_TempRec_TpCancel()
    begin
        Error('%1', Run0Temp(false));
    end;

    [Test]
    [HandlerFunctions('ListNoAction')]
    procedure RunModal0_TempRec_TpNoAction()
    begin
        Error('%1', Run0Temp(false));
    end;

    [Test]
    [HandlerFunctions('ListOKCaught')]
    procedure RunModal0_TempRec_TpOKCaught()
    begin
        Error('%1', Run0Temp(false));
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModal0_TempRec_Hidden_TpCancel()
    begin
        Error('%1', Run0Temp(true));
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
    procedure ListOKCaught(var P: TestPage "NR ELK2 List")
    begin
        asserterror P.OK().Invoke();
    end;
}

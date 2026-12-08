// Review round 1 of the TableRelation lookup from a List: every test reports, as the text of its last error, the field
// value after the lookup, the error out of the lookup, the triggers that ran (with the close action OnQueryClosePage saw)
// and the rows. Handler modes: 0 returns, 1 OK, 2 Cancel, 3 Close(), 4 raises, 5 OK then raises, 6 moves to K2 and
// returns, 13 moves to K2 then Close(). The Source/Scope pair of "RR Log" makes one trigger raise. A test that main or
// head refuses has a codeunit of its own ("RR Iso nn"), so no other test runs after a refused one.
codeunit 50889 "RR Help"
{
    var
        Log: Codeunit "RR Log";

    local procedure Setup(M: Integer; Source: Text; Scope: Text)
    var
        P: Record "RR Code P";
        C: Record "RR Code C";
        E: Record "RR Code E";
        S: Record "RR Code S";
        X: Record "RR Code X";
        T: Record "RR Code T";
        Q: Record "RR Code Q";
        F: Record "RR Code F";
        R: Record "RR Row";
    begin
        P.DeleteAll();
        C.DeleteAll();
        E.DeleteAll();
        S.DeleteAll();
        X.DeleteAll();
        T.DeleteAll();
        Q.DeleteAll();
        F.DeleteAll();
        R.DeleteAll();
        P.Code := 'K1';
        P.Insert();
        P.Code := 'K2';
        P.Insert();
        C.Code := 'K1';
        C.Insert();
        C.Code := 'K2';
        C.Insert();
        E.Code := 'K1';
        E.Insert();
        S.Code := 'K1';
        S.Insert();
        X.Code := 'K1';
        X.Insert();
        T.Code := 'K1';
        T.Insert();
        Q.Code := 'K1';
        Q.Insert();
        F.Code := 'K1';
        F.Insert();
        R.No := 'R1';
        R.Insert();
        Commit();
        Log.Set(M, Source, Scope);
    end;

    local procedure Rows() Result: Text
    var
        R: Record "RR Row";
    begin
        if R.FindSet() then
            repeat
                Result += R.No + '=' + R.RefP + R.RefC + ' ';
            until R.Next() = 0;
        Result += '(' + Format(R.Count()) + ')';
    end;

    local procedure LookList(var L: TestPage "RR Rows"; Which: Text): Text
    begin
        case Which of
            'P':
                begin
                    L.RefP.Lookup();
                    exit(L.RefP.Value());
                end;
            'C':
                begin
                    L.RefC.Lookup();
                    exit(L.RefC.Value());
                end;
            'E':
                begin
                    L.RefE.Lookup();
                    exit(L.RefE.Value());
                end;
            'S':
                begin
                    L.RefS.Lookup();
                    exit(L.RefS.Value());
                end;
            'X':
                begin
                    L.RefX.Lookup();
                    exit(L.RefX.Value());
                end;
            'T':
                begin
                    L.RefT.Lookup();
                    exit(L.RefT.Value());
                end;
            'Q':
                begin
                    L.RefQ.Lookup();
                    exit(L.RefQ.Value());
                end;
            'F':
                begin
                    L.RefF.Lookup();
                    exit(L.RefF.Value());
                end;
        end;
    end;

    local procedure LookCard(var Card: TestPage "RR Row Card"; Which: Text): Text
    begin
        if Which = 'P' then begin
            Card.RefP.Lookup();
            exit(Card.RefP.Value());
        end;
        Card.RefC.Lookup();
        exit(Card.RefC.Value());
    end;

    // How: 'edit' (List, OpenEdit, on R1), 'held' (the same, RefC holding K2), 'view' (List, OpenView), 'new' (List, OpenEdit, a new row R9), 'card' (Card, OpenEdit).
    procedure Look(How: Text; Which: Text; M: Integer; Source: Text; Scope: Text): Text
    var
        L: TestPage "RR Rows";
        Card: TestPage "RR Row Card";
        Row: Record "RR Row";
        V: Text;
    begin
        Setup(M, Source, Scope);
        Row.Get('R1');
        if How = 'held' then begin
            Row.RefC := 'K2';
            Row.Modify();
            Commit();
        end;
        case How of
            'view':
                begin
                    L.OpenView();
                    L.GoToRecord(Row);
                end;
            'new':
                begin
                    L.OpenEdit();
                    L.New();
                    L.No.SetValue('R9');
                end;
            'card':
                begin
                    Card.OpenEdit();
                    Card.GoToRecord(Row);
                end;
            else begin
                L.OpenEdit();
                L.GoToRecord(Row);
            end;
        end;
        asserterror begin
            if How = 'card' then
                V := LookCard(Card, Which)
            else
                V := LookList(L, Which);
            Error('RR_NO_ERROR');
        end;
        exit(StrSubstNo('v=%1 | err=%2 %3 | log=%4 | rows=%5', V, GetLastErrorText(), GetLastErrorCode(), Log.Take(), Rows()));
    end;
}

codeunit 50900 "RR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 2, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 4, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Returns_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, 'query', 'P'));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Ok()
    begin
        Error('OBS %1', Help.Look('view', 'P', 1, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Cancel()
    begin
        Error('OBS %1', Help.Look('view', 'P', 2, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_HandlerError()
    begin
        Error('OBS %1', Help.Look('view', 'P', 4, '', ''));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListView_CodePage_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'C', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 1, '', ''));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Ok_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 1, 'query', 'C'));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_HeldValue_Ok()
    begin
        Error('OBS %1', Help.Look('held', 'C', 1, '', ''));
    end;

    [Test]
    [HandlerFunctions('EModal')]
    procedure ListExt_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('SModal')]
    procedure ListSub_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'S', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('XModal')]
    procedure ListExtQuery_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'X', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('TModal')]
    procedure ListPartPage_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'T', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('QModal')]
    procedure ListQuerySubscriber_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'Q', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('FModal')]
    procedure ListEditableCodePage_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('PModal')]
    procedure Card_Plain_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'P', 0, '', ''));
    end;

    [Test]
    [HandlerFunctions('CModal')]
    procedure Card_CodePage_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'C', 0, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure EModal(var P: TestPage "RR Codes E")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure FModal(var P: TestPage "RR Codes F")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure QModal(var P: TestPage "RR Codes Q")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure SModal(var P: TestPage "RR Codes S")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure TModal(var P: TestPage "RR Codes T")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure XModal(var P: TestPage "RR Codes X")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50901 "RR Iso 01"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 3, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50902 "RR Iso 02"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_GoToKeyClose()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 13, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50903 "RR Iso 03"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 2, 'close', 'P'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50904 "RR Iso 04"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_NewRow_Close()
    begin
        Error('OBS %1', Help.Look('new', 'P', 3, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50905 "RR Iso 05"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListPlain_NewRow_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'P', 1, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50906 "RR Iso 06"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Close()
    begin
        Error('OBS %1', Help.Look('view', 'P', 3, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50907 "RR Iso 07"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_GoToKeyClose()
    begin
        Error('OBS %1', Help.Look('view', 'P', 13, '', ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50908 "RR Iso 08"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 'close', 'P'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50909 "RR Iso 09"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure ListView_Returns_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 'query', 'P'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "RR Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50910 "RR Iso 10"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 3, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50911 "RR Iso 11"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_GoToKeyClose()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 13, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50912 "RR Iso 12"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Returns_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, 'close', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50913 "RR Iso 13"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Ok_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 1, 'close', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50914 "RR Iso 14"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Cancel_ClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 2, 'close', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50915 "RR Iso 15"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Close_QueryCloseError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 3, 'query', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50916 "RR Iso 16"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_HandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 4, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50917 "RR Iso 17"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_OkThenHandlerError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 5, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50918 "RR Iso 18"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_OnOpenPageError()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, 'open', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50919 "RR Iso 19"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_AfterGetRecordErrorInHandler()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 6, 'get', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50920 "RR Iso 20"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_Returns_ConfirmUnhandled()
    begin
        Error('OBS %1', Help.Look('edit', 'C', 0, 'confirm', 'C'));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50921 "RR Iso 21"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('CModal')]
    procedure ListCode_NewRow_Ok()
    begin
        Error('OBS %1', Help.Look('new', 'C', 1, '', ''));
    end;

    [ModalPageHandler]
    procedure CModal(var P: TestPage "RR Codes C")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50922 "RR Iso 22"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('EModal')]
    procedure ListExt_Ok_ExtClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 1, 'close', 'extE'));
    end;

    [ModalPageHandler]
    procedure EModal(var P: TestPage "RR Codes E")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50923 "RR Iso 23"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('EModal')]
    procedure ListExt_Returns_ExtOnOpenPageError()
    begin
        Error('OBS %1', Help.Look('edit', 'E', 0, 'open', 'extE'));
    end;

    [ModalPageHandler]
    procedure EModal(var P: TestPage "RR Codes E")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50924 "RR Iso 24"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('SModal')]
    procedure ListSub_Ok_SubscriberClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'S', 1, 'close', 'subS'));
    end;

    [ModalPageHandler]
    procedure SModal(var P: TestPage "RR Codes S")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

codeunit 50925 "RR Iso 25"
{
    Subtype = Test;

    var
        Log: Codeunit "RR Log";
        Help: Codeunit "RR Help";

    [Test]
    [HandlerFunctions('SModal')]
    procedure ListSub_Cancel_SubscriberClosePageError()
    begin
        Error('OBS %1', Help.Look('edit', 'S', 2, 'close', 'subS'));
    end;

    [ModalPageHandler]
    procedure SModal(var P: TestPage "RR Codes S")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('RR handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('RR handler error');
                end;
            6:
                P.GoToKey('K2');
            13:
                begin
                    P.GoToKey('K2');
                    P.Close();
                end;
        end;
    end;
}

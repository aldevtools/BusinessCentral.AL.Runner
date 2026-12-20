// A TableRelation lookup from a field of a List the test opened with OpenEdit, the lookup page a List with
// Editable = false (measured on BC: Close, GoToKey then Close, a handler that returns and Cancel write nothing; OK
// writes). Neighbors: an editable lookup page, a List opened with OpenView, and a Card (main's pinned cell).
codeunit 50850 "RLC Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "RLC Cfg";

    local procedure Setup(M: Integer)
    var
        C: Record "RLC Code";
        F: Record "RLC Free";
        R: Record "RLC Row";
    begin
        C.DeleteAll();
        F.DeleteAll();
        R.DeleteAll();
        C.Code := 'C1';
        C.Insert();
        C.Code := 'C2';
        C.Insert();
        F.Code := 'F1';
        F.Insert();
        R.No := 'R1';
        R.Insert();
        Cfg.Set(M);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure LookupFromList(M: Integer): Text
    var
        P: TestPage "RLC Rows";
    begin
        Setup(M);
        P.OpenEdit();
        P.First();
        P.Ref.Lookup();
        exit(P.Ref.Value());
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_Close()
    begin
        Check(LookupFromList(3), '');
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_GoToKeyClose()
    begin
        Check(LookupFromList(4), '');
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_HandlerReturns()
    begin
        Check(LookupFromList(0), '');
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_Cancel()
    begin
        Check(LookupFromList(2), '');
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_Ok()
    begin
        Check(LookupFromList(1), 'C1');
    end;

    [Test]
    [HandlerFunctions('FreeModal')]
    procedure List_EditableLookupPage_Close()
    var
        P: TestPage "RLC Rows";
    begin
        Setup(3);
        P.OpenEdit();
        P.First();
        P.FreeRef.Lookup();
        Error('OBS v=%1', P.FreeRef.Value());
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure List_OpenView_Close()
    var
        P: TestPage "RLC Rows";
    begin
        Setup(3);
        P.OpenView();
        P.First();
        P.Ref.Lookup();
        Error('OBS v=%1', P.Ref.Value());
    end;

    [Test]
    [HandlerFunctions('CodesModal')]
    procedure Card_Close()
    var
        P: TestPage "RLC Row Card";
    begin
        Setup(3);
        P.OpenEdit();
        P.Ref.Lookup();
        Error('OBS v=%1', P.Ref.Value());
    end;

    [ModalPageHandler]
    procedure CodesModal(var P: TestPage "RLC Codes")
    begin
        case Cfg.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                begin
                    P.GoToKey('C2');
                    P.Close();
                end;
        end;
    end;

    [ModalPageHandler]
    procedure FreeModal(var P: TestPage "RLC Free Codes")
    begin
        P.Close();
    end;
}

// One row per way to open the page (standalone probes R6 to R8 of the entry forced-close-events).
codeunit 93210 "GR Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GR Trace";

    local procedure Start(var Row: Record "GR Row"; Rows: Integer; M: Text)
    var
        J: Integer;
    begin
        Row.DeleteAll();
        for J := 1 to Rows do begin
            Row.Id := J;
            Row.Num := J;
            Row.Insert();
        end;
        Row.Get(1);
        ClearLastError();
        T.Start(M);
    end;

    local procedure Say(Ok: Boolean)
    begin
        if Ok then
            T.Add('ok')
        else
            T.Add('raised');
        T.Add('err=' + GetLastErrorCode() + '|' + GetLastErrorText());
        ClearLastError();
    end;

    [TryFunction]
    local procedure TryDel(var Target: TestPage "GR Card")
    begin
        Target.Del.Invoke();
    end;

    [TryFunction]
    local procedure TryRead(var Target: TestPage "GR Card")
    begin
        T.Add('shown ' + Target.IdCtl.Value());
    end;

    [TryFunction]
    local procedure TryClose(var Target: TestPage "GR Card")
    begin
        Target.Close();
    end;

    local procedure Act(var Target: TestPage "GR Card")
    begin
        T.Clean();
        Say(TryDel(Target));
        Say(TryRead(Target));
        T.SetMode('A');
        Say(TryClose(Target));
    end;

    local procedure RelRow()
    var
        X: Record "GR Rel";
    begin
        X.DeleteAll();
        X.Id := 1;
        X.Insert();
    end;

    local procedure Finish()
    var
        L: Text;
        R: Record "GR Row";
    begin
        L := T.Take();
        Error('OBS rows=%1 %2', R.Count(), L);
    end;

    [ModalPageHandler]
    procedure Modal(var Target: TestPage "GR Card")
    begin
        Act(Target);
    end;

    [Test]
    procedure TrappedRunFilteredView()
    var
        Row: Record "GR Row";
        Target: TestPage "GR Card";
    begin
        Start(Row, 1, 'A');
        Row.SetRange(Num, 1);
        Target.Trap();
        Page.Run(Page::"GR Card", Row);
        Act(Target);
        Finish();
    end;

    [Test]
    procedure PageVariableSetTableView()
    var
        Row: Record "GR Row";
        Pg: Page "GR Card";
        Target: TestPage "GR Card";
    begin
        Start(Row, 2, 'A');
        Row.SetRange(Num, 1);
        Pg.SetTableView(Row);
        Target.Trap();
        Pg.Run();
        Act(Target);
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure RunModalAnswerAndGetRecord()
    var
        Row: Record "GR Row";
        Pg: Page "GR Card";
        A: Action;
    begin
        Start(Row, 2, 'A');
        Row.SetRange(Num, 1);
        Pg.SetTableView(Row);
        A := Pg.RunModal();
        T.Add(Format(A));
        Pg.GetRecord(Row);
        T.Add(Format(Row.Id));
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure RunModalRecordVariant()
    var
        Row: Record "GR Row";
        V: Variant;
        A: Action;
    begin
        Start(Row, 2, 'A');
        V := Row;
        A := Page.RunModal(Page::"GR Card", V);
        T.Add(Format(A));
        Finish();
    end;

    [Test]
    procedure RunObjectOfListRow()
    var
        Row: Record "GR Row";
        Host: TestPage "GR List";
        Target: TestPage "GR Card";
    begin
        Start(Row, 2, 'A');
        Host.OpenEdit();
        Host.First();
        Target.Trap();
        Host.OnRec.Invoke();
        Act(Target);
        Finish();
    end;

    [Test]
    procedure RunObjectPageView()
    var
        Row: Record "GR Row";
        Host: TestPage "GR List";
        Target: TestPage "GR Card";
    begin
        Start(Row, 2, 'A');
        Host.OpenEdit();
        Host.First();
        Target.Trap();
        Host.PView.Invoke();
        Act(Target);
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure RelationLookup()
    var
        Row: Record "GR Row";
        RH: TestPage "GR RelCard";
    begin
        Start(Row, 2, 'A');
        RelRow();
        RH.OpenEdit();
        RH.Ref.Lookup();
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure RelationLookupVetoThenCloseNoRow()
    var
        Row: Record "GR Row";
        RH: TestPage "GR RelCard";
    begin
        Start(Row, 1, 'V');
        RelRow();
        RH.OpenEdit();
        RH.Ref.Lookup();
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure RelationLookupVetoThenCloseRowLeft()
    var
        Row: Record "GR Row";
        RH: TestPage "GR RelCard";
    begin
        Start(Row, 2, 'V');
        RelRow();
        RH.OpenEdit();
        RH.Ref.Lookup();
        Finish();
    end;
}

codeunit 93211 "GR NoSubscriber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GR Trace";

    local procedure Start(var Row: Record "GR Row"; Rows: Integer)
    var
        J: Integer;
    begin
        Row.DeleteAll();
        for J := 1 to Rows do begin
            Row.Id := J;
            Row.Num := J;
            Row.Insert();
        end;
        Row.Get(1);
        T.Start('A');
    end;

    [ModalPageHandler]
    procedure Modal(var Target: TestPage "GR Bare")
    begin
        T.Clean();
        Target.Del.Invoke();
    end;

    local procedure Finish()
    var
        L: Text;
        R: Record "GR Row";
    begin
        L := T.Take();
        Error('OBS rows=%1 %2', R.Count(), L);
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure NoSubscriberBlankOfFilteredView()
    var
        Row: Record "GR Row";
        Pg: Page "GR Bare";
        A: Action;
    begin
        Start(Row, 2);
        Row.SetRange(Num, 1);
        Pg.SetTableView(Row);
        A := Pg.RunModal();
        T.Add(Format(A));
        Pg.GetRecord(Row);
        T.Add(Format(Row.Id) + ':' + Format(Row.Num));
        Finish();
    end;

    [Test]
    [HandlerFunctions('Modal')]
    procedure NoSubscriberBlankOfUnfiltered()
    var
        Row: Record "GR Row";
        Pg: Page "GR Bare";
        A: Action;
    begin
        Start(Row, 2);
        A := Pg.RunModal();
        T.Add(Format(A));
        Pg.GetRecord(Row);
        T.Add(Format(Row.Id) + ':' + Format(Row.Num));
        Finish();
    end;
}

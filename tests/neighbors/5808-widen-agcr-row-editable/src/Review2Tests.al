// The second review's shapes: each answers as main does, but for the tree behind the switched-off trace (the shape of corpus PR
// 2147), which reads on.
codeunit 58161 "NB5808 R2 Tests"
{
    Subtype = Test;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        TraceOn: Codeunit "NB5808 R2 Trace On";

    local procedure Check(Cell: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but was [%3]', Cell, Expected, Actual);
    end;

    local procedure Fresh()
    var
        Row: Record "NB5808 R2 Row";
        Mark: Record "NB5808 R2 Mark";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 60 do
            Row.InsertNumbered(I);
        Mark.DeleteAll();
        Trace.Reset();
        TraceOn.Reset();
    end;

    [Test]
    procedure ValidateEmpty60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Validate Empty";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22 0', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure ValidateOther60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Validate Other";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22 22', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure TreeWrite60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Tree Write";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '21 21', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure TreeTrace60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Tree Trace";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '63 0', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure TreeTraceOn60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Tree Trace On";
    begin
        Fresh();
        TraceOn.WriteTable(true);
        P.OpenEdit();
        Check('open', '22 23', Format(TraceOn.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure TreeSwitch60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Tree Switch";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22 0', Format(TraceOn.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure RefreshWrite60_Flip()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Refresh Write";
    begin
        Fresh();
        P.OpenEdit();
        Trace.Reset();
        Mark.DeleteAll();
        P.Flip.Invoke();
        Check('action', '24 24', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure AgcrWrite60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Agcr Write";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22 1', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure SubWrite60_Open()
    var
        Mark: Record "NB5808 R2 Mark";
        P: TestPage "NB5808 R2 Sub Write";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22 22', Format(Trace.Runs()) + ' ' + Format(Mark.Count()));
        P.Close();
    end;

    [Test]
    procedure GrowStyle60_Last()
    var
        Plain: Record "NB5808 R2 Plain";
        I: Integer;
        Opened: Integer;
        P: TestPage "NB5808 R2 Grow Style";
    begin
        Fresh();
        Plain.DeleteAll();
        for I := 1 to 60 do begin
            Plain."Line No." := I;
            Plain.Insert();
        end;
        P.OpenEdit();
        Opened := Trace.Runs();
        Trace.Reset();
        P.Last();
        Check('open, last', '44, 60 23', Format(Opened) + ', ' + P.LineCtl.Value() + ' ' + Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcAssigns60_Open()
    var
        P: TestPage "NB5808 R2 Proc Assigns";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22', Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcSteps60_Open()
    var
        P: TestPage "NB5808 R2 Proc Steps";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22', Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcFilters60_Open()
    var
        P: TestPage "NB5808 R2 Proc Filters";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22', Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcModifies60_Open()
    var
        P: TestPage "NB5808 R2 Proc Modifies";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22', Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcNested60_Open()
    var
        P: TestPage "NB5808 R2 Proc Nested";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '22', Format(Trace.Runs()));
        P.Close();
    end;

    [Test]
    procedure ProcReads60_Open()
    var
        P: TestPage "NB5808 R2 Proc Reads";
    begin
        Fresh();
        P.OpenEdit();
        Check('open', '44', Format(Trace.Runs()));
        P.Close();
    end;
}

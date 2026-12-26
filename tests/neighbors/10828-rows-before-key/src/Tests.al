codeunit 79801 "NRB Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NRB Log";

    local procedure Initialize()
    var
        Host: Record "NRB Host";
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Name := 'Stored';
        Host.Insert();
        Log.Take();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Document_Before_Value()
    var
        P: TestPage "NRB Document";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines."Line No.".Value() = '' then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure FactBox_Before_Visible()
    var
        P: TestPage "NRB FactBox Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[]', Log.Take());
    end;

    [Test]
    procedure TrigPart_Before_Visible()
    var
        P: TestPage "NRB Trig Card";
        Line: Record "NRB Trig Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[]', Log.Take());
    end;

    [Test]
    procedure Card_Before_Visible()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_Visible()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Before_Editable()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Editable() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_Editable()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Editable() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Before_First()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.First() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_First()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.First() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Before_Last()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Last() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_Last()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Last() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Before_New()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.New();
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_New()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.New();
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure ListPlus_Before_Visible()
    var
        P: TestPage "NRB ListPlus";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Document_Before_Visible()
    var
        P: TestPage "NRB Document";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines.Visible() then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Before_Value()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines."Line No.".Value() = '' then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;

    [Test]
    procedure Card_Around_Value()
    var
        P: TestPage "NRB Card";
        Line: Record "NRB Line";
    begin
        Initialize();
        Line.DeleteAll();
        Line."Doc No." := 'A';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'A';
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'OTHER';
        Line."Line No." := 20000;
        Line.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        if P.Lines."Line No.".Value() = '' then begin end;
        Check('[H.OnModify:H1/N1;]', Log.Take());
    end;
}

codeunit 78730 "NFL Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";

    [Test]
    procedure Document()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardWithoutError()
    var
        P: TestPage "NFL Card";
    begin
        Seed('');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure DocumentOpenView()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenView();
        Assert(Log.Take(), 'NEW AGCR ');
        P.Close();
    end;

    [Test]
    procedure TwoKeyLinks()
    var
        P: TestPage "NFL Two Keys";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure HostRefreshed()
    var
        P: TestPage "NFL Refreshed";
    begin
        Seed('error');
        P.OpenEdit();
        P.Refresh.Invoke();
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure DocumentTriggerRaises()
    var
        P: TestPage "NFL Raising";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure Card()
    var
        P: TestPage "NFL Card";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    local procedure Seed(Mode: Text)
    var
        Head: Record "NFL Head";
    begin
        Head.DeleteAll();
        Head."Code" := 'H1';
        Head.Insert();
        Head."Code" := 'H2';
        Head.Insert();
        Log.Reset(Mode);
    end;

    local procedure Assert(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>.', Expected, Actual);
    end;
}

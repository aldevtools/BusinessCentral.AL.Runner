// Shapes no cell covers on a Document that main opens after the error: main's answer stays.
codeunit 78731 "NFL Document As Before"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";

    [Test]
    procedure GetError()
    var
        P: TestPage "NFL Document";
    begin
        Seed('get');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure TriggerChecks()
    var
        P: TestPage "NFL Checking";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure OpenNew()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure HostMovesToAnotherRow()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenEdit();
        P.Next();
        P.Close();
    end;

    [Test]
    procedure PartInFactBoxes()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        P.Close();
    end;

    [Test]
    procedure AcceptedPartInFactBoxes()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR NEW AGCR V NEW AGCR ');
        P.Close();
    end;

    [Test]
    procedure TemporaryHostTypedThenCallOnPart()
    var
        P: TestPage "NFL Temporary Host";
    begin
        Seed('error');
        P.OpenEdit();
        Log.Take();
        P.Note.SetValue('typed');
        P.Lines.Last();
        Assert(Log.Take(), '');
        P.Close();
        Assert(Log.Take(), 'MOD ');
    end;

    [Test]
    procedure ActionRunsPage()
    var
        P: TestPage "NFL Runs Page";
        Plain: TestPage "NFL Plain Card";
    begin
        Seed('error');
        P.OpenEdit();
        Plain.Trap();
        P.OpenPlain.Invoke();
        Assert(Plain."Code".Value(), 'H1');
        Plain.Close();
        P.Close();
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

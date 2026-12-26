codeunit 78731 "NFL Refused"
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
    procedure CodeChangesHostRow()
    var
        P: TestPage "NFL Code Change";
    begin
        Seed('error');
        P.OpenEdit();
        P.Change.Invoke();
        P.Close();
    end;

    [Test]
    procedure FactBoxPartSavesInNewRecord()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('save');
        P.OpenEdit();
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

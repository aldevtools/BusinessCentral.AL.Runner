codeunit 78731 "NFL Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";

    [Test]
    procedure TestFieldError()
    var
        P: TestPage "NFL Document";
    begin
        Seed('testfield');
        P.OpenEdit();
        P.Close();
    end;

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
    procedure BesideAnotherPart()
    var
        P: TestPage "NFL Two Parts";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR NEW AGCR NEW AGCR ');
        P.Close();
    end;

    [Test]
    procedure InFactBoxes()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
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
    procedure HostFieldEditable()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Format(P.Note.Editable()), 'No');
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
    procedure HostChangesLinkValue()
    var
        P: TestPage "NFL Note Link";
    begin
        Seed('error');
        P.OpenEdit();
        P.Note.SetValue('changed');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('LookupHandler')]
    procedure HostForLookup()
    var
        Head: Record "NFL Head";
        Host: Page "NFL Document";
    begin
        Seed('error');
        Head.Get('H1');
        Host.SetRecord(Head);
        Host.LookupMode(true);
        asserterror Host.RunModal();
        Assert(GetLastErrorText(), 'The link value H1 is refused.');
    end;

    [ModalPageHandler]
    procedure LookupHandler(var P: TestPage "NFL Document")
    begin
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

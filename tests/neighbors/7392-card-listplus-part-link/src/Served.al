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
    procedure DocumentTestFieldAsBefore()
    var
        P: TestPage "NFL Document";
    begin
        Seed('testfield');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure DocumentBesideProviderAsBefore()
    var
        P: TestPage "NFL Provider Document";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure PartBesideUntouched()
    var
        P: TestPage "NFL Two Parts Plain";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Format(P.Lines.Last()), 'No');
        P.Close();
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
    procedure BesideAnotherPart()
    var
        P: TestPage "NFL Two Parts";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'V NEW AGCR NEW AGCR NEW AGCR ');
        Assert(Format(P.Quiet.Last()), 'No');
        Assert(Log.Take(), '');
        asserterror P.Quiet.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
    end;

    [Test]
    procedure InFactBoxes()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure HostFieldEditable()
    var
        P: TestPage "NFL Document";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Format(P.Note.Editable()), 'No');
        P.Close();
    end;

    [Test]
    procedure FieldErrorRaised()
    var
        P: TestPage "NFL Document";
    begin
        Seed('fielderror');
        asserterror P.OpenEdit();
        Assert(GetLastErrorCode(), 'NCLCSRTS:TableErrorStr');
    end;

    [Test]
    procedure RelationMissing()
    var
        P: TestPage "NFL Relation";
    begin
        Seed('');
        asserterror P.OpenEdit();
        Assert(GetLastErrorCode(), 'TestWrapped');
        Assert(Log.Take(), 'NEW AGCR ');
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
    procedure HostChangesLinkValue()
    var
        P: TestPage "NFL Note Link";
    begin
        Seed('error');
        P.OpenEdit();
        Log.Take();
        P.Note.SetValue('changed');
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Lines.Descr.SetValue('typed');
        Assert(GetLastErrorCode(), 'TestRowNotFound');
        P.Close();
        Assert(Log.Take(), '');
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
        Assert(GetLastErrorCode(), 'ClientPageAbort:FormAbort');
    end;

    [ModalPageHandler]
    procedure LookupHandler(var P: TestPage "NFL Document")
    begin
    end;

    [Test]
    procedure InFactBoxesNeitherProperty()
    var
        P: TestPage "NFL Factbox Neither";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Log.Take(), 'NEW AGCR ');
        P.Close();
    end;

    [Test]
    procedure InFactBoxesUpdatesItself()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('update');
        P.OpenEdit();
        Assert(Log.Take(), 'NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        P.Close();
    end;

    [Test]
    procedure InFactBoxesLineStoredThenFiltered()
    var
        Line: Record "NFL Line";
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'stored';
        Line.Insert();
        Log.Take();
        Assert(Format(P.Lines.Last()), 'No');
        P.Lines.Filter.SetFilter(Descr, 'stored');
        Assert(Format(P.Lines.Last()), 'Yes');
        Assert(P.Lines.Descr.Value(), 'stored');
        Assert(Log.Take(), 'AGCR ');
        P.Close();
    end;

    [Test]
    procedure InFactBoxesReadAsInteger()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        Assert(Format(P.Lines.Descr.AsInteger()), '0');
        P.Close();
    end;

    [Test]
    procedure TypeIntoLastRowBeside()
    var
        QuietLine: Record "NFL Quiet Line";
        P: TestPage "NFL Two Parts";
    begin
        Seed('error');
        QuietLine."Head Code" := 'H1';
        QuietLine."Line No." := 10000;
        QuietLine.Insert();
        P.OpenEdit();
        P.Quiet.Descr.SetValue('typed');
        Assert(Format(P.Quiet.Next()), 'No');
        Assert(P.Quiet.Descr.Value(), 'typed');
        P.Close();
    end;

    [Test]
    procedure HostTypedThenCallOnPart()
    var
        Head: Record "NFL Head";
        P: TestPage "NFL Card";
    begin
        Seed('error');
        P.OpenEdit();
        P.Note.SetValue('typed');
        Assert(Format(P.Lines.Last()), 'No');
        Head.Get('H1');
        Assert(Head.Note, 'typed');
        P.Close();
    end;

    [Test]
    procedure HostActionNeverRuns()
    var
        Head: Record "NFL Head";
        P: TestPage "NFL Code Change";
    begin
        Seed('error');
        P.OpenEdit();
        P.Change.Invoke();
        Assert(P.Note.Value(), '');
        P.Close();
        Head.Get('H1');
        Assert(Head.Note, '');
    end;

    [Test]
    procedure HostTypedWithCodeOnModify()
    var
        Head: Record "NFL Head";
        P: TestPage "NFL Card Modify Code";
    begin
        Seed('error');
        P.OpenEdit();
        P.Note.SetValue('typed');
        Assert(Log.Take(), 'V NEW AGCR ');
        Assert(Format(P.Lines.Last()), 'No');
        Assert(Log.Take(), 'MODIFY ');
        Head.Get('H1');
        Assert(Head.Note, 'typed');
        P.Close();
    end;

    [Test]
    procedure HostTypedThenCallOnFactBoxPart()
    var
        Head: Record "NFL Head";
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        P.Note.SetValue('typed');
        Assert(Format(P.Lines.Last()), 'No');
        Head.Get('H1');
        Assert(Head.Note, '');
        P.Lines.Descr.Activate();
        Head.Get('H1');
        Assert(Head.Note, 'typed');
        P.Close();
    end;

    local procedure Seed(Mode: Text)
    var
        Head: Record "NFL Head";
        Line: Record "NFL Line";
        QuietLine: Record "NFL Quiet Line";
    begin
        Line.DeleteAll();
        QuietLine.DeleteAll();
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

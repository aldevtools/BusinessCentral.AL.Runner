codeunit 55222 "Neutral Action Save Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ListAndCardPartCalculatedField()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 1);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(1);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure StoredFieldPutBack()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 2);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteRestored.Invoke();
        Header.Get(2);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure HiddenPart()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Hidden Host";
    begin
        Initialize(Header, 3);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteHeader.Invoke();
        Header.Get(3);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure AssignedWithoutParts()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Plain Host";
    begin
        Initialize(Header, 4);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteAssigned.Invoke();
        Header.Get(4);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure AssignedWithParts()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 5);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteAssigned.Invoke();
        Header.Get(5);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure TwoCalculatedFields()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 6);
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.WriteTwo.Invoke();
        Header.Get(6);
        Header.TestField(Saves, 1);
        Host.Description.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure RenamedTables()
    var
        Header: Record "Neutral Renamed Header";
        Line: Record "Neutral Renamed Line";
        Host: TestPage "Neutral Renamed Host";
    begin
        Header."No." := 'N1';
        Header.Title := 'Original';
        Header.Insert();
        Line."No." := 'N1';
        Line."Linked Code" := 'LINKED';
        Line.Insert();
        Commit();
        Host.OpenView();
        Host.GoToRecord(Header);
        Host.Publish.Invoke();
        Header.Get('N1');
        Header.TestField("Write Count", 1);
        Host.Title.AssertEquals('Stored by action');
        Host.Close();
    end;

    [Test]
    procedure EditedRowSavedBeforeAction()
    var
        Header: Record "Neutral Action Header";
        Host: TestPage "Neutral Action Host";
    begin
        Initialize(Header, 8);
        Host.OpenEdit();
        Host.GoToRecord(Header);
        Host.Description.SetValue('Typed by the test');
        Host.WriteHeader.Invoke();
        Header.Get(8);
        Header.TestField(Description, 'Stored by action');
        Header.TestField(Saves, 2);
        Host.Close();
    end;

    local procedure Initialize(var Header: Record "Neutral Action Header"; Id: Integer)
    var
        Detail: Record "Neutral Action Detail";
    begin
        Header.Init();
        Header.Id := Id;
        Header.Description := 'Original';
        Header.Insert();
        Detail.Id := Id;
        Detail."Related Code" := 'LINKED';
        Detail.Amount := 7;
        Detail.Insert();
        Commit();
    end;
}

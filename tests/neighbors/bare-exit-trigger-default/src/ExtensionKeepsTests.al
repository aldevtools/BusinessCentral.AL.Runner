// An extension's unnamed exit not run where BC ends another way: head must give main's answer. Every test ends with an
// error that names the row and the trigger log, so both binaries print what they reached.
codeunit 78663 "Neighbors BE Ext Keeps Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    procedure Changed_ECard()
    var
        P: TestPage "Neighbors BE ECard";
    begin
        Start('');
        Seed();
        P.OpenEdit();
        ChangeStored();
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure Changed_EList()
    var
        P: TestPage "Neighbors BE EList";
    begin
        Start('');
        Seed();
        P.OpenEdit();
        ChangeStored();
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure RaisedModify_ECard()
    var
        P: TestPage "Neighbors BE ECard";
    begin
        Start('');
        Seed();
        P.OpenEdit();
        asserterror P.Id.SetValue('abc');
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure RaisedModify_EList()
    var
        P: TestPage "Neighbors BE EList";
    begin
        Start('');
        Seed();
        P.OpenEdit();
        asserterror P.Id.SetValue('abc');
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure RaisedInsert_EList()
    var
        P: TestPage "Neighbors BE EList";
    begin
        Start('');
        P.OpenNew();
        asserterror P.Id.SetValue('abc');
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure SelfInsert_EList()
    var
        P: TestPage "Neighbors BE EList";
    begin
        Start('X:self');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        S.Init(Mode);
        Commit();
    end;

    local procedure Seed()
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.Id := 1;
        Row.Name := 'a';
        Row.Insert();
        Commit();
    end;

    local procedure ChangeStored()
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.Get(1);
        Row.Name := 'other';
        Row.Modify();
    end;

    local procedure Report()
    var
        Row: Record "Neighbors BE Row";
        Name: Text;
    begin
        Name := '-';
        if Row.Get(1) then
            Name := Row.Name;
        Error('row <%1> log <%2>', Name, S.Trace());
    end;
}

// The same shapes where main refused: an extension's veto at an insert outside a top-level List, and the page's own trigger.
codeunit 78664 "Neighbors BE Card Ins Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    procedure RaisedInsert_ECard()
    var
        P: TestPage "Neighbors BE ECard";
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
    procedure SelfInsert_ECard()
    var
        P: TestPage "Neighbors BE ECard";
    begin
        Start('X:self');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure SelfInsert_Own()
    var
        P: TestPage "Neighbors BE SelfCard";
    begin
        Start('O:self');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Report();
    end;

    [Test]
    procedure RaisedInsert_Own()
    var
        P: TestPage "Neighbors BE SelfCard";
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
    procedure Changed_Own()
    var
        P: TestPage "Neighbors BE SelfCard";
        Row: Record "Neighbors BE Row";
    begin
        Start('');
        Row.Id := 1;
        Row.Name := 'a';
        Row.Insert();
        Commit();
        P.OpenEdit();
        Row.Get(1);
        Row.Name := 'other';
        Row.Modify();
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

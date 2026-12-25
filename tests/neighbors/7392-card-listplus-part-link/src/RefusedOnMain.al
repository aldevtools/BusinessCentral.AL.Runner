codeunit 78732 "NFL Refused On Main"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";

    [Test]
    procedure NavigatePageHost()
    var
        P: TestPage "NFL Navigate";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure CardBesideProvider()
    var
        P: TestPage "NFL Provider Card";
    begin
        Seed('error');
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

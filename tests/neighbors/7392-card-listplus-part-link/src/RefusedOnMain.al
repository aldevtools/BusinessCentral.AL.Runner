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

    [Test]
    procedure FactBoxPartSavesInNewRecord()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('save');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure FactBoxPartLineAddedMeanwhile()
    var
        P: TestPage "NFL Factbox";
    begin
        Seed('error');
        P.OpenEdit();
        AddLine();
        if P.Lines.GoToKey('H1', 10000) then;
        P.Close();
    end;

    [Test]
    procedure FailedPartLineAddedThenHostTyped()
    var
        P: TestPage "NFL Card";
    begin
        Seed('error');
        P.OpenEdit();
        AddLine();
        P.Note.SetValue('changed');
        P.Lines.Last();
        P.Close();
    end;

    [Test]
    procedure HostTypedWithCodeOnModify()
    var
        P: TestPage "NFL Card Modify Code";
    begin
        Seed('error');
        P.OpenEdit();
        P.Note.SetValue('changed');
        P.Lines.Last();
        P.Close();
    end;

    local procedure AddLine()
    var
        Line: Record "NFL Line";
    begin
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
    end;

    local procedure Seed(Mode: Text)
    var
        Head: Record "NFL Head";
        Line: Record "NFL Line";
    begin
        Line.DeleteAll();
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

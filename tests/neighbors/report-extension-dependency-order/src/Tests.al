codeunit 61860 "NB Order Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    local procedure Before(Xml: Text; First: Text; Second: Text)
    begin
        if (StrPos(Xml, First) = 0) or (StrPos(Xml, Second) <= StrPos(Xml, First)) then
            Error('%1 is not before %2 in %3', First, Second, Xml);
    end;

    local procedure Traced(Expected: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Expected then
            Error('trace %1', Got);
    end;

    // An outside measurement of this shape on real BC (al-runner issue 10582): dependency first, ids falling.
    [Test]
    procedure TwoAppsOnAPathWithFallingIds()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Falling");
        Before(Xml, 'LibCol', 'DepCol');
        Traced('Lib;Dep;');
    end;

    [Test]
    procedure TwoAppsOnAPathWithRisingIds()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Rising");
        Before(Xml, 'LibCol', 'DepCol');
        Traced('Lib;Dep;');
    end;

    [Test]
    procedure ThreeAppsOnAPathWithFallingIds()
    var
        Xml: Text;
    begin
        Log.Take();
        Xml := Log.Save(Report::"NB Chain");
        Before(Xml, 'LibCol', 'DepCol');
        Before(Xml, 'DepCol', 'TopCol');
        Traced('Lib;Dep;Top;');
    end;

    [Test]
    procedure HolderWithTwoIndependentDependentsBelowItsId()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Holder");
        Before(Xml, 'LibCol', 'DepCol');
        Before(Xml, 'DepCol', 'SideCol');
    end;

    [Test]
    procedure LabelsOfTwoAppsOnAPath()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Labels");
        Before(Xml, 'LibLabel', 'DepLabel');
    end;

    [Test]
    procedure TwoLabelsInOneExtensionStayRefused()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Two Labels");
        Before(Xml, 'LibLabel', 'DepLabel');
    end;

    [Test]
    procedure LabelsOfThreeAppsOnAPath()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Chain Labels");
        Before(Xml, 'LibLabel', 'DepLabel');
        Before(Xml, 'DepLabel', 'TopLabel');
    end;

    [Test]
    procedure LabelsOfTwoExtensionsOfOneApp()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB One App Labels");
        Before(Xml, 'FirstLabel', 'SecondLabel');
    end;

    [Test]
    procedure AppsWithAPathBetweenSomePairsStayRefused()
    var
        Xml: Text;
    begin
        Xml := Log.Save(Report::"NB Partly");
        Before(Xml, 'LibCol', 'DepCol');
    end;
}

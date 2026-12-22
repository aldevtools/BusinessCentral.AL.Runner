// al-runner issue 10028: an app with platform and application and no dependencies list (XApp P of corpus PR 1843) sees
// what the Application aggregate depends on. Here the aggregate and its dependency are stand-ins (deps/).
codeunit 50291 "NB Floor Only Tests"
{
    Subtype = Test;

    // Uses a table of the app the aggregate depends on, without declaring it.
    [Test]
    procedure UsesTableOfAggregateDependency()
    var
        Item: Record "NB Base Item";
    begin
        Item."No." := 'A';
        Item.Description := 'seen';
        Item.Insert();
        Item.Get('A');
        if Item.Description <> 'seen' then
            Error('Description: %1', Item.Description);
    end;

    // Uses nothing of another app: a test of the same program.
    [Test]
    procedure UsesOwnCodeOnly()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;

    // ModuleInfo of this app reads its dependency list. Unmeasured for this form: al-runner keeps main's list, asserted by
    // nothing here.
    [Test]
    procedure ModuleInfoDependenciesRead()
    var
        Info: ModuleInfo;
        Dep: ModuleDependencyInfo;
        Names: Text;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        foreach Dep in Info.Dependencies() do
            Names += Dep.Name + ';';
    end;
}

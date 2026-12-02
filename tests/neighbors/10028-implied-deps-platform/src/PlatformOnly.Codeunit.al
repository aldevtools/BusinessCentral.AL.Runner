// al-runner issue 10028: an app with platform and no application implies System only, which every app sees: no flag,
// and ModuleInfo keeps main's answer.
codeunit 50291 "NB Platform Only Tests"
{
    Subtype = Test;

    [Test]
    procedure UsesSystemTable()
    var
        Company: Record Company;
    begin
        if Company.TableCaption() = '' then
            Error('caption');
    end;

    [Test]
    procedure ModuleInfoDependencies()
    var
        Info: ModuleInfo;
        Dep: ModuleDependencyInfo;
        Names: Text;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        foreach Dep in Info.Dependencies() do
            Names += Dep.Name + ';';
        Error('Dependencies: %1', Names);
    end;
}

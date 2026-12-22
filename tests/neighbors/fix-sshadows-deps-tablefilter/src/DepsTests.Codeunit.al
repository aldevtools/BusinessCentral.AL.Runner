// ModuleInfo.Dependencies per manifest shape (al-runner issue 10062). The deps/ apps stand in for System Application,
// Base Application and Application (their real ids) and for the fixtures S, T, U, P, A of corpus PR 1947 / corpus master
// tests/al-language-implied-app. Each test asserts BC's value where a cell measures it, and shows the list where it does not.
codeunit 50320 "NB Deps Tests"
{
    Subtype = Test;

    [Test]
    procedure Pinned_OwnList_BothFloorsDeclared()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Check(List(Info), 'NB S; NB T; NB P; NB A; NB N; NB O; NB Q; Application; NB U; ');
    end;

    [Test]
    procedure S_ApplicationFloor_SystemApplication()
    begin
        Check(DepsOf('10062d00-0000-4000-8000-000000000051'), 'System Application; Application; ');
    end;

    [Test]
    procedure T_ApplicationFloor_BaseApplication()
    begin
        Check(DepsOf('10062d00-0000-4000-8000-000000000052'), 'Base Application; Application; ');
    end;

    [Test]
    procedure U_PlatformOnly_NothingDeclared()
    begin
        Check(DepsOf('f0062d00-0000-4000-8000-0000000000a0'), '');
    end;

    [Test]
    procedure P_ApplicationFloor_NothingDeclared()
    begin
        Check(DepsOf('10062d00-0000-4000-8000-000000000053'), 'Application; ');
    end;

    [Test]
    procedure A_PlatformOnly_SystemApplication()
    begin
        Check(DepsOf('10062d00-0000-4000-8000-000000000054'), 'System Application; ');
    end;

    [Test]
    procedure O_ApplicationFloor_DeclaredDescending_SortedById()
    begin
        Check(DepsOf('10062d00-0000-4000-8000-000000000056'), 'System Application; Application; NB U; ');
    end;

    [Test]
    procedure N_NoFloor_MainKept()
    begin
        Error(DepsOf('10062d00-0000-4000-8000-000000000055'));
    end;

    [Test]
    procedure Q_ApplicationWithoutPlatform_MainKept()
    begin
        Error(DepsOf('10062d00-0000-4000-8000-000000000057'));
    end;

    [Test]
    procedure SystemApplicationStandIn_PlatformOnly_NothingDeclared()
    begin
        Check(DepsOf('63ca2fa4-4f03-4f2b-a480-172fef340d3f'), '');
    end;

    local procedure DepsOf(Id: Guid): Text
    var
        Info: ModuleInfo;
    begin
        if not NavApp.GetModuleInfo(Id, Info) then
            exit('not found');
        exit(List(Info));
    end;

    local procedure List(Info: ModuleInfo) Result: Text
    var
        Dep: ModuleDependencyInfo;
    begin
        foreach Dep in Info.Dependencies() do
            Result += Dep.Name + '; ';
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;
}

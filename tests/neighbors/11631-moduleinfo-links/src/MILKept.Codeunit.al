// The other members of ModuleInfo: as on main.
codeunit 50600 "MIL Kept"
{
    Subtype = Test;

    [Test]
    procedure Own_Name()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('Neighbors ModuleInfo Links', Info.Name());
    end;

    [Test]
    procedure Own_Publisher()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('alrunner', Info.Publisher());
    end;

    [Test]
    procedure Own_Version()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('1.0.0.0', Format(Info.AppVersion()));
    end;

    [Test]
    procedure Dep_Name()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000002', Info);
        Eq('ModuleInfo Links Dep', Info.Name());
    end;

    [Test]
    procedure SysApp_Name()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('System Application', Info.Name());
    end;

    [Test]
    procedure NeverAssigned_Name()
    var
        Info: ModuleInfo;
    begin
        Eq('', Info.Name());
    end;

    [Test]
    procedure UnknownId_False()
    var
        Info: ModuleInfo;
    begin
        Eq('No', Format(NavApp.GetModuleInfo('0D6F1E2A-0000-4000-8000-0000000000AB', Info)));
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
}

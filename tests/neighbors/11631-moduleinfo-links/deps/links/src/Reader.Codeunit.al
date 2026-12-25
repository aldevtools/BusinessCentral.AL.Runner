codeunit 50620 "MIL Dep Reader"
{
    // The links of the running app (this one) and of the app that called.
    procedure Own(): Text
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.EULA() + '|' + Info.Help() + '|' + Info.PrivacyStatement());
    end;

    procedure Caller(): Text
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCallerModuleInfo(Info);
        exit(Info.EULA() + '|' + Info.Help() + '|' + Info.PrivacyStatement() + '|' + Info.ContextSensitiveHelpUrl());
    end;
}

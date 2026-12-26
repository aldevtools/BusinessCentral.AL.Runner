// The four links where corpus:"LT AC ModuleInfo Help" measures the state, through each way a ModuleInfo reaches the read.
codeunit 50601 "MIL Served"
{
    Subtype = Test;

    [Test]
    procedure SysApp_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure SysApp_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2009120', Info.EULA());
    end;

    [Test]
    procedure SysApp_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Info.Help());
    end;

    [Test]
    procedure SysApp_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=724009', Info.PrivacyStatement());
    end;

    [Test]
    procedure BaseApp_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('437dbf0e-84ff-417a-965d-ed2bb9650972', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure BaseApp_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('437dbf0e-84ff-417a-965d-ed2bb9650972', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2009120', Info.EULA());
    end;

    [Test]
    procedure BaseApp_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('437dbf0e-84ff-417a-965d-ed2bb9650972', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2104024', Info.Help());
    end;

    [Test]
    procedure BaseApp_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('437dbf0e-84ff-417a-965d-ed2bb9650972', Info);
        Eq('https://go.microsoft.com/fwlink/?LinkId=724009', Info.PrivacyStatement());
    end;

    [Test]
    procedure Own_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Own_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('https://example.com/own/eula', Info.EULA());
    end;

    [Test]
    procedure Own_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('', Info.Help());
    end;

    [Test]
    procedure Own_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure Dep_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000002', Info);
        Eq('https://example.com/dep/eula', Info.EULA());
    end;

    [Test]
    procedure Dep_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000002', Info);
        Eq('https://example.com/dep/help?a=1&b=2', Info.Help());
    end;

    [Test]
    procedure Dep_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000002', Info);
        Eq('https://example.com/dep/privacy', Info.PrivacyStatement());
    end;

    [Test]
    procedure NeverAssigned_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Cleared_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Clear(Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure ReturnedUnassigned_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Unassigned();
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure CopiedUnassigned_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Other;
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure ByVarUnassigned_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        ByVar(Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure NeverAssigned_EULA()
    var
        Info: ModuleInfo;
    begin
        Eq('', Info.EULA());
    end;

    [Test]
    procedure Cleared_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Clear(Info);
        Eq('', Info.EULA());
    end;

    [Test]
    procedure ReturnedUnassigned_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Unassigned();
        Eq('', Info.EULA());
    end;

    [Test]
    procedure CopiedUnassigned_EULA()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Other;
        Eq('', Info.EULA());
    end;

    [Test]
    procedure ByVarUnassigned_EULA()
    var
        Info: ModuleInfo;
    begin
        ByVar(Info);
        Eq('', Info.EULA());
    end;

    [Test]
    procedure NeverAssigned_Help()
    var
        Info: ModuleInfo;
    begin
        Eq('', Info.Help());
    end;

    [Test]
    procedure Cleared_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Clear(Info);
        Eq('', Info.Help());
    end;

    [Test]
    procedure ReturnedUnassigned_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Unassigned();
        Eq('', Info.Help());
    end;

    [Test]
    procedure CopiedUnassigned_Help()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Other;
        Eq('', Info.Help());
    end;

    [Test]
    procedure ByVarUnassigned_Help()
    var
        Info: ModuleInfo;
    begin
        ByVar(Info);
        Eq('', Info.Help());
    end;

    [Test]
    procedure NeverAssigned_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure Cleared_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Clear(Info);
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure ReturnedUnassigned_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Unassigned();
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure CopiedUnassigned_PrivacyStatement()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Info := Other;
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure ByVarUnassigned_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        ByVar(Info);
        Eq('', Info.PrivacyStatement());
    end;

    [Test]
    procedure CopiedFound_Help()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Other := Info;
        Clear(Info);
        Info := Other;
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Info.Help());
    end;

    [Test]
    procedure ByValueFound_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', ByValue(Info));
    end;

    [Test]
    procedure ArrayElement_Help()
    var
        Infos: array[2] of ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Infos[2]);
        Eq('', Infos[1].Help());
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Infos[2].Help());
    end;

    [Test]
    procedure ListElement_Help()
    var
        Info: ModuleInfo;
        List: List of [ModuleInfo];
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        List.Add(Info);
        Clear(Info);
        List.Get(1, Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Info.Help());
    end;

    [Test]
    procedure CurrentInDependency()
    var
        Reader: Codeunit "MIL Dep Reader";
    begin
        Eq('https://example.com/dep/eula|https://example.com/dep/help?a=1&b=2|https://example.com/dep/privacy', Reader.Own());
    end;

    [Test]
    procedure CallerFromDependency()
    var
        Reader: Codeunit "MIL Dep Reader";
    begin
        Eq('https://example.com/own/eula|||', Reader.Caller());
    end;

    [Test]
    procedure CallerCallstack_Eula()
    begin
        Eq('https://example.com/own/eula', FromCallstack());
    end;

    [Test]
    procedure NoParentheses_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Info.Help);
    end;

    [Test]
    procedure IntoVariant_Help()
    var
        Info: ModuleInfo;
        V: Variant;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        V := Info.Help();
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Format(V));
    end;

    [Test]
    procedure InTryFunction()
    begin
        if not TryRead() then Error('not read');
    end;

    [Test]
    procedure Dep_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000002', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure BusinessFoundation_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('f3552374-a1f2-4356-848e-196002525837', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Application_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('c1335042-3002-4257-bf8a-75c898ccb1b8', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Odd_ContextUrlStated()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000003', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Odd_HttpEula()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000003', Info);
        Eq('http://example.com/eula', Info.EULA());
    end;

    [Test]
    procedure Odd_NonAsciiHelp()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000003', Info);
        Eq('https://example.com/hélp', Info.Help());
    end;

    [Test]
    procedure Odd_251Privacy()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000003', Info);
        Eq('https://example.com/pppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppp', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_Https249_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000010', Info);
        Eq('https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_HttpsUpper251_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000010', Info);
        Eq('HTTPS://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_Mixed2048_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000010', Info);
        Eq('HTTPS://EXAMPLE.COM/é baaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_Https1001_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000010', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_Https250_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000011', Info);
        Eq('https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_Http249_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000011', Info);
        Eq('http://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_Blank250_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000011', Info);
        Eq('https://example.com/b aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_Https2048_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000011', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_Https251_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000012', Info);
        Eq('https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_Http250_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000012', Info);
        Eq('http://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_NonAscii250_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000012', Info);
        Eq('https://example.com/éaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_HttpsUpper249_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000012', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_Https1001_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000013', Info);
        Eq('https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_Http251_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000013', Info);
        Eq('http://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_Blank251_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000013', Info);
        Eq('https://example.com/b aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_HttpsUpper250_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000013', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_Https2048_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000014', Info);
        Eq('https://example.com/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_HttpUpper249_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000014', Info);
        Eq('HTTP://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_NonAscii251_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000014', Info);
        Eq('https://example.com/éaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_HttpsUpper251_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000014', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_HttpsUpper249_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000015', Info);
        Eq('HTTPS://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_HttpUpper250_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000015', Info);
        Eq('HTTP://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_Tab_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000015', Info);
        Eq('https://example.com/a' + Tab() + 'b', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_Http249_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000015', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    [Test]
    procedure Form_HttpsUpper250_EULA()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000016', Info);
        Eq('HTTPS://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.EULA());
    end;

    [Test]
    procedure Form_HttpUpper251_Help()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000016', Info);
        Eq('HTTP://EXAMPLE.COM/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', Info.Help());
    end;

    [Test]
    procedure Form_Supplementary_PrivacyStatement()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000016', Info);
        Eq('https://example.com/😀', Info.PrivacyStatement());
    end;

    [Test]
    procedure Form_Http250_ContextSensitiveHelpUrl()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('7c1f0e52-3a4b-4d6c-8e9f-116310000016', Info);
        Eq('', Info.ContextSensitiveHelpUrl());
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('V:[%1]', Actual);
    end;
    local procedure Tab(): Text
    var
        Character: Char;
    begin
        Character := 9;
        exit(Format(Character));
    end;

    local procedure Unassigned() Result: ModuleInfo
    begin
    end;

    local procedure ByVar(var Info: ModuleInfo)
    begin
        Eq('', Info.Help());
    end;

    local procedure ByValue(Info: ModuleInfo): Text
    begin
        exit(Info.Help());
    end;

    local procedure FromCallstack(): Text
    var
        Info: ModuleInfo;
        List: List of [ModuleInfo];
    begin
        List := NavApp.GetCallerCallstackModuleInfos();
        List.Get(1, Info);
        exit(Info.EULA());
    end;

    [TryFunction]
    local procedure TryRead()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('63ca2fa4-4f03-4f2b-a480-172fef340d3f', Info);
        Eq('https://go.microsoft.com/fwlink/?linkid=2103698', Info.Help());
    end;
}

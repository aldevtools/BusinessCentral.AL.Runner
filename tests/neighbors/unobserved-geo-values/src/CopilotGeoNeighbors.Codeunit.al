dotnet
{
    assembly("Microsoft.Dynamics.Nav.Service.CopilotApi")
    {
        type("Microsoft.Dynamics.Nav.Service.CopilotApi.AL.ALCopilotFunctions"; CopilotFunctions) { }
    }
}

codeunit 78620 "Copilot Geo Neighbors"
{
    Subtype = Test;

    var
        Copilot: DotNet CopilotFunctions;

    // Declaring the type and never calling it leaves a test as it was. It is also the one passing test that the
    // neighbor tool needs to compare the two runs.
    [Test]
    procedure DeclaredAndNotCalled()
    begin
    end;

    // The two served members, on a run that does not stand for the measured server.
    [Test]
    procedure IsWithinGeoWithoutMeasuredServer()
    var
        Within: Boolean;
    begin
        Within := Copilot.IsWithinGeo();
    end;

    [Test]
    procedure IsWithinEudbWithoutMeasuredServer()
    var
        Within: Boolean;
    begin
        Within := Copilot.IsWithinEUDB();
    end;

    // The try function of the System Application: a refusal is not an AL error it can catch.
    [Test]
    procedure TryFunctionWithoutMeasuredServer()
    var
        Within: Boolean;
    begin
        if Ask(Within) then;
    end;

    // The members of the same type that stay unimplemented.
    [Test]
    procedure GetConfigurationSettingStaysRefused()
    var
        Setting: Text;
    begin
        Setting := Copilot.GetConfigurationSetting('name');
    end;

    [Test]
    procedure GetPpacTenantSettingsStaysRefused()
    var
        Setting: Text;
    begin
        Setting := Copilot.GetPPACTenantSettings();
    end;

    [TryFunction]
    local procedure Ask(var Within: Boolean)
    begin
        Within := Copilot.IsWithinGeo();
    end;
}

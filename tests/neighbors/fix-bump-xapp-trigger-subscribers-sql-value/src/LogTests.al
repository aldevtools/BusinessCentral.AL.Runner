codeunit 52979 "NRV Log Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;

    local procedure Mark()
    begin
        Stmts := SessionInformation.SqlStatementsExecuted();
    end;

    local procedure Spent(): BigInteger
    begin
        exit(SessionInformation.SqlStatementsExecuted() - Stmts);
    end;

    // Format of the difference only goes to telemetry (main: Unknown difference, marked text, clean).
    [Test]
    procedure M_DifferenceFormattedIntoTelemetry()
    var
        Row: Record "NRV Discard Row";
        Dims: Dictionary of [Text, Text];
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Dims.Add('stmts', Format(Spent()));
        Session.LogMessage('0000PRB', 'statements', Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, Dims);
    end;

    // StrSubstNo of the difference only goes to telemetry.
    [Test]
    procedure N_DifferenceStrSubstNoIntoTelemetry()
    var
        Row: Record "NRV Delta Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Session.LogMessage('0000PRC', StrSubstNo('statements %1', Spent()), Verbosity::Normal, DataClassification::SystemMetadata, TelemetryScope::ExtensionPublisher, 'k', 'v');
    end;
}

codeunit 53666 "IS R7 Local Binding Tests"
{
    Subtype = Test;

    // P47's stopped subscriber bound a local manual subscriber; the binding died with its frame, so P47's install code
    // runs as on main and nothing catches its event.
    [Test]
    procedure PartnerDependency_LocalBindingInStop_InstallRow()
    var
        Log: Record "IS R7 P47 Log";
    begin
        Log.Get('p47 install');
        if Log.Get('p47 caught') then
            Error('a binding of the stopped subscriber caught the event');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}

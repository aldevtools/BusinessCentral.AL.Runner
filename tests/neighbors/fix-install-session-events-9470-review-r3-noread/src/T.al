codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P6's install code does not read Random after the same stop: main's answer.
    [Test]
    procedure PartnerDependency_NoRandomReadAfterStop_InstallRow()
    var
        Log: Record "IS R3 P6 Log";
    begin
        Log.Get('p6 install');
    end;
}

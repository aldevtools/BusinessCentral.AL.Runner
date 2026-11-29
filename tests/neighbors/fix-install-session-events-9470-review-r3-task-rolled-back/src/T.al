codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // The stopped subscriber's task went with the stop's rollback: nothing is left, main's answer.
    [Test]
    procedure PartnerDependency_TaskRolledBackWithStop_InstallRow()
    var
        Log: Record "IS R3 P11 Log";
    begin
        Log.Get('p11 install');
    end;
}

// App under test without install code: it only reads what the install session of its dependency N left.
codeunit 52980 "IS NI Tests"
{
    Subtype = Test;

    [Test]
    procedure PartnerDependency_NoInstallCodeUnderTest_OwnSubscriberBeforeInstall()
    var
        Log: Record "IS NI Log";
        Seq: Text;
    begin
        Log.SetCurrentKey(Id);
        if Log.FindSet() then
            repeat
                Seq += Log.Kind + ';';
            until Log.Next() = 0;
        if Seq <> 'open;install;' then
            Error('Sequence: %1', Seq);
    end;
}

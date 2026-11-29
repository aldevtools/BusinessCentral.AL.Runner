codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P7's install code reseeds before it draws after the same stop: main's answer.
    [Test]
    procedure PartnerDependency_ReseedAfterStop_InstallRow()
    var
        Log: Record "IS R3 P7 Log";
    begin
        Log.FindFirst();
        if CopyStr(Log.K, 1, 3) <> 'p7 ' then
            Error('got %1', Log.K);
    end;
}

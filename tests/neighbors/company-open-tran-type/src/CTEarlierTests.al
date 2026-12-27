codeunit 50232 "CT Earlier Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    // Read in a later codeunit: no started session here.
    [Test]
    procedure Writes_A_Row_A_Later_Codeunit_Reads()
    var
        T_earlier_row: Record "CT earlier-row";
    begin
        T_earlier_row.Id := 1;
        T_earlier_row.Insert();
        Commit();
    end;

    [Test]
    procedure Writes_A_Row_And_Reads_It_Before_A_Later_Codeunit()
    var
        T_earlier_read: Record "CT earlier-read";
    begin
        T_earlier_read.Id := 1;
        T_earlier_read.Insert();
        Commit();
        Check('raised', Start('earlier-read'));
    end;

    local procedure Start(What: Text[30]): Text
    var
        Id: Integer;
        Ran: Boolean;
    begin
        Arm(What);
        Ran := StartSession(Id, Codeunit::"CT Started");
        exit(Done(Ran));
    end;

    local procedure Arm(What: Text[30])
    var
        Setup: Record "CT Arm";
    begin
        Setup.DeleteAll();
        Setup.Id := 1;
        Setup.What := What;
        Setup.Insert();
        Commit();
    end;

    local procedure Done(Ran: Boolean): Text
    var
        Setup: Record "CT Arm";
    begin
        Setup.DeleteAll();
        Commit();
        if Ran then
            exit('set');
        exit('raised');
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;
}

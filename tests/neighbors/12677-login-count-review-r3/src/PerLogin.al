/// Values that depend on what tells the logins apart. Served1 to Served4 are the same after any number of other logins;
/// each Refused test reads one that is not and must not end with a value.
codeunit 81302 "LCR Per Login Tests"
{
    Subtype = Test;

    var
        Api: Codeunit "LCR Api";

    [Test]
    procedure Test_Served1_KeyOfThisSession()
    begin
        Expect(Api.Value('S' + Format(SessionId())), 'x');
    end;

    [Test]
    procedure Test_Served2_LastSession()
    begin
        Expect(Api.Value('LastSession'), Format(SessionId()));
    end;

    [Test]
    procedure Test_Served3_FirstGuid()
    var
        Stored: Guid;
    begin
        Evaluate(Stored, Api.Value('FirstGuid'));
        if IsNullGuid(Stored) then
            Error('null');
    end;

    [Test]
    procedure Test_Served4_Gui()
    begin
        Expect(Api.Value('Gui'), 'yes');
    end;

    [Test]
    procedure Test_Served5_LastTime()
    var
        Stored: DateTime;
    begin
        // The time of the test session's own login.
        Evaluate(Stored, Api.Value('LastTime'), 9);
        if (Stored > CurrentDateTime()) or (CurrentDateTime() - Stored > 60000) then
            Error('LastTime %1, now %2', Stored, CurrentDateTime());
    end;

    [Test]
    procedure Test_Refused1_CountPerSession()
    begin
        // The number of logins, one for each session.
        Error('Sessions %1', Api.Value('Sessions'));
    end;

    [Test]
    procedure Test_Refused2_FirstSession()
    begin
        Error('FirstSession %1', Api.Value('FirstSession'));
    end;

    [Test]
    procedure Test_Refused3_FirstTime()
    begin
        Error('FirstTime %1', Api.Value('FirstTime'));
    end;

    [Test]
    procedure Test_Refused4_CountPerDay()
    begin
        Error('Days %1', Api.Value('Days'));
    end;

    [Test]
    procedure Test_Refused5_CountInARow()
    begin
        Error('Rows %1', Api.Value('Rows'));
    end;

    [Test]
    procedure Test_Refused6_WithoutClient()
    begin
        Error('NoGui %1', Api.Value('NoGui'));
    end;

    [Test]
    procedure Test_Refused7_FirstStamp()
    begin
        // SystemCreatedAt of a row the first login inserted.
        Error('FirstStamp %1', Api.Value('FirstStamp'));
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}

codeunit 78810 "PE Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeItsStartSession()
    var
        R: Record "PE Partial Row";
        Id: Integer;
    begin
        R.K := 'P';
        R.Insert();
        Commit();
        if R.Count() > 0 then
            Error('boom');
        StartSession(Id, Codeunit::"PE Quiet Session");
    end;
}

codeunit 78820 "PE Event Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfWhatTheDatabaseEventOfTheOpenWrites()
    var
        R: Record "PE Event Row";
    begin
        if R.IsEmpty() then;
    end;
}

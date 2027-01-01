/// Subscribes the insert the partner app's login does: a login at the publish of that app ran without this.
codeunit 81380 "LCR7 Later Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"LCR7 Later Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SetsAmount(var Rec: Record "LCR7 Later Row")
    begin
        Rec.Amount := 5;
    end;
}

codeunit 81381 "LCR7 Later Tests"
{
    Subtype = Test;

    // The login ran code of this later app. Must not end with a value.
    [Test]
    procedure Test_ReadsWhatALaterAppChanged()
    var
        Login: Codeunit "LCR7 Later Login";
    begin
        Error('RESULT|%1', Login.Stored());
    end;
}

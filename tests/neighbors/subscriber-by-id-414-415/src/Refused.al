// A manual subscriber by object id to a Base Application codeunit is not measured: it refuses while bound.

codeunit 50110 "Nbr Sbi Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, 368, 'OnBeforeSetPurchaser', '', false, false)]
    local procedure Purchaser()
    begin
    end;
}

codeunit 50121 "Nbr Sbi Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ManualByIdBound_Refuses()
    var
        Person: Record "Salesperson/Purchaser";
        Manual: Codeunit "Nbr Sbi Manual";
        FormatDocument: Codeunit "Format Document";
        PersonText: Text[50];
    begin
        BindSubscription(Manual);
        FormatDocument.SetPurchaser(Person, '', PersonText);
    end;
}

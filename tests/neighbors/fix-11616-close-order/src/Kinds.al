// A raising CardPart and a refusing CardPart in the FactBoxes area, each closed by TestPage.Close():
// "LT MXS Close Matrix" (corpus PR 2985), Close_Raise_SA (host 2) and Close_V (host 12).
page 78741 "NPC Part F"
{
    PageType = CardPart;
    SourceTable = "NPC Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }
}

page 78742 "NPC Card Part F"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout { area(Content) { part(F; "NPC Part F") { ApplicationArea = All; } } }
}

page 78743 "NPC Card Box E"
{
    PageType = Card;
    SourceTable = "NPC Row";
    layout
    {
        area(Content) { part(A; "NPC Part A") { ApplicationArea = All; } }
        area(FactBoxes) { part(E; "NPC Part E") { ApplicationArea = All; } }
    }
}

codeunit 78744 "NPC Subscriber F"
{
    [EventSubscriber(ObjectType::Page, Page::"NPC Part F", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryF(var Rec: Record "NPC Row"; var AllowClose: Boolean)
    begin
        Error('from the card part');
    end;
}

codeunit 78745 "NPC Kind Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPC Log";

    [Test]
    procedure CardPartSubscriberRaises_Close()
    var
        P: TestPage "NPC Card Part F";
    begin
        P.OpenEdit();
        asserterror P.Close();
        if GetLastErrorText() <> 'Unhandled UI: Message from the card part' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure CardPartInFactBoxes_SubscriberRefuses_Close()
    var
        P: TestPage "NPC Card Box E";
    begin
        P.OpenEdit();
        Log.Start('E');
        P.Close();
        Log.Check('E.q');
    end;
}

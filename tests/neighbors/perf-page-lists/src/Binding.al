// A part binds a manual subscriber held by a global of its own after 70 hosts closed: the living part stays in the page
// lists, so the binding ends with the page that holds it.
codeunit 78628 "PL Bus"
{
    procedure Ping(): Integer
    var
        Hits: Integer;
    begin
        OnPing(Hits);
        exit(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing(var Hits: Integer)
    begin
    end;
}

codeunit 78629 "PL Listener"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PL Bus", 'OnPing', '', false, false)]
    local procedure Hit(var Hits: Integer)
    begin
        Hits += 1;
    end;
}

page 78627 "PL Bind Part"
{
    PageType = CardPart;
    layout { area(Content) { field(Shown; Shown) { } } }
    actions
    {
        area(Processing)
        {
            action(Bind)
            {
                trigger OnAction()
                begin
                    BindIt();
                end;
            }
        }
    }

    var
        Listener: Codeunit "PL Listener";
        Shown: Integer;

    procedure BindIt()
    begin
        BindSubscription(Listener);
    end;

    procedure Touch()
    begin
    end;
}

page 78628 "PL Bind Host"
{
    PageType = Card;
    layout { area(Content) { part(Sub; "PL Bind Part") { } } }

    procedure Touch()
    begin
        CurrPage.Sub.Page.Touch();
    end;

    procedure BindInPart()
    begin
        CurrPage.Sub.Page.BindIt();
    end;
}

codeunit 78630 "PL Holder"
{
    var
        Host: Page "PL Bind Host";

    procedure Touch()
    begin
        Host.Touch();
        Host.RunModal();
    end;

    procedure BindInPart()
    begin
        Host.BindInPart();
    end;
}

codeunit 78631 "PL Binding Tests"
{
    Subtype = Test;

    var
        Check: Codeunit "PL Check";
        Bus: Codeunit "PL Bus";

    local procedure ManyClosedHosts()
    var
        Host: TestPage "PL Bind Host";
        I: Integer;
    begin
        for I := 1 to 70 do begin
            Host.OpenView();
            Host.Close();
        end;
    end;

    [ModalPageHandler]
    procedure HostHandler(var Host: TestPage "PL Bind Host")
    begin
        Host.OK().Invoke();
    end;

    [Test]
    procedure PartBindsUnderAnOpenTestPage()
    var
        Host: TestPage "PL Bind Host";
    begin
        Host.OpenView();
        ManyClosedHosts();
        Host.Sub.Bind.Invoke();
        Check.Equal('1', Format(Bus.Ping()));
        Host.Close();
        Check.Equal('0', Format(Bus.Ping()));
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure PartBindsUnderAHostVariable()
    var
        Host: Page "PL Bind Host";
    begin
        Host.Touch();
        Host.RunModal();
        ManyClosedHosts();
        Host.BindInPart();
        Check.Equal('1', Format(Bus.Ping()));
        Clear(Host);
        Check.Equal('0', Format(Bus.Ping()));
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure PartBindsUnderAHostInAnArray()
    var
        Hosts: array[2] of Page "PL Bind Host";
    begin
        Hosts[2].Touch();
        Hosts[2].RunModal();
        ManyClosedHosts();
        Hosts[2].BindInPart();
        Check.Equal('1', Format(Bus.Ping()));
        Clear(Hosts);
        Check.Equal('0', Format(Bus.Ping()));
    end;

    [Test]
    [HandlerFunctions('HostHandler')]
    procedure PartBindsUnderAHostHeldByACodeunit()
    var
        Holder: Codeunit "PL Holder";
    begin
        Holder.Touch();
        ManyClosedHosts();
        Holder.BindInPart();
        Check.Equal('1', Format(Bus.Ping()));
        Clear(Holder);
        Check.Equal('0', Format(Bus.Ping()));
    end;
}

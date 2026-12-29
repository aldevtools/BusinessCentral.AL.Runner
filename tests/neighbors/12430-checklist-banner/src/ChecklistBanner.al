using System.Environment.Configuration;

dotnet
{
    assembly("Microsoft.Dynamics.Nav.ClientExtensions")
    {
        type("Microsoft.Dynamics.Nav.Client.Capabilities.Tour"; NbTour) { }
        type("Microsoft.Dynamics.Nav.Client.Capabilities.SpotlightTour"; NbSpotlightTour) { }
    }
}

codeunit 50100 "Neighbors Tour Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Joined(): Text
    begin
        exit(Entries);
    end;
}

page 50101 "Neighbors Tour Page"
{
    PageType = Card;

    var
        [RunOnClient]
        [WithEvents]
        Tour: DotNet NbTour;

    trigger OnOpenPage()
    var
        Log: Codeunit "Neighbors Tour Log";
    begin
        if Tour.IsAvailable() then
            Tour := Tour.Create();
        Log.Add('open');
    end;

    trigger Tour::TourEnded(PageId: Integer; Completed: Boolean; Data: Text)
    begin
    end;

    trigger Tour::SpotlightTourEnded(PageId: Integer; SpotlightTour: DotNet NbSpotlightTour; Completed: Boolean; Data: Text)
    begin
    end;
}

page 50102 "Neighbors Banner Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Banner; "Checklist Banner") { }
        }
    }
}

page 50104 "Neighbors Plain Tour Page"
{
    PageType = Card;

    var
        [RunOnClient]
        Tour: DotNet NbTour;

    trigger OnOpenPage()
    begin
        if Tour.IsAvailable() then
            Error('available');
    end;
}

codeunit 50103 "Neighbors Checklist Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LocalTourIsAvailable()
    var
        [RunOnClient]
        Tour: DotNet NbTour;
    begin
        if Tour.IsAvailable() then
            Error('available');
    end;

    [Test]
    procedure PageWithTourTriggerOpens()
    var
        Log: Codeunit "Neighbors Tour Log";
        TourPage: TestPage "Neighbors Tour Page";
    begin
        TourPage.OpenView();
        TourPage.Close();
        if not Log.Joined().Contains('open;') then
            Error('log %1', Log.Joined());
    end;

    [Test]
    procedure HostOfChecklistBannerOpens()
    var
        Host: TestPage "Neighbors Banner Host";
    begin
        Host.OpenView();
        Host.Close();
    end;
}

codeunit 50105 "Neighbors Kept Tour Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        [RunOnClient]
        GlobalTour: DotNet NbTour;

    [Test]
    procedure OtherMemberStaysRefused()
    var
        [RunOnClient]
        Tour: DotNet NbTour;
    begin
        Tour.StartTour(1, 'x');
    end;

    [Test]
    procedure CodeunitGlobalStaysRefused()
    begin
        if GlobalTour.IsAvailable() then
            Error('available');
    end;

    [Test]
    procedure PageGlobalWithoutEventsStaysRefused()
    var
        TourPage: TestPage "Neighbors Plain Tour Page";
    begin
        TourPage.OpenView();
        TourPage.Close();
    end;

    [Test]
    procedure ByVarParameterStaysRefused()
    var
        [RunOnClient]
        Tour: DotNet NbTour;
    begin
        AskByVar(Tour);
    end;

    local procedure AskByVar(var Tour: DotNet NbTour)
    begin
        if Tour.IsAvailable() then
            Error('available');
    end;

    [Test]
    procedure CreateStillRaises()
    var
        [RunOnClient]
        Tour: DotNet NbTour;
    begin
        asserterror Tour := Tour.Create();
    end;

    [Test]
    procedure IsNullOfTour()
    var
        [RunOnClient]
        Tour: DotNet NbTour;
    begin
        if not IsNull(Tour) then
            Error('not null');
    end;
}

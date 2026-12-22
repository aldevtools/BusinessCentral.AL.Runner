// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 51220..51261 (BVM *), declared in ByValueSubscriberObjects.al
// Probe: a record handed by value to an event subscriber; this file holds a record switched to another company with ChangeCompany.
// Measured on: BC 28.5 (standalone); the pull request CI proves 27.5 and 29.0.

codeunit 51250 "BVM Company Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVM Pub";
        Log: Codeunit "BVM Log";
        D: Codeunit "BVM Describe";

    [Test]
    procedure C17_OtherCompany()
    var
        Row: Record "BVM Row";
        Company: Record Company;
        Observer: Codeunit "Probe Observer";
    begin
        Log.Reset();
        if Company.Get('BVM OTHER') then
            Company.Delete();
        Company.Init();
        Company.Name := 'BVM OTHER';
        Company.Insert();
        Commit();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Name := 'HOME';
        Row.Insert();
        Observer.Observe('changed', Format(Row.ChangeCompany('BVM OTHER')));
        Row.DeleteAll();
        Row.Id := 5;
        Row.Name := 'AWAY';
        Row.Insert();
        Row.Id := 6;
        Row.Name := 'AWAY2';
        Row.Insert();
        Row.SetFilter(Name, 'AWAY*');
        Row.FindFirst();
        Pub.RaiseBase(Row, false);
        Observer.Observe('sub', Log.Take('sub'));
        Observer.Observe('reads', Log.Take('reads'));
        Observer.Observe('caller', D.State(Row));
        Row.Reset();
        Row.ChangeCompany('BVM OTHER');
        Row.SetFilter(Name, 'AWAY*');
        Row.FindFirst();
        Pub.RaiseBase(Row, true);
        Observer.Observe('var sub', Log.Take('sub'));
        Observer.Observe('var reads', Log.Take('reads'));
        Observer.Observe('var caller', D.State(Row));
        Row.Reset();
        Row.DeleteAll();
        Company.Delete();
        Commit();
        Observer.Expect('changed', 'Yes');
        Observer.Expect('sub', 'temp=No co=session loaded=YesYes iso=Default row=5/AWAY/Open/0 grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) n=1 mark=No mo=No marked=0 total=0');
        Observer.Expect('reads', 'next=0:5 find=No:5 first=Yes:1 get3=No total=0 loaded=Yes calc=0 copied={Status: Open}');
        Observer.Expect('caller', 'temp=No co=other loaded=YesYes iso=Default row=5/AWAY/Open/0 g0={Name: AWAY*} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Name=FILTER(AWAY*)) n=2 mark=No mo=No marked=0 total=0');
        Observer.Expect('var sub', 'temp=No co=other loaded=YesYes iso=Default row=5/AWAY/Open/0 g0={Name: AWAY*} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Name=FILTER(AWAY*)) n=2 mark=No mo=No marked=0 total=0');
        Observer.Expect('var reads', 'next=1:6 find=Yes:6 first=Yes:5 get3=No total=0 loaded=Yes calc=0 copied={Name: AWAY*, Status: Open}');
        Observer.Expect('var caller', 'temp=No co=other loaded=YesYes iso=Default row=5/SUB/Open/0 g0={Name: AWAY*, Status: Open} grp=0 key=Id asc=Yes view=VERSION(1) SORTING(Id) WHERE(Name=FILTER(AWAY*),Status=FILTER(Open)) n=2 mark=Yes mo=No marked=1 total=0');
        Observer.Verify();
    end;

}

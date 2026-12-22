// An app with platform and application floors and no dependencies list, subscribed to an event of an app it sees only
// through the implied dependencies (stand-ins in deps/). On the corpus path the order of the event's subscribers rests on
// the implied dependency where it differs without it (al-vm app_graph.rs; Rust tests in
// crates/al-vm/tests/language/implied_dependency_order.rs). al-runner takes no implied id: main and head agree.
codeunit 50281 "NB Floor Order Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Order Pub", 'OnOrder', '', false, false)]
    local procedure H()
    var
        L: Codeunit "NB Order Log";
    begin
        L.Add('Floor');
    end;
}

codeunit 50282 "NB Floor Order Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscribersAcrossImpliedDependency_BaseAppFirst()
    var
        Pub: Codeunit "NB Order Pub";
    begin
        if Pub.Raise() <> 'Base;Floor;' then
            Error('order %1', Pub.Raise());
    end;

    [Test]
    procedure ModuleInfoDependencies_OfTheFloorApp()
    var
        Info: ModuleInfo;
        Dep: ModuleDependencyInfo;
        Ids: Text;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        foreach Dep in Info.Dependencies() do
            Ids += Format(Dep.Id) + ';';
        if StrPos(Ids, 'C1335042') = 0 then
            Error('dependencies %1', Ids);
    end;
}

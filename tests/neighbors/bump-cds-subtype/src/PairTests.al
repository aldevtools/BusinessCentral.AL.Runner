// One test loads the row, a later one reads it: the mark goes with the value, not with the test that loaded it. A codeunit of
// its own with the lower id, so the tests that only read the caption run before any step that main refuses.
codeunit 50919 "NCS Pair Tests"
{
    Subtype = Test;

    var
        Shared: Record AllObjWithCaption;
        Keeper: Codeunit "NCS Keeper";

    local procedure GetCds(var Obj: Record AllObjWithCaption)
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NCS Cds Thing");
    end;

    local procedure IsCrm(Subtype: Text)
    begin
        if Subtype <> 'CRM' then
            Error('subtype %1', Subtype);
    end;

    [Test]
    procedure Pair1_LoadsGlobal()
    begin
        GetCds(Shared);
        Keeper.Load();
        if Shared."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Shared."Object Caption");
    end;

    [Test]
    procedure Pair2_ReadsGlobalCaption()
    begin
        if Shared."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Shared."Object Caption");
    end;

    [Test]
    procedure Pair3_ReadsKeeperCaption()
    begin
        if Keeper.ObjCaption() <> 'NCS Cds Caption' then
            Error('caption %1', Keeper.ObjCaption());
    end;

    [Test]
    procedure Pair4_ReadsGlobalSubtype()
    begin
        IsCrm(Shared."Object Subtype");
    end;

    [Test]
    procedure Pair5_ReadsKeeperSubtype()
    begin
        IsCrm(Keeper.Subtype());
    end;
}

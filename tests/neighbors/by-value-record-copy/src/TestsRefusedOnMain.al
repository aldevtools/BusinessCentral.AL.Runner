/// The tests the main binary refused (`not run`) when the app was written. They stand in a codeunit of their own, after
/// "BVC Tests", so that a refusal on main does not flag the tests that follow it (`ran-after-refused-step`). The callers and
/// callees are those of "BVC Tests": each test calls its helper there.
codeunit 50121 "BVC Refused On Main Tests"
{
    Subtype = Test;

    var
        Tests: Codeunit "BVC Tests";

    [Test]
    procedure Callers_FilterGroup4()
    begin
        Tests.RunCallers('Callers_FilterGroup4', 12);
    end;

    [Test]
    procedure Callers_FiltersGroup0And2()
    begin
        Tests.RunCallers('Callers_FiltersGroup0And2', 1);
    end;

    [Test]
    procedure Callers_KeyDescending()
    begin
        Tests.RunCallers('Callers_KeyDescending', 2);
    end;

    [Test]
    procedure Callers_MarkedOnly()
    begin
        Tests.RunCallers('Callers_MarkedOnly', 3);
    end;

    [Test]
    procedure FilterGroup4_StoredToStored()
    begin
        Tests.RunState('FilterGroup4_StoredToStored', 12, false, false);
    end;

    [Test]
    procedure FiltersGroup0And2_StoredToStored()
    begin
        Tests.RunState('FiltersGroup0And2_StoredToStored', 1, false, false);
    end;

    [Test]
    procedure KeyDescending_StoredToStored()
    begin
        Tests.RunState('KeyDescending_StoredToStored', 2, false, false);
    end;

    [Test]
    procedure MarkedOnly_StoredToStored()
    begin
        Tests.RunState('MarkedOnly_StoredToStored', 3, false, false);
    end;

    [Test]
    procedure UpdLockAndFilter_TemporaryToStored()
    begin
        Tests.RunState('UpdLockAndFilter_TemporaryToStored', 10, true, false);
    end;
}

// Holders that another app gave an equal value (deps/partner/src/Shared.al, deps/partner2/src/Shared.al). Where the other app
// keeps that value too, the holder is changed by it and its test stays not run.
codeunit 60973"PL Shared Tests"
{
    Subtype = Test;

    // The first run serves a List of [Text], so each of these reads "PL Gate" first and is judged by the second run.
    [Test]
    procedure HolderWhoseListAnotherAppKeepsToo()
    var
        Gate: Codeunit "PL Gate";
        Holder: Codeunit "PL Shared List";
    begin
        Expect(Gate.Get(), 'A');
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderGivenAnEqualListNobodyElseKeeps()
    var
        Gate: Codeunit "PL Gate";
        Holder: Codeunit "PL Equal List";
    begin
        Expect(Gate.Get(), 'A');
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseListItsOwnAppKeepsTooAndAnotherAppOnlyReads()
    var
        Gate: Codeunit "PL Gate";
        Holder: Codeunit "PL Own Shared List";
    begin
        Expect(Gate.Get(), 'A');
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseSharedListAnotherAppExchanged()
    var
        Gate: Codeunit "PL Gate";
        Holder: Codeunit "PL Exchanged List";
    begin
        Expect(Gate.Get(), 'A');
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseDictionaryAnotherAppKeepsToo()
    var
        Holder: Codeunit "PL Shared Dictionary";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseJsonObjectAnotherAppKeepsToo()
    var
        Holder: Codeunit "PL Shared Json";
    begin
        Expect(Holder.Get(), '{"K":"A"}');
    end;

    [Test]
    procedure HolderWhoseMemberInstanceAnotherAppKeepsToo()
    var
        Holder: Codeunit "PL Shared Instance";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseInterfaceAnotherAppKeepsToo()
    var
        Holder: Codeunit "PL Shared Interface";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderWhoseTemporaryTableAnotherAppKeepsToo()
    var
        Holder: Codeunit "PL Shared Temp Table";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderEightDeepAnotherAppOnlyReads()
    var
        Holder: Codeunit "PL Eight Deep Read";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderEightDeepAnotherAppChanged()
    var
        Holder: Codeunit "PL Eight Deep Changed";
    begin
        Expect(Holder.Get(), 'B');
    end;

    [Test]
    procedure HolderNineDeepAnotherAppOnlyReads()
    var
        Holder: Codeunit "PL Nine Deep Read";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderNineDeepAnotherAppChanged()
    var
        Holder: Codeunit "PL Nine Deep Changed";
    begin
        Expect(Holder.Get(), 'B');
    end;

    [Test]
    procedure HolderSevenDeepAnotherAppOnlyReads()
    var
        Holder: Codeunit "PL Seven Deep Read";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderInACycleOfTwoAnotherAppOnlyReads()
    var
        Holder: Codeunit "PL Ring One";
    begin
        Expect(Holder.Get(), 'A');
    end;

    [Test]
    procedure HolderNineDeepTheSetupAsksChange()
    var
        Holder: Codeunit "PL Deep Counter";
    begin
        // One bump for the ask of 2000000073 and one for the ask of 154.
        if Holder.Get() <> 2 then
            Error('count %1', Holder.Get());
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('from %1', Actual);
    end;
}

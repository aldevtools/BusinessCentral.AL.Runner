codeunit 60974 "PL Table Tests"
{
    Subtype = Test;

    // With the Base Application, BC gives 'ask'. This program has none, and the runner keeps the test not run.
    [Test]
    procedure HolderAnAskForABaseApplicationTableFills()
    var
        Holder: Codeunit "PL Base Table Fill";
    begin
        Expect(Holder.Get(), 'ask');
    end;

    [Test]
    procedure HolderAnAskForATableTheShortListAsksFills()
    var
        Holder: Codeunit "PL Short List Fill";
    begin
        Expect(Holder.Get(), 'ask');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;
}

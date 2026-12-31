codeunit 60974 "PL Table Tests"
{
    Subtype = Test;

    // BC asks for table 9150 only with the Base Application, which this program does not have.
    [Test]
    procedure HolderAnAskForABaseApplicationTableFills()
    var
        Holder: Codeunit "PL Base Table Fill";
    begin
        Expect(Holder.Get(), 'login');
    end;

    [Test]
    procedure HolderAnAskForATableTheShortListAsksFills()
    var
        Holder: Codeunit "PL Short List Fill";
    begin
        Expect(Holder.Get(), 'ask');
    end;

    [Test]
    procedure HolderTheAskForTheUserTableFills()
    var
        Holder: Codeunit "PL User Table Fill";
    begin
        Expect(Holder.Get(), 'ask');
    end;

    // The stand-in for Microsoft's login code also writes its own table 154.
    [Test]
    procedure TablesAskedBeforeTheLogin()
    var
        Holder: Codeunit "PL Ask Log";
    begin
        Expect(Holder.Get(), 'asked 2000000073 9008 154 ');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;
}

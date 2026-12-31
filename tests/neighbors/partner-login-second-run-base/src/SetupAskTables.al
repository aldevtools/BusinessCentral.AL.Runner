codeunit 60974 "PL Table Tests"
{
    Subtype = Test;

    [Test]
    procedure HolderAnAskForABaseApplicationTableFills()
    var
        Holder: Codeunit "PL Base Table Fill";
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

    [Test]
    procedure HolderTheAskForTheJobQueueEntryTableFills()
    var
        Holder: Codeunit "PL Job Queue Table Fill";
    begin
        Expect(Holder.Get(), 'ask');
    end;

    [Test]
    procedure TablesAskedBeforeTheLogin()
    var
        Holder: Codeunit "PL Ask Log";
    begin
        Expect(Holder.Get(), 'asked 2000000073 9008 9150 9152 9151 9153 472 2000000175 2000000184 2000000185 1990 3712 1997 1991 1992 1996 ');
    end;

    [Test]
    procedure TablesAskedBesideLibraryAssert()
    var
        Assert: Codeunit "Library Assert";
        Holder: Codeunit "PL Ask Log";
    begin
        Assert.AreEqual('asked 2000000073 9008 9150 9152 9151 9153 472 2000000175 2000000184 2000000185 1990 3712 1997 1991 1992 1996 ', Holder.Get(), '');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;
}

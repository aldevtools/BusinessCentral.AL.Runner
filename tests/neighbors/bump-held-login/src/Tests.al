// The hub runs the codeunits in id order in one session. The first one holds the login.
codeunit 52810 "NB A Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Holder_LoginLeftItsValue()
    var
        Memo: Codeunit "NB Login Memo";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('7', Format(Memo.Get()), 'value the login set');
    end;
}

codeunit 52811 "NB B Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Disabled_UnchangedLoginRows()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Row.Count()), 'login rows');
    end;

    [Test]
    procedure Disabled_SingleTheLoginSet()
    var
        Memo: Codeunit "NB Login Memo";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('7', Format(Memo.Get()), 'value the login set');
    end;

    [Test]
    procedure Disabled_SingleTheSetupAsksChanged()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Login Row")), 'asks for the login table');
    end;

    [Test]
    procedure Disabled_BindingTheLoginMade()
    var
        Publisher: Codeunit "NB Publisher";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('5', Format(Publisher.Ask()), 'bound subscriber');
    end;
}

codeunit 52812 "NB C Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Codeunit_UnchangedLoginRows()
    var
        Row: Record "NB Login Row";
        Once: Record "NB Once Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Row.Count()), 'login rows');
        Assert.Equal('1', Format(Once.Count()), 'once rows');
    end;

    [Test]
    procedure Codeunit_SingleTheLoginSet()
    var
        Memo: Codeunit "NB Login Memo";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('7', Format(Memo.Get()), 'value the login set');
    end;

    [Test]
    procedure Codeunit_SingleTheSetupAsksChanged()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Login Row")), 'asks for the login table');
    end;

    [Test]
    procedure Codeunit_SetupTheLoginAskedIsNotAskedAgain()
    var
        Once: Record "NB Once Row";
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Once."No." := 2;
        Once.Insert();
        Assert.Equal('1', Format(Asks.Count(Database::"NB Once Row")), 'asks for the once table');
    end;

    [Test]
    procedure Codeunit_AutoIncrementAfterTheLogin()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Row."Entry No." := 0;
        Row.Insert();
        Assert.Equal('2', Format(Row."Entry No."), 'next entry');
    end;

    [Test]
    procedure Codeunit_BindingTheLoginMade()
    var
        Publisher: Codeunit "NB Publisher";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('5', Format(Publisher.Ask()), 'bound subscriber');
    end;
}

// Changes both login tables and commits them.
codeunit 52813 "NB D Modifies"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Modifies_TheLoginRows()
    var
        Row: Record "NB Login Row";
        Once: Record "NB Once Row";
    begin
        Row.FindFirst();
        Row.Note := 'changed';
        Row.Modify();
        Once.Get(1);
        Once.Note := 'changed';
        Once.Modify();
        Commit();
    end;
}

codeunit 52814 "NB E Codeunit After Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Changed_LoginWouldAddARow()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Row.FindFirst();
        Assert.Equal('changed', Row.Note, 'note');
    end;

    [Test]
    procedure Changed_LoginWouldLeaveTheRows()
    var
        Once: Record "NB Once Row";
        Assert: Codeunit "NB Assert";
    begin
        Once.Get(1);
        Assert.Equal('changed', Once.Note, 'note');
    end;

    [Test]
    procedure Changed_ATestThatReadsNoLoginState()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(1), 'one');
    end;
}

codeunit 52815 "NB F Disabled After Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure DisabledChanged_LoginWouldAddARow()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Row.FindFirst();
        Assert.Equal('changed', Row.Note, 'note');
    end;
}

codeunit 52816 "NB G Deletes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Deletes_AllLoginRows()
    var
        Row: Record "NB Login Row";
    begin
        Row.DeleteAll();
        Commit();
    end;
}

codeunit 52817 "NB H Codeunit After Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Deleted_CodeunitIsolation()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('0', Format(Row.Count()), 'login rows');
    end;
}

codeunit 52818 "NB I Disabled After Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Deleted_DisabledIsolation()
    var
        Row: Record "NB Login Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('0', Format(Row.Count()), 'login rows');
    end;
}

codeunit 52819 "NB J Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure Function_SingleTheLoginSet()
    var
        Memo: Codeunit "NB Login Memo";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('7', Format(Memo.Get()), 'value the login set');
    end;
}

// A Disabled codeunit whose code names nothing the login set: main and the head both mark its test.
codeunit 52820 "NB K No Login State"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NamesNoLoginState()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(1), 'one');
    end;
}

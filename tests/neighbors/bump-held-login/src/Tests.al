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

    [Test]
    procedure Modifies_InsertsARow()
    var
        Added: Record "NB Added Row";
    begin
        Added.Insert();
        Commit();
    end;

    [Test]
    procedure Modifies_DeletesOneOfTwoRows()
    var
        Pair: Record "NB Pair Row";
    begin
        Pair.FindLast();
        Pair.Delete();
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

    [Test]
    procedure Changed_InsertedRow()
    var
        Added: Record "NB Added Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('2', Format(Added.Count()), 'added rows');
    end;

    [Test]
    procedure Changed_OneOfTwoRowsDeleted()
    var
        Pair: Record "NB Pair Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Pair.Count()), 'pair rows');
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

    [Test]
    procedure DisabledChanged_InsertedRow()
    var
        Added: Record "NB Added Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('2', Format(Added.Count()), 'added rows');
    end;

    [Test]
    procedure DisabledChanged_OneOfTwoRowsDeleted()
    var
        Pair: Record "NB Pair Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Pair.Count()), 'pair rows');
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

// The first test keeps what it read of a changed login table, the second one reads only what was kept.
codeunit 52821 "NB L Global"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    var
        Rows: Integer;

    [Test]
    procedure Global_T1_Keeps()
    var
        Added: Record "NB Added Row";
    begin
        Rows := Added.Count();
    end;

    [Test]
    procedure Global_T2_Reads()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('2', Format(Rows), 'rows the first test counted');
    end;
}

codeunit 52828 "NB S Global Instance"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    var
        Keeper: Codeunit "NB Keeper";

    [Test]
    procedure Instance_T1_Keeps()
    var
        Added: Record "NB Added Row";
    begin
        Keeper.Set(Added.Count());
    end;

    [Test]
    procedure Instance_T2_Reads()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('2', Format(Keeper.Get()), 'rows the first test counted');
    end;
}

codeunit 52822 "NB M Single"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Single_T1_Keeps()
    var
        Added: Record "NB Added Row";
        Handed: Codeunit "NB Handed On";
    begin
        Handed.Set(Added.Count());
    end;

    [Test]
    procedure Single_T2_Reads()
    var
        Handed: Codeunit "NB Handed On";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('2', Format(Handed.Get()), 'rows the first test counted');
    end;
}

codeunit 52823 "NB N Second Table"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Table_T1_Keeps()
    var
        Added: Record "NB Added Row";
        Other: Record "NB Other Row";
    begin
        Other."No." := Added.Count();
        Other.Insert();
    end;

    [Test]
    procedure Table_T2_Reads()
    var
        Other: Record "NB Other Row";
        Assert: Codeunit "NB Assert";
    begin
        Other.FindFirst();
        Assert.Equal('2', Format(Other."No."), 'rows the first test counted');
    end;
}

// The first test keeps nothing: no value can reach the second one. A call on a global codeunit without state stores none.
codeunit 52824 "NB O Nothing Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    var
        Assert: Codeunit "NB Assert";

    [Test]
    procedure Nothing_T1_ReadsAChangedTable()
    var
        Added: Record "NB Added Row";
    begin
        Assert.Equal('2', Format(Added.Count()), 'added rows');
    end;

    [Test]
    procedure Nothing_T2_ReadsNoLoginState()
    begin
        Assert.Equal('1', Format(1), 'one');
    end;
}

// Changes the data a setup answer depends on, and asks for the setup of a table the login did not ask for.
codeunit 52825 "NB P Setup Data"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetupData_SwitchesOn()
    var
        Switch: Record "NB Switch";
    begin
        Switch.Code := 'ON';
        Switch.Insert();
        Commit();
    end;

    [Test]
    procedure SetupData_AsksForAnotherTable()
    var
        Other: Record "NB Other Row";
    begin
        Other."No." := 1;
        Other.Insert(true);
        Other.Delete();
        Commit();
    end;
}

codeunit 52826 "NB Q Setup Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Setup_AnswerDependsOnChangedData()
    var
        Row: Record "NB Login Row";
        Note: Record "NB Once Row";
        Assert: Codeunit "NB Assert";
    begin
        Row.Insert(true);
        Assert.Equal('No', Format(Note.Get(99)), 'OnDatabaseInsert ran');
    end;

    [Test]
    procedure Setup_CountOfAnEarlierAsk()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;

    [Test]
    procedure Setup_AskedAgainInALaterCodeunit()
    var
        Other: Record "NB Other Row";
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Other."No." := 2;
        Other.Insert(true);
        // Business Central asks a table's setup once per session: main and the head ask again and answer 2.
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;
}

codeunit 52827 "NB R Setup Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetupDisabled_AnswerDependsOnChangedData()
    var
        Row: Record "NB Login Row";
        Note: Record "NB Once Row";
        Assert: Codeunit "NB Assert";
    begin
        Row.Insert(true);
        Assert.Equal('No', Format(Note.Get(99)), 'OnDatabaseInsert ran');
    end;

    [Test]
    procedure SetupDisabled_CountOfAnEarlierAsk()
    var
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;

    [Test]
    procedure SetupDisabled_AskedAgainInALaterCodeunit()
    var
        Other: Record "NB Other Row";
        Asks: Codeunit "NB Ask Counter";
        Assert: Codeunit "NB Assert";
    begin
        Other."No." := 2;
        Other.Insert(true);
        // Business Central asks a table's setup once per session: main and the head ask again and answer 2.
        Assert.Equal('1', Format(Asks.Count(Database::"NB Other Row")), 'asks for the other table');
    end;
}

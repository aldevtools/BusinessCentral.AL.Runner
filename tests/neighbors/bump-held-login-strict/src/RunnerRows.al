// Runner 130450 codeunits after the held hub login: OnRun changes rows the login of their session wrote, the codeunit after
// it reads them. Each pair changes them another way: the first deletes and renames, the second modifies.

codeunit 52830 "NB S Rows Delete Rename"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "NB Session Row";
    begin
        Row.SetRange("Session Id", SessionId());
        Row.SetRange(Kind, 'DELETE');
        Row.DeleteAll();
        Row.SetRange(Kind, 'RENAME');
        Row.FindFirst();
        Row.Rename(Row."Entry No.", 'MOVED');
    end;

    [Test]
    procedure Rows_ItsOwnTestSeesDeleteAndRename()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('MODIFY LOGIN;MOVED LOGIN;', Reader.List(), 'login rows in the test of the codeunit that changed them');
    end;
}

codeunit 52831 "NB T Rows After Delete"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure Rows_AfterDeleteAndRename()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('DELETE LOGIN;MODIFY LOGIN;RENAME LOGIN;', Reader.List(), 'login rows after a codeunit deleted and renamed them in OnRun');
    end;
}

codeunit 52832 "NB U Rows Modify"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "NB Session Row";
    begin
        Row.SetRange("Session Id", SessionId());
        Row.SetRange(Kind, 'MODIFY');
        Row.FindFirst();
        Row.Note := 'ONRUN';
        Row.Modify();
    end;

    [Test]
    procedure Rows_ItsOwnTestSeesTheModify()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('DELETE LOGIN;MODIFY ONRUN;RENAME LOGIN;', Reader.List(), 'login rows in the test of the codeunit that modified one');
    end;
}

codeunit 52833 "NB V Rows After Modify"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure Rows_AfterModify()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('DELETE LOGIN;MODIFY LOGIN;RENAME LOGIN;', Reader.List(), 'login rows after a codeunit modified one in OnRun');
    end;

    // A test that reads no login table: it carries no mark of the change.
    [Test]
    procedure Rows_AfterModify_NoLoginTable()
    var
        Other: Record "NB Other Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('0', Format(Other.Count()), 'rows of a table no login wrote');
    end;
}

// OnRun changes a login row and inserts a row of a table no login wrote: the codeunit after it reads neither change.
codeunit 52834 "NB W Rows Mixed"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "NB Session Row";
        Other: Record "NB Other Row";
    begin
        Row.SetRange("Session Id", SessionId());
        Row.SetRange(Kind, 'MODIFY');
        Row.FindFirst();
        Row.Note := 'MIXED';
        Row.Modify();
        Other."No." := 52834;
        Other.Insert();
    end;

    [Test]
    procedure Rows_ItsOwnTestSeesBoth()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('DELETE LOGIN;MODIFY MIXED;RENAME LOGIN;', Reader.List(), 'login rows in the test of the codeunit that changed two tables');
    end;
}

codeunit 52835 "NB X Rows After Mixed"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure Rows_AfterMixed()
    var
        Assert: Codeunit "NB Assert";
        Reader: Codeunit "NB Session Rows";
    begin
        Assert.Equal('DELETE LOGIN;MODIFY LOGIN;RENAME LOGIN;', Reader.List(), 'login rows after a codeunit changed two tables in OnRun');
    end;

    [Test]
    procedure Rows_AfterMixed_OtherTable()
    var
        Other: Record "NB Other Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('0', Format(Other.Count()), 'rows of the other table after a codeunit changed two tables in OnRun');
    end;
}

// The rows the login of this session wrote: kind and note.
codeunit 52836 "NB Session Rows"
{
    procedure List() Out: Text
    var
        Row: Record "NB Session Row";
    begin
        Row.SetRange("Session Id", SessionId());
        Row.SetCurrentKey(Kind);
        if Row.FindSet() then
            repeat
                Out += Row.Kind + ' ' + Row.Note + ';';
            until Row.Next() = 0;
    end;
}

// OnRun changes no login table. On BC its row is gone in the codeunit after it, as every row an OnRun wrote there
// (corpus:"LGN RF R After"/RF_ReadAfter_Rows, 'GLOB rows of this session' 0). The runner keeps it (issue 11837): in
// the later codeunits every read of the session's id carries the assumption; a read by OnRun marks each test.
codeunit 52837 "NB Y Rows Kept"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Kept: Record "NB Kept Row";
    begin
        Kept."Session Id" := SessionId();
        Kept.Insert();
    end;

    [Test]
    procedure Kept_ItsOwnTestSeesTheRow()
    var
        Kept: Record "NB Kept Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Kept.Count()), 'rows in the test of the codeunit that added one');
    end;
}

codeunit 52838 "NB Z Rows After Kept"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    // BC gives 0.
    [Test]
    procedure Kept_RowsOfThisSession()
    var
        Kept: Record "NB Kept Row";
        Assert: Codeunit "NB Assert";
    begin
        Kept.SetRange("Session Id", SessionId());
        Assert.Equal('1', Format(Kept.Count()), 'rows of this session after a codeunit added one in OnRun');
    end;

    // Reads the table and not the session's id.
    [Test]
    procedure Kept_AllRows()
    var
        Kept: Record "NB Kept Row";
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('1', Format(Kept.Count()), 'rows after a codeunit added one in OnRun');
    end;

    // Reads the session's id and not the table: marked too, as an earlier test could have read the row for it.
    [Test]
    procedure Kept_SessionIdOnly()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('Yes', Format(SessionId() > 0, 0, '<Text>'), 'the session has an id');
    end;
}

// OnRun reads the session's id, the test reads the table.
codeunit 52839 "NB ZA Rows After Kept OnRun"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    var
        OwnId: Integer;

    trigger OnRun()
    begin
        OwnId := SessionId();
    end;

    // BC gives 0.
    [Test]
    procedure Kept_IdFromOnRun()
    var
        Kept: Record "NB Kept Row";
        Assert: Codeunit "NB Assert";
    begin
        Kept.SetRange("Session Id", OwnId);
        Assert.Equal('1', Format(Kept.Count()), 'rows of the session OnRun read the id of');
    end;
}

// OnRun reads the table, the test reads the session's id.
codeunit 52840 "NB ZB Rows Read In OnRun"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    var
        RowId: Integer;

    trigger OnRun()
    var
        Kept: Record "NB Kept Row";
    begin
        if Kept.FindFirst() then
            RowId := Kept."Session Id";
    end;

    // BC has no row of this session.
    [Test]
    procedure Kept_RowFromOnRun()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('Yes', Format(RowId = SessionId(), 0, '<Text>'), 'the row OnRun read is of this session');
    end;
}

// An earlier test reads the table, the test after it the session's id.
codeunit 52841 "NB ZC Row Read In Earlier Test"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    var
        RowId: Integer;

    // Reads the table and not the session's id.
    [Test]
    procedure Kept_A_ReadsTheRow()
    var
        Kept: Record "NB Kept Row";
        Assert: Codeunit "NB Assert";
    begin
        Kept.FindFirst();
        RowId := Kept."Session Id";
        Assert.Equal('Yes', Format(RowId > 0, 0, '<Text>'), 'the row has a session id');
    end;

    // BC has no row of this session.
    [Test]
    procedure Kept_B_ComparesTheId()
    var
        Assert: Codeunit "NB Assert";
    begin
        Assert.Equal('Yes', Format(RowId = SessionId(), 0, '<Text>'), 'the row the test before read is of this session');
    end;
}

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

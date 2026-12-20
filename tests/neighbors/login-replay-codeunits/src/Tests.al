codeunit 50310 "NR Tests A"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure LoginRanOnceForTheSession()
    var
        Login: Codeunit "NR Login";
        Assert: Codeunit "NR Assert";
    begin
        Assert.Equal('1', Format(Login.RaisedCount()), 'raised');
        Assert.Equal('login 1', Login.StoredText(), 'stored');
    end;

    [Test]
    procedure RowOfATestIsRolledBack()
    var
        Row: Record "NR Row";
        Assert: Codeunit "NR Assert";
    begin
        Row."No." := 1;
        Row.Insert();
        Assert.Equal('1', Format(Row.Count()), 'rows');
    end;
}

// The same isolation as A: the session of this codeunit may take A's login start.
codeunit 50311 "NR Tests B"
{
    Subtype = Test;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure LoginRanOnceForTheSession()
    var
        Login: Codeunit "NR Login";
        Assert: Codeunit "NR Assert";
    begin
        Assert.Equal('1', Format(Login.RaisedCount()), 'raised');
        Assert.Equal('login 1', Login.StoredText(), 'stored');
    end;

    [Test]
    procedure NoRowOfAnEarlierCodeunit()
    var
        Row: Record "NR Row";
        Assert: Codeunit "NR Assert";
    begin
        Assert.Equal('0', Format(Row.Count()), 'rows');
    end;
}

// Another isolation: another key, so never served from A's or B's start.
codeunit 50312 "NR Tests C"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure LoginRanOnceForTheSession()
    var
        Login: Codeunit "NR Login";
        Assert: Codeunit "NR Assert";
    begin
        Assert.Equal('1', Format(Login.RaisedCount()), 'raised');
        Assert.Equal('login 1', Login.StoredText(), 'stored');
    end;
}

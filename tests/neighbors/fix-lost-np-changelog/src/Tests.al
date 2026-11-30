// The tests of the change log neighbor (al-runner issue 9699): appends to a table the partner login wrote run; every other
// access of such a table keeps main's refusal.
codeunit 61820 "NC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61821 "NC Tests"
{
    Subtype = Test;

    [Test]
    procedure AppendsByRecord()
    var
        L: Record "NC Log";
    begin
        L.Note := 'a';
        L.Insert();
    end;

    [Test]
    procedure AppendsWithTriggers()
    var
        L: Record "NC Log";
    begin
        L.Note := 'b';
        L.Insert(true);
    end;

    [Test]
    procedure AppendsByRecordRef()
    var
        R: RecordRef;
    begin
        R.Open(Database::"NC Log");
        R.Insert();
    end;

    [Test]
    procedure AppendsTwice()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        Clear(L);
        L.Insert();
    end;

    [Test]
    procedure AppendsFromAnInsertEvent()
    var
        W: Record "NC Watched";
    begin
        W.K := 'W';
        W.Insert();
    end;

    [Test]
    procedure AppendsThenCounts()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if L.Count() = 0 then
            Error('no rows');
    end;

    [Test]
    procedure AppendsThenGets()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Get(L."Entry No.");
    end;

    [Test]
    procedure AppendsThenModifies()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.Note := 'm';
        L.Modify();
    end;

    [Test]
    procedure InsertsAnExplicitKey()
    var
        L: Record "NC Log";
    begin
        L."Entry No." := 1000;
        L.Insert();
    end;

    [Test]
    procedure AppendsWithAUniqueKey()
    var
        U: Record "NC Unique Log";
    begin
        U.Note := 'u';
        U.Insert();
    end;

    [Test]
    procedure InsertsAKeyedRow()
    var
        K: Record "NC Keyed";
    begin
        K.K := 'Z';
        K.Insert();
    end;

    [Test]
    procedure TouchesNoLoginTable()
    begin
    end;
}

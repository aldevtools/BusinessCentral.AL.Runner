// The shapes of review round 7 of al-runner PR 9797 (al-runner issue 9699): an Insert counts as an append only when the
// AutoIncrement field is the whole primary key, as in the pin. A log whose AutoIncrement field is outside the key, or one
// of two key fields, holds a key the test chose: the Insert may meet a row of the login, so it reads the table and keeps
// main's refusal. One codeunit each (a refusal while a test runs marks the later tests of its codeunit).
codeunit 61940 "NC R7 Non-Key Log"
{
    Subtype = Test;

    [Test]
    procedure InsertIntoALogWhoseAutoIncrementIsOutsideTheKey()
    var
        N: Record "NC Non-Key Log";
    begin
        N.K := 'T';
        N.Insert();
    end;
}

codeunit 61941 "NC R7 Pair Log"
{
    Subtype = Test;

    [Test]
    procedure InsertIntoALogWhoseKeyIsACodeAndTheAutoIncrement()
    var
        P: Record "NC Pair Log";
    begin
        P.K := 'LOGIN';
        P.Insert();
    end;
}

codeunit 61942 "NC R7 Whole Key Log"
{
    Subtype = Test;

    [Test]
    procedure InsertIntoALogWhoseKeyIsTheAutoIncrement()
    var
        L: Record "NC Log";
    begin
        L.Note := 'r7';
        L.Insert();
    end;
}

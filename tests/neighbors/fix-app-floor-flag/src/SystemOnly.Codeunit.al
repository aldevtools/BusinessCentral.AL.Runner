// An app with platform and application floors and no dependencies list that uses only System objects and its own
// (the form of corpus app tests/al-language-webservice-probe). On the corpus path its compile never uses an implied
// dependency, so the run carries no application-floor-implies-dependencies flag (al-sema workspace/implied_use.rs).
// deps/application is an empty stand-in for the Application aggregate: without it the runner compiles Microsoft's
// Base Application for the floor, a cold compile cache that needs more than the 3 GB cap of the neighbor check.
codeunit 50281 "NB Floor System Only Tests"
{
    Subtype = Test;

    // Reads a platform virtual table (System), no other app.
    [Test]
    procedure ReadsSystemTableOnly()
    var
        Int: Record Integer;
    begin
        Int.SetRange(Number, 1, 3);
        if Int.Count() <> 3 then
            Error('Count: %1', Int.Count());
    end;

    // Uses its own table only.
    [Test]
    procedure UsesOwnTableOnly()
    var
        Row: Record "NB Floor Own Row";
    begin
        Row.Id := 1;
        Row.Insert();
        if Row.Count() <> 1 then
            Error('Count: %1', Row.Count());
    end;
}

table 50282 "NB Floor Own Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

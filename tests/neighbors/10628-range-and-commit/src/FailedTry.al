// A TryFunction that fails beside the draws, with an error that is no draw: a literal Error (L), an Insert into a temporary record
// and then an Error (J), a Get without a row (M), an error in a procedure its argument calls (Q). All are served
// but Q, refused as on main. Try Error Before: in the test before the draw. Next Try Error: Next alone keeps its own entry.
codeunit 55688 "RC Try Error C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Error C', 'N L R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Error C', 4);
        Calls.TakeNext('Try Error C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Error C', 5);
    end;
}

codeunit 55689 "RC Try Error F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Error F', 'N L R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Error F', 4);
        Calls.TakeNext('Try Error F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Error F', 5);
    end;
}

codeunit 55690 "RC Try Error Commits F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Error Commits F', 'N C L C R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Error Commits F', 4);
        Calls.TakeNext('Try Error Commits F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Error Commits F', 5);
    end;
}

codeunit 55691 "RC Try Argument C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Argument C', 'N Q R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Argument C', 4);
        Calls.TakeNext('Try Argument C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Argument C', 5);
    end;
}

codeunit 55692 "RC Try Insert C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Insert C', 'N J R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Insert C', 4);
        Calls.TakeNext('Try Insert C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Insert C', 5);
    end;
}

codeunit 55693 "RC Try Insert Commits F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Insert Commits F', 'N C J C R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Insert Commits F', 4);
        Calls.TakeNext('Try Insert Commits F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Insert Commits F', 5);
    end;
}

codeunit 55694 "RC Try Get C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Get C', 'N M R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Get C', 4);
        Calls.TakeNext('Try Get C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Get C', 5);
    end;
}

codeunit 55695 "RC Try Get Commits F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Get Commits F', 'N C M C R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Get Commits F', 4);
        Calls.TakeNext('Try Get Commits F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Get Commits F', 5);
    end;
}

codeunit 55696 "RC Try Error Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Fails()
    begin
        Calls.Steps('Try Error Before C', 'L');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Try Error Before C', 'R3');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Error Before C', 3);
    end;
}

codeunit 55697 "RC Next Try Error C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Next Try Error C', 'N L');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Next Try Error C', 1);
    end;
}

// A Commit() under CommitBehavior Error in a used TryFunction (K) in place of the literal Error of Try Error C (pull request 10827,
// review round 2). No cell has a Commit that raises: main's
// refusal. The next test reads the rows and the sequence.
codeunit 55789 "RC Blocked Commit C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Blocked Commit C', 'N K R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if Calls.Rows('Blocked Commit C') <> 0 then
            Error('rows: %1', Calls.Rows('Blocked Commit C'));
        Calls.Expect('Blocked Commit C', 4);
        Calls.TakeNext('Blocked Commit C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Blocked Commit C', 5);
    end;
}

// A Commit() under CommitBehavior Error in a used TryFunction (K) in place of the literal Error of Try Error C (pull request 10827,
// review round 2), with a row written before it and still pending. No cell has a Commit that raises: main's
// refusal. The next test reads the rows and the sequence.
codeunit 55790 "RC Blocked Commit Row C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Blocked Commit Row C', 'N w K R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        if Calls.Rows('Blocked Commit Row C') <> 0 then
            Error('rows: %1', Calls.Rows('Blocked Commit Row C'));
        Calls.Expect('Blocked Commit Row C', 4);
        Calls.TakeNext('Blocked Commit Row C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Blocked Commit Row C', 5);
    end;
}

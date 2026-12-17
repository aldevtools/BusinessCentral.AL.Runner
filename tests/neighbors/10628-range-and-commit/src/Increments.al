// The increment of the sequence (pull request 10827, review round 2): the same seed and a Range(3), with the increments +1 and
// -1, then +10 and -10. The cells of corpus PRs 2260 and 2286 draw from sequences with a positive increment (I10): Step Up and
// Step Up Ten are served, Step Down and Step Down Ten keep main's refusal.

codeunit 55780 "RC Step Up C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Step Up C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Step Up C', 3);
        Calls.TakeNext('Step Up C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Step Up C', 4);
    end;
}

codeunit 55781 "RC Step Down C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Step Down C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Step Down C', -3);
        Calls.TakeNext('Step Down C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Step Down C', -4);
    end;
}

codeunit 55782 "RC Step Up Ten C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Step Up Ten C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Step Up Ten C', 30);
        Calls.TakeNext('Step Up Ten C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Step Up Ten C', 40);
    end;
}

codeunit 55783 "RC Step Down Ten C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Step Down Ten C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Step Down Ten C', -30);
        Calls.TakeNext('Step Down Ten C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Step Down Ten C', -40);
    end;
}

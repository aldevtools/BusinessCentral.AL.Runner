// Refused at the read, as on main: a draw that failed in a trapped procedure or in a failed run; an error trapped inside another
// asserterror, inside a run, inside a TryFunction, in OnRun or under TransactionModel None; a test that fails after its trapped error (A_Draws
// fails on purpose).
codeunit 55750 "RC Zero In Trap C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.StepsTrapped('Zero In Trap C', 'R3 R0');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero In Trap C');
    end;
}

codeunit 55751 "RC Zero In Failed Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunFails('Zero In Failed Run C', 'R3 R0');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero In Failed Run C');
    end;
}

codeunit 55752 "RC Nested Trap C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Nested Trap C', 'R3 n');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Nested Trap C');
    end;
}

codeunit 55753 "RC Trap In Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Trap In Run C', 'R3 C e', true);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Trap In Run C');
    end;
}

codeunit 55754 "RC Trap In Try C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap In Try C', 'R3 y');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Trap In Try C');
    end;
}

codeunit 55755 "RC OnRun Trap C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Trap C', 'e');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Trap C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Trap C');
    end;
}

codeunit 55756 "RC No Transaction Trap C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A0_Before()
    begin
        Calls.Steps('No Transaction Trap C', 'e');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('No Transaction Trap C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('No Transaction Trap C');
    end;
}

codeunit 55757 "RC Trap Then Failed C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Then Failed C', 'R3 W e Z');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Trap Then Failed C');
    end;
}

// Refused at the read, where main serves it: a trap beside other draws than one Range(3) and then one Next. Every cell of corpus PR
// 2342 draws so (review of PR 10949, LOW 1): a Range of 2, two Ranges and a Next, a Next before the Range, two Nexts beside a Range.
codeunit 55795 "RC Trap Range Two C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Range Two C', 'R2 N e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Trap Range Two C', 3);
    end;
}

codeunit 55796 "RC Trap Two Ranges C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Two Ranges C', 'R3 R3 N e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Trap Two Ranges C', 7);
    end;
}

codeunit 55797 "RC Trap Next First C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Next First C', 'N R3 e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Trap Next First C', 4);
    end;
}

codeunit 55798 "RC Trap Two Nexts C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Two Nexts C', 'R3 N N e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Trap Two Nexts C', 5);
    end;
}

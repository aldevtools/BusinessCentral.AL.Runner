// Refused at the read, as on main: a draw that failed in a trapped procedure or in a failed run; an error trapped inside a
// run, inside a TryFunction, in OnRun or under TransactionModel None; a test that fails after its trapped error (A_Draws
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

// Served, where main refuses it: an asserterror inside an asserterror (corpus PR 2346, "LT SQAE N1 C").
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

// Refused, as on main.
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

// Refused at the read, as on main: a step other than a draw or a Commit() beside a draw; a draw that failed; a test before that had such
// a draw; a failed test (A_Draws fails on purpose); another TransactionModel; an OnRun that does more than read.
codeunit 55665 "RC Range Event C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Event C', 'R3 E');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Event C');
    end;
}

// Served, where main refuses it: a report run after the draw (corpus PR 2437, "LT SQBR J4 C").
codeunit 55666 "RC Range Report C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Report C', 'R3 O');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Report C');
    end;
}

// Refused, as on main.
codeunit 55667 "RC Range Import C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Import C', 'R3 I');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Import C');
    end;
}

codeunit 55668 "RC Range Page C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Page C', 'R3 P');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Page C');
    end;
}

codeunit 55669 "RC Range Restart C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Restart C', 'R3 S');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Restart C');
    end;
}

codeunit 55670 "RC Range Insert C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Insert C', 'R3 D');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Insert C');
    end;
}

codeunit 55671 "RC Range Zero C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Zero C', 'R3 X');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Zero C');
    end;
}

codeunit 55674 "RC Zero Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Zero Range C', 'X R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero Range C');
    end;
}

codeunit 55675 "RC Zero Error Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Zero Error Range C', 'A R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero Error Range C');
    end;
}

codeunit 55678 "RC Zero Before Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Zero Before Range C', 'X');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Zero Before Range C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero Before Range C');
    end;
}

codeunit 55679 "RC Zero Error Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Zero Error Before C', 'A');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Zero Error Before C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Zero Error Before C');
    end;
}

codeunit 55680 "RC Failed C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Failed C', 'R3');
        Error('on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Failed C');
    end;
}

codeunit 55681 "RC No Transaction C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Steps('No Transaction C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('No Transaction C');
    end;
}

codeunit 55682 "RC Auto Rollback C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Draws()
    begin
        Calls.Steps('Auto Rollback C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Auto Rollback C');
    end;
}

codeunit 55684 "RC OnRun Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Next C', 'N');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Next C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Next C');
    end;
}

codeunit 55685 "RC OnRun Commit C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Commit C', 'C');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Commit C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Commit C');
    end;
}

codeunit 55686 "RC OnRun Row C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Row C', 'W');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Row C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Row C');
    end;
}

codeunit 55687 "RC OnRun Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Run C', 'G');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Run C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Run C');
    end;
}

// Served, where main refuses it: a test that reads and then fails between the draws and a read (corpus PR 2379, "LT SQBS M1 C").
codeunit 55791 "RC Failed Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Failed Between C', 'R3');
    end;

    [Test]
    procedure B_Fails()
    begin
        if Calls.Read('Failed Between C') = 0 then;
        Error('on purpose');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Between C', 3);
    end;
}

// Refused, as on main: a test between the draws and a read that fails without a read, or after a read and a row. No cell has either.
codeunit 55803 "RC Error Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Error Between C', 'R3');
    end;

    [Test]
    procedure B_Fails()
    begin
        Error('on purpose');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Read('Error Between C');
    end;

    [Test]
    procedure D_Next()
    begin
        Calls.Steps('Error Between C', 'N');
    end;
}

codeunit 55804 "RC Row Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Between C', 'R3');
    end;

    [Test]
    procedure B_Fails()
    var
        Row: Record "RC Row";
    begin
        if Calls.Read('Row Between C') = 0 then;
        Row.Insert(false);
        Error('on purpose');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Read('Row Between C');
    end;

    [Test]
    procedure D_Next()
    begin
        Calls.Steps('Row Between C', 'N');
    end;
}

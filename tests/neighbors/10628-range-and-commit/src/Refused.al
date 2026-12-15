// Refused at the read, as on main: a step other than a draw or a Commit() beside a draw; a draw that failed; a test before that ran
// something or had such a draw; a failed test (A_Draws fails on purpose); another
// TransactionModel; an OnRun that does more than read. Run Between: its first two readers are served, its last is refused.
codeunit 55663 "RC Range Guarded Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Guarded Run C', 'R3 G');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Guarded Run C');
    end;
}

codeunit 55664 "RC Range Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Run C', 'R3 U');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Run C');
    end;
}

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

codeunit 55672 "RC Guarded Run Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Guarded Run Range C', 'G R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Guarded Run Range C');
    end;
}

codeunit 55673 "RC Run Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Run Range F', 'U R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Run Range F');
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

codeunit 55676 "RC Commit Next Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commit Next Run C', 'C N G');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Commit Next Run C');
    end;
}

codeunit 55677 "RC Run Before Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Run Before Range C', 'G');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Run Before Range C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Run Before Range C');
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

codeunit 55683 "RC Run Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Run Between C', 'R3');
    end;

    [Test]
    procedure B_Runs()
    begin
        Calls.Steps('Run Between C', 'G');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Steps('Run Between C', 'R3');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Read('Run Between C');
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

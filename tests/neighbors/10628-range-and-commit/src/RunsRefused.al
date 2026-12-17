// Refused at the read, as on main: a run that failed, in a test before, beside the draw, with the draw inside it, or nested in a run
// that succeeded; a run that opens a page or restarts the sequence; a run in OnRun; a run in a TryFunction; a run under
// TransactionModel None; a run of a codeunit without an OnRun; a codeunit that runs in a session of its own.
codeunit 55717 "RC Failed Run Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.RunFails('Failed Run Before C', 'W C Z');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Failed Run Before C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Failed Run Before C');
    end;
}

codeunit 55718 "RC Range Failed Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Failed Run C', 'R3');
        Calls.RunFails('Range Failed Run C', 'W C Z');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Range Failed Run C');
    end;
}

codeunit 55719 "RC Failed Drawing Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunFails('Failed Drawing Run C', 'R3 C Z');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Failed Drawing Run C');
    end;
}

codeunit 55720 "RC Nested Failed Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Nested Failed Run C', 'R3 C F', true);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Nested Failed Run C');
    end;
}

codeunit 55721 "RC Run Page C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Run Page C', 'R3 P', true);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Run Page C');
    end;
}

codeunit 55722 "RC Run Restart C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Run Restart C', 'R3 S', true);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Run Restart C');
    end;
}

codeunit 55723 "RC OnRun Unguarded C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    trigger OnRun()
    begin
        Calls.Steps('OnRun Unguarded C', 'U');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('OnRun Unguarded C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('OnRun Unguarded C');
    end;
}

codeunit 55724 "RC Run In Try C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Run In Try C', 'R3 Y');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Run In Try C');
    end;
}

codeunit 55725 "RC No Transaction Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A0_Before()
    begin
        Calls.RunSteps('No Transaction Run C', 'W', false);
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('No Transaction Run C', 'R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('No Transaction Run C');
    end;
}

codeunit 55726 "RC Session Start C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Session Start C', 'R3 C B');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('Session Start C');
    end;
}

codeunit 55727 "RC No OnRun C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('No OnRun C', 'R3 H');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('No OnRun C');
    end;
}

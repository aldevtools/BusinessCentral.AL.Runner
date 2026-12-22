// Served: an error trapped directly in the test, by asserterror or by a guarded Codeunit.Run that failed, before the draws, after them,
// between them, around them or in a test before (corpus PR 2342). No cell: Trap Zero Divide (another kind of error) and Failed Inner Run
// (a run that fails inside the failed run); both take the path of the cells.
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Failed Run Before C', 3);
        Calls.TakeNext('Failed Run Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Run Before C', 4);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Failed Run C', 0);
        Calls.TakeNext('Range Failed Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Failed Run C', 1);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Failed Drawing Run C', 3);
        Calls.TakeNext('Failed Drawing Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Drawing Run C', 4);
    end;
}

codeunit 55728 "RC Trap Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Before C', 'W e R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Before C', 4);
        Calls.TakeNext('Trap Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Before C', 5);
    end;
}

codeunit 55729 "RC Trap Before F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Before F', 'W C e R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Before F', 4);
        Calls.TakeNext('Trap Before F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Before F', 5);
    end;
}

codeunit 55730 "RC Trap After C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap After C', 'R3 N W e');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap After C', 4);
        Calls.TakeNext('Trap After C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap After C', 5);
    end;
}

codeunit 55731 "RC Trap After F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap After F', 'R3 N W C e');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap After F', 4);
        Calls.TakeNext('Trap After F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap After F', 5);
    end;
}

codeunit 55732 "RC Trap Between F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Between F', 'R3 W e N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Between F', 4);
        Calls.TakeNext('Trap Between F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Between F', 5);
    end;
}

codeunit 55733 "RC Trap Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Between C', 'R3 W C e N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Between C', 4);
        Calls.TakeNext('Trap Between C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Between C', 5);
    end;
}

codeunit 55734 "RC Trapped Draws C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.StepsTrapped('Trapped Draws C', 'W R3 N Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trapped Draws C', 4);
        Calls.TakeNext('Trapped Draws C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trapped Draws C', 5);
    end;
}

codeunit 55735 "RC Trapped Draws F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.StepsTrapped('Trapped Draws F', 'W R3 N C Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trapped Draws F', 4);
        Calls.TakeNext('Trapped Draws F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trapped Draws F', 5);
    end;
}

codeunit 55736 "RC Trapped Run F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunTrapped('Trapped Run F', 'R3 N W Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trapped Run F', 4);
        Calls.TakeNext('Trapped Run F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trapped Run F', 5);
    end;
}

codeunit 55737 "RC Trapped Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunTrapped('Trapped Run C', 'R3 N W C Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trapped Run C', 4);
        Calls.TakeNext('Trapped Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trapped Run C', 5);
    end;
}

codeunit 55738 "RC Trapped Run First C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunTrapped('Trapped Run First C', 'W Z');
        Calls.RunSteps('Trapped Run First C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trapped Run First C', 4);
        Calls.TakeNext('Trapped Run First C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trapped Run First C', 5);
    end;
}

codeunit 55739 "RC Failed Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Failed Run C', 'W C');
        Calls.RunFails('Failed Run C', 'R3 N W Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Failed Run C', 4);
        Calls.TakeNext('Failed Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Run C', 5);
    end;
}

codeunit 55740 "RC Failed Run F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Failed Run F', 'W C');
        Calls.RunFails('Failed Run F', 'R3 N W C Z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Failed Run F', 4);
        Calls.TakeNext('Failed Run F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Run F', 5);
    end;
}

codeunit 55741 "RC Trap Test Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Trap Test Before C', 'W e');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Test Before C', 'R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Test Before C', 4);
        Calls.TakeNext('Trap Test Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Test Before C', 5);
    end;
}

codeunit 55742 "RC Trap Test Before F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Trap Test Before F', 'W C e');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Test Before F', 'R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Test Before F', 4);
        Calls.TakeNext('Trap Test Before F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Test Before F', 5);
    end;
}

codeunit 55743 "RC Chain Traps C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Chain Traps C', 'R3 C N U W C', true);
        Calls.Expect('Chain Traps C', 4);
        Calls.Steps('Chain Traps C', 'W e');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.RunSteps('Chain Traps C', 'R3 C N U W C', true);
        Calls.Expect('Chain Traps C', 4);
        Calls.Steps('Chain Traps C', 'W e');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.RunSteps('Chain Traps C', 'R3 C N U W C', true);
        Calls.Expect('Chain Traps C', 4);
        Calls.Steps('Chain Traps C', 'W e');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Traps C', 0);
    end;
}

codeunit 55744 "RC Chain Traps F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Chain Traps F', 'R3 C N U W C', false);
        Calls.Expect('Chain Traps F', 4);
        Calls.Steps('Chain Traps F', 'W e');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.RunSteps('Chain Traps F', 'R3 C N U W C', false);
        Calls.Expect('Chain Traps F', 4);
        Calls.Steps('Chain Traps F', 'W e');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.RunSteps('Chain Traps F', 'R3 C N U W C', false);
        Calls.Expect('Chain Traps F', 4);
        Calls.Steps('Chain Traps F', 'W e');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Traps F', 0);
    end;
}

codeunit 55745 "RC Trap TestField C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap TestField C', 'R3 N W t');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap TestField C', 4);
        Calls.TakeNext('Trap TestField C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap TestField C', 5);
    end;
}

codeunit 55746 "RC Trap Get F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Get F', 'R3 N W q');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Get F', 4);
        Calls.TakeNext('Trap Get F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Get F', 5);
    end;
}

codeunit 55747 "RC Trap Zero Divide C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Zero Divide C', 'R3 N W z');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Trap Zero Divide C', 4);
        Calls.TakeNext('Trap Zero Divide C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Zero Divide C', 5);
    end;
}

codeunit 55748 "RC Failed Inner Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunFails('Failed Inner Run C', 'R3 f');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Failed Inner Run C', 3);
        Calls.TakeNext('Failed Inner Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Failed Inner Run C', 4);
    end;
}

codeunit 55749 "RC Trap Between Tests C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Between Tests C', 'R3');
    end;

    [Test]
    procedure B_Traps()
    begin
        Calls.Steps('Trap Between Tests C', 'e');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Steps('Trap Between Tests C', 'R3');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Trap Between Tests C', 3);
    end;
}

// A test between the draws beside a trap and a read that fails (corpus PR 2379, "LT SQBS M4 F"), opens a TestPage (no cell: main's
// answer) or only reads.
codeunit 55792 "RC Trap Failed Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Failed Between C', 'R3 N e');
    end;

    [Test]
    procedure B_Fails()
    begin
        if Calls.Read('Trap Failed Between C') = 0 then;
        Error('on purpose');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Failed Between C', 4);
    end;
}

codeunit 55793 "RC Trap Page Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Page Between C', 'R3 N e');
    end;

    [Test]
    procedure B_Page()
    begin
        Calls.Steps('Trap Page Between C', 'P');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Page Between C', 0);
    end;
}

codeunit 55794 "RC Trap Read Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Read Between C', 'R3 N e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Trap Read Between C', 4);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Read Between C', 4);
    end;
}

// A test between the draws beside a trap and a read that passed, drew nothing on the sequence and only trapped an error or made a
// guarded run that ended well (corpus PR 2379, "LT SQBS M8 F" and "M12 F").
codeunit 55799 "RC Trap Traps Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Traps Between C', 'R3 N e');
    end;

    [Test]
    procedure B_Traps()
    begin
        Calls.Steps('Trap Traps Between C', 'e');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Traps Between C', 0);
    end;
}

codeunit 55800 "RC Trap Runs Between C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Trap Runs Between C', 'R3 N e');
    end;

    [Test]
    procedure B_Runs()
    begin
        Calls.Steps('Trap Runs Between C', 'G');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Trap Runs Between C', 0);
    end;
}

// A trap beside other counts and orders of the draws than one Range(3) and then one Next (corpus PR 2379, "LT SQBS L1 C" to "L4 F"): a
// Range of 2, two Ranges and a Next, a Next before the Range, two Nexts after a Range.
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

// A Commit() before each of two Nexts, then a trapped Error or a guarded run that fails (corpus PR 2437, "LT SQSF X1 C" and "X2 C").
codeunit 55801 "RC Commits Nexts Trap C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commits Nexts Trap C', 'C N C N e');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Commits Nexts Trap C', 2);
    end;
}

codeunit 55802 "RC Commits Nexts Failed Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commits Nexts Failed Run C', 'C N C N F');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Commits Nexts Failed Run C', 2);
    end;
}

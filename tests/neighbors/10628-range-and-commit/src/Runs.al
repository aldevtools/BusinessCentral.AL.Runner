// Served: a Codeunit.Run that ended without an error, guarded or not, beside the draws, in a test before, or with the draws inside it
// (corpus PRs 2260 and 2341). What a run does counts as done by the test. `RunSteps` runs steps inside a run that goes through a
// Codeunit variable.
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Guarded Run C', 3);
        Calls.TakeNext('Range Guarded Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Guarded Run C', 4);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Run C', 3);
        Calls.TakeNext('Range Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Run C', 4);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Guarded Run Range C', 3);
        Calls.TakeNext('Guarded Run Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Guarded Run Range C', 4);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Run Range F', 3);
        Calls.TakeNext('Run Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Run Range F', 4);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Commit Next Run C', 1);
        Calls.TakeNext('Commit Next Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Commit Next Run C', 2);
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
    procedure B_ReadsNext()
    begin
        Calls.Expect('Run Before Range C', 3);
        Calls.TakeNext('Run Before Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Run Before Range C', 4);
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
        Calls.Expect('Run Between C', 3);
    end;
}

codeunit 55703 "RC Row Run Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.RunSteps('Row Run Before C', 'W', true);
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Run Before C', 'C R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Run Before C', 4);
        Calls.TakeNext('Row Run Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Run Before C', 5);
    end;
}

codeunit 55704 "RC Row Run Before F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.RunSteps('Row Run Before F', 'W', false);
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Run Before F', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Run Before F', 1);
        Calls.TakeNext('Row Run Before F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Run Before F', 2);
    end;
}

codeunit 55705 "RC Two Runs Before F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.RunSteps('Two Runs Before F', 'W', true);
        Calls.RunSteps('Two Runs Before F', 'W', false);
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Two Runs Before F', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Two Runs Before F', 1);
        Calls.TakeNext('Two Runs Before F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Two Runs Before F', 2);
    end;
}

codeunit 55706 "RC Chain Row Runs C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Row Runs C', 'C');
        Calls.RunSteps('Chain Row Runs C', 'W', true);
        Calls.Steps('Chain Row Runs C', 'R3 N W C');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Chain Row Runs C', 'C');
        Calls.RunSteps('Chain Row Runs C', 'W', true);
        Calls.Steps('Chain Row Runs C', 'R3 N W C');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Steps('Chain Row Runs C', 'C');
        Calls.RunSteps('Chain Row Runs C', 'W', true);
        Calls.Steps('Chain Row Runs C', 'R3 N W C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Row Runs C', 4);
    end;
}

codeunit 55707 "RC Range Row Run F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Row Run F', 'R3 C N');
        Calls.RunSteps('Range Row Run F', 'W', false);
        Calls.Expect('Range Row Run F', 0);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Row Run F', 0);
        Calls.TakeNext('Range Row Run F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Row Run F', 1);
    end;
}

codeunit 55708 "RC Drawing Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Drawing Run C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Drawing Run C', 4);
        Calls.TakeNext('Drawing Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Drawing Run C', 5);
    end;
}

codeunit 55709 "RC Drawing Run F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Drawing Run F', 'R3 C N U W C', false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Drawing Run F', 4);
        Calls.TakeNext('Drawing Run F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Drawing Run F', 5);
    end;
}

codeunit 55710 "RC Chain Drawing Runs C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Drawing Runs C', 4);
    end;
}

codeunit 55711 "RC Chain Drawing Runs F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs F', 'R3 C N U W C', false);
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs F', 'R3 C N U W C', false);
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.RunSteps('Chain Drawing Runs F', 'R3 C N U W C', false);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Drawing Runs F', 4);
    end;
}

codeunit 55712 "RC Draw Then Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Draw Then Run C', 'N');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.RunSteps('Draw Then Run C', 'R3 C N U W C', false);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Draw Then Run C', 4);
        Calls.TakeNext('Draw Then Run C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Draw Then Run C', 5);
    end;
}

codeunit 55713 "RC Run Then Draw F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Run Then Draw F', 'R3 C N U W C', true);
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Run Then Draw F', 'C R3 N');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Run Then Draw F', 4);
        Calls.TakeNext('Run Then Draw F');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Run Then Draw F', 5);
    end;
}

codeunit 55714 "RC Two Drawing Runs C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Two Drawing Runs C', 'R3 C N U W C', true);
        Calls.RunSteps('Two Drawing Runs C', 'R3 C N U W C', true);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Two Drawing Runs C', 4);
        Calls.TakeNext('Two Drawing Runs C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Two Drawing Runs C', 5);
    end;
}

codeunit 55715 "RC Nested Guarded C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Nested Guarded C', 'R3 C N G W C', true);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Nested Guarded C', 4);
        Calls.TakeNext('Nested Guarded C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Nested Guarded C', 5);
    end;
}

codeunit 55716 "RC Nested Guarded F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.RunSteps('Nested Guarded F', 'R3 C N G W C', false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Nested Guarded F', 4);
        Calls.TakeNext('Nested Guarded F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Nested Guarded F', 5);
    end;
}

// The run takes a record (step g, codeunit "RC Row Run" with TableNo), as the J and P cells of corpus PR 2341 and U1 to U5 of corpus
// PR 2260.
codeunit 55729 "RC Range Record Run C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Record Run C', 'R3 g');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Record Run C', 3);
        Calls.TakeNext('Range Record Run C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Record Run C', 4);
    end;
}

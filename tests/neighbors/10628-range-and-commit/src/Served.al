// Served: a test of draws and Commit() statements in any order, after tests that did nothing else either, and chains of such tests.
// The "Life" codeunits are the first-test shapes R1 (corpus PR 1749) and E1 to E3 (corpus PR 1624): test B keeps main's entry, and
// the tests after it run on runner-function-range-commit.
codeunit 55610 "RC Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range F', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range F', 3);
        Calls.TakeNext('Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range F', 4);
    end;
}

codeunit 55611 "RC Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range C', 3);
        Calls.TakeNext('Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range C', 4);
    end;
}

codeunit 55612 "RC Range One C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range One C', 'R1');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range One C', 1);
        Calls.TakeNext('Range One C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range One C', 2);
    end;
}

codeunit 55613 "RC Range Thousand C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Thousand C', 'R1000');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Thousand C', 1000);
        Calls.TakeNext('Range Thousand C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Thousand C', 1001);
    end;
}

codeunit 55614 "RC Range Commit F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Commit F', 'R3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Commit F', 3);
        Calls.TakeNext('Range Commit F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Commit F', 4);
    end;
}

codeunit 55615 "RC Range Commit C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Commit C', 'R3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Commit C', 3);
        Calls.TakeNext('Range Commit C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Commit C', 4);
    end;
}

codeunit 55616 "RC Commit Range Commit F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commit Range Commit F', 'C R3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Commit Range Commit F', 3);
        Calls.TakeNext('Commit Range Commit F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Commit Range Commit F', 4);
    end;
}

codeunit 55617 "RC Commit Range Commit C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commit Range Commit C', 'C R3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Commit Range Commit C', 3);
        Calls.TakeNext('Commit Range Commit C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Commit Range Commit C', 4);
    end;
}

codeunit 55618 "RC Range Commit Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Commit Range F', 'R3 C R2');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Commit Range F', 5);
        Calls.TakeNext('Range Commit Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Commit Range F', 6);
    end;
}

codeunit 55619 "RC Range Commit Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Commit Range C', 'R3 C R2');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Commit Range C', 5);
        Calls.TakeNext('Range Commit Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Commit Range C', 6);
    end;
}

codeunit 55620 "RC Two Ranges C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Two Ranges C', 'R3 R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Two Ranges C', 6);
        Calls.TakeNext('Two Ranges C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Two Ranges C', 7);
    end;
}

codeunit 55621 "RC Range Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Next C', 'R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Next C', 4);
        Calls.TakeNext('Range Next C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Next C', 5);
    end;
}

codeunit 55622 "RC Next Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Next Range F', 'N R5');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Next Range F', 6);
        Calls.TakeNext('Next Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Next Range F', 7);
    end;
}

codeunit 55623 "RC Next Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Next Range C', 'N R5');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Next Range C', 6);
        Calls.TakeNext('Next Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Next Range C', 7);
    end;
}

codeunit 55624 "RC Try Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Range F', 'T3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Range F', 3);
        Calls.TakeNext('Try Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Range F', 4);
    end;
}

codeunit 55625 "RC Try Range Commit F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Try Range Commit F', 'T3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Try Range Commit F', 3);
        Calls.TakeNext('Try Range Commit F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Try Range Commit F', 4);
    end;
}

codeunit 55626 "RC Two Commits Next F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Two Commits Next F', 'C C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Two Commits Next F', 1);
        Calls.TakeNext('Two Commits Next F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Two Commits Next F', 2);
    end;
}

codeunit 55627 "RC Next Commit Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Next Commit Next C', 'N C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Next Commit Next C', 2);
        Calls.TakeNext('Next Commit Next C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Next Commit Next C', 3);
    end;
}

codeunit 55628 "RC Commits Around F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commits Around F', 'C N C N C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Commits Around F', 2);
        Calls.TakeNext('Commits Around F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Commits Around F', 3);
    end;
}

codeunit 55629 "RC Five Commits C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Five Commits C', 'C C C C C N N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Five Commits C', 2);
        Calls.TakeNext('Five Commits C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Five Commits C', 3);
    end;
}

codeunit 55630 "RC Range Row F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Row F', 'R3 W');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Row F', 3);
        Calls.TakeNext('Range Row F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Row F', 4);
    end;
}

codeunit 55631 "RC Range Row C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Range Row C', 'R3 W');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Range Row C', 3);
        Calls.TakeNext('Range Row C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Range Row C', 4);
    end;
}

codeunit 55632 "RC Mixed F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Mixed F', 'N R5 C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Mixed F', 7);
        Calls.TakeNext('Mixed F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Mixed F', 8);
    end;
}

codeunit 55633 "RC Mixed C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Mixed C', 'N R5 C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Mixed C', 7);
        Calls.TakeNext('Mixed C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Mixed C', 8);
    end;
}

codeunit 55634 "RC Long Mix C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Long Mix C', 'C R5 N C R2 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Long Mix C', 9);
        Calls.TakeNext('Long Mix C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Long Mix C', 10);
    end;
}

codeunit 55635 "RC Second Range F"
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
        Calls.Steps('Second Range F', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Range F', 3);
        Calls.TakeNext('Second Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Range F', 4);
    end;
}

codeunit 55636 "RC Second Range C"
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
        Calls.Steps('Second Range C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Range C', 3);
        Calls.TakeNext('Second Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Range C', 4);
    end;
}

codeunit 55637 "RC Second Commit Range C"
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
        Calls.Steps('Second Commit Range C', 'C R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Commit Range C', 3);
        Calls.TakeNext('Second Commit Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Commit Range C', 4);
    end;
}

codeunit 55638 "RC Second Commit Next F"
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
        Calls.Steps('Second Commit Next F', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Commit Next F', 1);
        Calls.TakeNext('Second Commit Next F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Commit Next F', 2);
    end;
}

codeunit 55639 "RC Second Commit Next C"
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
        Calls.Steps('Second Commit Next C', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Commit Next C', 1);
        Calls.TakeNext('Second Commit Next C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Commit Next C', 2);
    end;
}

codeunit 55640 "RC Second Mix F"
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
        Calls.Steps('Second Mix F', 'C N R7 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Mix F', 8);
        Calls.TakeNext('Second Mix F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Mix F', 9);
    end;
}

codeunit 55641 "RC Second Mix C"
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
        Calls.Steps('Second Mix C', 'C N R7 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Second Mix C', 8);
        Calls.TakeNext('Second Mix C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Second Mix C', 9);
    end;
}

codeunit 55642 "RC Third Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
    end;

    [Test]
    procedure A1_Before()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Third Range C', 'R3 C');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Third Range C', 3);
        Calls.TakeNext('Third Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Third Range C', 4);
    end;
}

codeunit 55643 "RC Read Before Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Read Before Range F', 'V');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Read Before Range F', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Read Before Range F', 3);
        Calls.TakeNext('Read Before Range F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Read Before Range F', 4);
    end;
}

codeunit 55644 "RC Read Before Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Read Before Range C', 'V');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Read Before Range C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Read Before Range C', 3);
        Calls.TakeNext('Read Before Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Read Before Range C', 4);
    end;
}

codeunit 55645 "RC Read Before Next F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Read Before Next F', 'V');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Read Before Next F', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Read Before Next F', 1);
        Calls.TakeNext('Read Before Next F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Read Before Next F', 2);
    end;
}

codeunit 55646 "RC Read Before Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Read Before Next C', 'V');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Read Before Next C', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Read Before Next C', 1);
        Calls.TakeNext('Read Before Next C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Read Before Next C', 2);
    end;
}

codeunit 55647 "RC Row Before Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Row Before Range C', 'W');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Before Range C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Before Range C', 3);
        Calls.TakeNext('Row Before Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Before Range C', 4);
    end;
}

codeunit 55648 "RC Row Before Commit Next F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Row Before Commit Next F', 'W');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Before Commit Next F', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Before Commit Next F', 1);
        Calls.TakeNext('Row Before Commit Next F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Before Commit Next F', 2);
    end;
}

codeunit 55649 "RC Row Before Commit Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Row Before Commit Next C', 'W');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Before Commit Next C', 'C N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Before Commit Next C', 1);
        Calls.TakeNext('Row Before Commit Next C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Before Commit Next C', 2);
    end;
}

codeunit 55650 "RC Row Commit Before F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Row Commit Before F', 'W C');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Commit Before F', 'C R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Commit Before F', 4);
        Calls.TakeNext('Row Commit Before F');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Commit Before F', 5);
    end;
}

codeunit 55651 "RC Row Commit Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Row Commit Before C', 'W C');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Row Commit Before C', 'C R3 N');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Row Commit Before C', 4);
        Calls.TakeNext('Row Commit Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Row Commit Before C', 5);
    end;
}

codeunit 55652 "RC Commit Before Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Commit Before Range C', 'C');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Commit Before Range C', 'R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Commit Before Range C', 3);
        Calls.TakeNext('Commit Before Range C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Commit Before Range C', 4);
    end;
}

codeunit 55653 "RC Two Before C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Before()
    begin
        Calls.Steps('Two Before C', 'W C');
    end;

    [Test]
    procedure A1_Before()
    begin
        Calls.Steps('Two Before C', 'N R2 W');
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Two Before C', 'C R3');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('Two Before C', 3);
        Calls.TakeNext('Two Before C');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Two Before C', 4);
    end;
}

codeunit 55654 "RC Chain Ranges C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Ranges C', 'R3');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Expect('Chain Ranges C', 3);
        Calls.Steps('Chain Ranges C', 'R3');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Expect('Chain Ranges C', 3);
        Calls.Steps('Chain Ranges C', 'R3');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Ranges C', 3);
    end;
}

codeunit 55655 "RC Chain Commit Nexts F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Commit Nexts F', 'C C N');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Expect('Chain Commit Nexts F', 1);
        Calls.Steps('Chain Commit Nexts F', 'C N');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Expect('Chain Commit Nexts F', 1);
        Calls.Steps('Chain Commit Nexts F', 'C N');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Commit Nexts F', 1);
    end;
}

codeunit 55656 "RC Chain Suite C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Suite C', 'C R3 N C');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Expect('Chain Suite C', 4);
        Calls.Steps('Chain Suite C', 'C R3 N C');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Expect('Chain Suite C', 4);
        Calls.Steps('Chain Suite C', 'C R3 N C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Suite C', 4);
    end;
}

codeunit 55657 "RC Chain Range Then Next F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Range Then Next F', 'R3');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Expect('Chain Range Then Next F', 3);
        Calls.Steps('Chain Range Then Next F', 'N C');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Expect('Chain Range Then Next F', 1);
        Calls.Steps('Chain Range Then Next F', 'R3 C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Range Then Next F', 3);
    end;
}

codeunit 55658 "RC Chain Next Then Range C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Chain Next Then Range C', 'N');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Expect('Chain Next Then Range C', 1);
        Calls.Steps('Chain Next Then Range C', 'R3 C');
    end;

    [Test]
    procedure C_Draws()
    begin
        Calls.Expect('Chain Next Then Range C', 3);
        Calls.Steps('Chain Next Then Range C', 'N R5 C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Chain Next Then Range C', 6);
    end;
}

codeunit 55659 "RC Life Range F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Life Range F', 'C R3');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Life Range F', 3);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Life Range F', 3);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Life Range F', 3);
    end;
}

codeunit 55660 "RC Life Next F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Life Next F', 'C N');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Life Next F', 1);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Life Next F', 1);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Life Next F', 1);
    end;
}

codeunit 55661 "RC Life Next C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Life Next C', 'C N');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Life Next C', 1);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Life Next C', 1);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Life Next C', 1);
    end;
}

codeunit 55662 "RC Life Next Commit F"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Steps('Life Next Commit F', 'C N C');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('Life Next Commit F', 1);
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Life Next Commit F', 1);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Life Next Commit F', 1);
    end;
}

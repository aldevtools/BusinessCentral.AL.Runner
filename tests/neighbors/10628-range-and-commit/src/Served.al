// Served on BC 27, 28 and 29: the cells of corpus PRs 2260 and 2242 (runner_rollback.rs `beside_draws`), each with the facts its
// cell has: which test draws, the draws, the commits around them, the one run, event, report, XMLport or TestPage beside a Range,
// and whether the sequence is of the company ("RCC") or of every company ("RCF"). BC 27 inherits the TestPage cells from 28.
// The one test after Commit Range, Commit Next and Commit Next Company keeps main's runner-function-no-commit (R1) and
// runner-function-storage (E1, E2) on every version. Next Commit and the Next shapes at the end (None Next Page, Next Unguarded
// Second, Next Two Pages Second, Next Report Import Second) are runner-function-next-kept's, as on main. Commit Next Guarded and
// Commit Range Guarded (a guarded run after the draw of the first test) keep main's result: their older cells count Commit()
// statements only, and serve the next test.
codeunit 55610 "RC Range First"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range First');
        Calls.TakeRange('RCF Range First');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range First', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range First', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range First', 5);
    end;
}

codeunit 55611 "RC Range First Company"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range First Company');
        Calls.TakeRange('RCC Range First Company');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range First Company', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range First Company', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range First Company', 5);
    end;
}

codeunit 55612 "RC Range Second Test"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Second Test');
        Calls.TakeRange('RCC Range Second Test');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Second Test', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Second Test', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Second Test', 5);
    end;
}

codeunit 55613 "RC Commit Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Commit Range');
        Commit();
        Calls.TakeRange('RCF Commit Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Commit Range', 5);
    end;
}

codeunit 55614 "RC Commit Range Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Range Second');
        Commit();
        Calls.TakeRange('RCC Commit Range Second');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Range Second', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Range Second', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Commit Range Second', 5);
    end;
}

codeunit 55615 "RC Range Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Commit');
        Calls.TakeRange('RCC Range Commit');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Commit', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Commit', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Commit', 5);
    end;
}

codeunit 55616 "RC Commit Range Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Range Commit');
        Commit();
        Calls.TakeRange('RCC Commit Range Commit');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Range Commit', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Range Commit', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Commit Range Commit', 5);
    end;
}

codeunit 55617 "RC Range Commit Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Commit Range');
        Calls.TakeRange('RCF Range Commit Range');
        Commit();
        Calls.TakeRange('RCF Range Commit Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Commit Range', 6);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Commit Range', 7);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Commit Range', 8);
    end;
}

codeunit 55618 "RC Range Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Range');
        Calls.TakeRange('RCC Range Range');
        Calls.TakeRange('RCC Range Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Range', 6);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Range', 7);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Range', 8);
    end;
}

codeunit 55619 "RC Range Next"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Next');
        Calls.TakeRange('RCC Range Next');
        Calls.TakeNext('RCC Range Next');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Next', 4);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Next', 5);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Next', 6);
    end;
}

codeunit 55620 "RC Next Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Next Range');
        Calls.TakeNext('RCC Next Range');
        Calls.TakeRange('RCC Next Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Range', 4);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Range', 5);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Next Range', 6);
    end;
}

codeunit 55621 "RC Try Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Try Range');
        if not Calls.TryRange('RCF Try Range') then Error('range failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Try Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Try Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Try Range', 5);
    end;
}

codeunit 55622 "RC Commit Next"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Commit Next');
        Commit();
        Calls.TakeNext('RCF Commit Next');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Next', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Next', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Commit Next', 3);
    end;
}

codeunit 55623 "RC Commit Next Company"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Next Company');
        Commit();
        Calls.TakeNext('RCC Commit Next Company');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Next Company', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Next Company', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Commit Next Company', 3);
    end;
}

codeunit 55624 "RC Commit Next Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Next Second');
        Commit();
        Calls.TakeNext('RCC Commit Next Second');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Next Second', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Next Second', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Commit Next Second', 3);
    end;
}

codeunit 55625 "RC Two Commits Next"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Two Commits Next');
        Commit();
        Commit();
        Calls.TakeNext('RCF Two Commits Next');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Two Commits Next', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Two Commits Next', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Two Commits Next', 3);
    end;
}

codeunit 55626 "RC Next Commit Next"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Next Commit Next');
        Calls.TakeNext('RCC Next Commit Next');
        Commit();
        Calls.TakeNext('RCC Next Commit Next');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Commit Next', 2);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Commit Next', 3);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Next Commit Next', 4);
    end;
}

codeunit 55627 "RC Commits Around"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Commits Around');
        Commit();
        Calls.TakeNext('RCF Commits Around');
        Commit();
        Calls.TakeNext('RCF Commits Around');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commits Around', 2);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commits Around', 3);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Commits Around', 4);
    end;
}

codeunit 55628 "RC Five Commits"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Five Commits');
        Commit();
        Commit();
        Commit();
        Commit();
        Commit();
        Calls.TakeNext('RCC Five Commits');
        Calls.TakeNext('RCC Five Commits');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Five Commits', 2);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Five Commits', 3);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Five Commits', 4);
    end;
}

codeunit 55629 "RC Next Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Next Commit');
        Calls.TakeNext('RCC Next Commit');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Commit', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Commit', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Next Commit', 3);
    end;
}

codeunit 55630 "RC Try Range Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Try Range Commit');
        if not Calls.TryRange('RCF Try Range Commit') then Error('range failed');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Try Range Commit', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Try Range Commit', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Try Range Commit', 5);
    end;
}

codeunit 55631 "RC Commit Try Range Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Try Range Second');
        Commit();
        if not Calls.TryRange('RCC Commit Try Range Second') then Error('range failed');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Try Range Second', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Commit Try Range Second', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Commit Try Range Second', 5);
    end;
}

codeunit 55632 "RC Range Unguarded Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Unguarded Run');
        Calls.TakeRange('RCC Range Unguarded Run');
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Unguarded Run', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Unguarded Run', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Unguarded Run', 5);
    end;
}

codeunit 55633 "RC Range Guarded Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Guarded Run');
        Calls.TakeRange('RCC Range Guarded Run');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Run', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Run', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Run', 5);
    end;
}

codeunit 55634 "RC Range Guarded Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Guarded Second');
        Calls.TakeRange('RCF Range Guarded Second');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Second', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Second', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Second', 5);
    end;
}

codeunit 55635 "RC Guarded Run Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Guarded Run Range');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Calls.TakeRange('RCC Guarded Run Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Guarded Run Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Guarded Run Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Guarded Run Range', 5);
    end;
}

codeunit 55636 "RC Range Isolated Event"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Isolated Event');
        Calls.TakeRange('RCC Range Isolated Event');
        Calls.RaiseQuiet();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Isolated Event', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Isolated Event', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Isolated Event', 5);
    end;
}

codeunit 55637 "RC Isolated Event Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Isolated Event Range');
        Calls.RaiseQuiet();
        Calls.TakeRange('RCC Isolated Event Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Isolated Event Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Isolated Event Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Isolated Event Range', 5);
    end;
}

codeunit 55640 "RC Commit Next Guarded"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Commit Next Guarded');
        Commit();
        Calls.TakeNext('RCF Commit Next Guarded');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Next Guarded', 1);
    end;
}

codeunit 55641 "RC Commit Range Guarded"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Commit Range Guarded');
        Commit();
        Calls.TakeRange('RCF Commit Range Guarded');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Commit Range Guarded', 3);
    end;
}

codeunit 55642 "RC Range Chain"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Chain');
        Calls.TakeRange('RCC Range Chain');
    end;

    [Test]
    procedure B_ReadsRange()
    begin
        Calls.Expect('RCC Range Chain', 3); Calls.TakeRange('RCC Range Chain');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Chain', 6);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('RCC Range Chain', 7);
    end;
}

codeunit 55658 "RC Range Report Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Report Run');
        Calls.TakeRange('RCC Range Report Run');
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Report Run', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Report Run', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Report Run', 5);
    end;
}

codeunit 55659 "RC Failed Run Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Failed Run Commit');
        if Codeunit.Run(Codeunit::"RC Failing Run") then Error('run passed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Failed Run Commit', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Failed Run Commit', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Failed Run Commit', 5);
    end;
}

codeunit 55660 "RC Range Update Report"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Update Report');
        Calls.TakeRange('RCC Range Update Report');
        Report.Run(Report::"RC Update Report", false);
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Update Report', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Update Report', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Update Report', 5);
    end;
}

codeunit 55661 "RC Range Guarded Import"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Guarded Import');
        Calls.TakeRange('RCF Range Guarded Import');
        Calls.ImportGuarded();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Import', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Import', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Import', 5);
    end;
}

codeunit 55662 "RC None Range Page"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCC None Range Page');
        Calls.TakeRange('RCC None Range Page');
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC None Range Page', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC None Range Page', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC None Range Page', 5);
    end;
}

codeunit 55663 "RC Range Page"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Page');
        Calls.TakeRange('RCF Range Page');
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Page', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Page', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Page', 5);
    end;
}

codeunit 55664 "RC Page Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Page Range');
        Calls.OpenAndClosePage();
        Calls.TakeRange('RCC Page Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Page Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Page Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Page Range', 5);
    end;
}

codeunit 55665 "RC None Next Page"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCF None Next Page');
        Calls.TakeNext('RCF None Next Page');
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF None Next Page', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF None Next Page', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF None Next Page', 3);
    end;
}

codeunit 55672 "RC Unguarded Run Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Unguarded Run Range');
        Codeunit.Run(Codeunit::"RC Quiet Run");
        Calls.TakeRange('RCC Unguarded Run Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Unguarded Run Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Unguarded Run Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Unguarded Run Range', 5);
    end;
}

codeunit 55673 "RC Next Unguarded Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Next Unguarded Second');
        Calls.TakeNext('RCF Next Unguarded Second');
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Next Unguarded Second', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Next Unguarded Second', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Next Unguarded Second', 3);
    end;
}

codeunit 55708 "RC Range Import"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Import');
        Calls.TakeRange('RCC Range Import');
        Calls.Import();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Import', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Import', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Import', 5);
    end;
}

codeunit 55709 "RC Import Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Import Range');
        Calls.Import();
        Calls.TakeRange('RCF Import Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Import Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Import Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Import Range', 5);
    end;
}

codeunit 55710 "RC Range Export"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Export');
        Calls.TakeRange('RCC Range Export');
        Calls.Export();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Export', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Export', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Export', 5);
    end;
}

codeunit 55711 "RC Report Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Report Range');
        Report.Run(Report::"RC Quiet Report", false);
        Calls.TakeRange('RCF Report Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Report Range', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Report Range', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Report Range', 5);
    end;
}

codeunit 55712 "RC Range Guarded Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Guarded Range');
        Calls.TakeRange('RCF Range Guarded Range');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Calls.TakeRange('RCF Range Guarded Range');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Range', 6);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Range', 7);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Guarded Range', 8);
    end;
}

codeunit 55713 "RC Range Guarded Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Guarded Commit');
        Calls.TakeRange('RCC Range Guarded Commit');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Commit();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Commit', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Commit', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Range Guarded Commit', 5);
    end;
}

codeunit 55714 "RC Range Third Test"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A1_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Range Third Test');
        Calls.TakeRange('RCF Range Third Test');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Third Test', 3);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Range Third Test', 4);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Range Third Test', 5);
    end;
}

codeunit 55715 "RC Next Two Pages Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Next Two Pages Second');
        Calls.TakeNext('RCC Next Two Pages Second');
        Calls.OpenAndClosePage();
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Two Pages Second', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCC Next Two Pages Second', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCC Next Two Pages Second', 3);
    end;
}

codeunit 55716 "RC Next Report Import Second"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A0_Empty()
    begin
    end;

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Next Report Import Second');
        Calls.TakeNext('RCF Next Report Import Second');
        Report.Run(Report::"RC Quiet Report", false);
        Calls.Import();
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Next Report Import Second', 1);
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.ExpectThenNext('RCF Next Report Import Second', 2);
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.ExpectThenNext('RCF Next Report Import Second', 3);
    end;
}

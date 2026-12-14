// Refused at the read, as on main: a commit of another kind before a Range in a later test, or mixed with a Commit() before a
// draw; a commit inside an isolated subscriber; a failed test (A_Draws fails on purpose); Restart, Delete and Insert; an OnRun
// that wrote the sequence or committed; the end of a transaction world (a report run, a TestPage operation) before a Range, in a
// later test than the first, beside a Commit() or a second Range; two or three of them after a Range, but for one TestPage's open
// and close (served, None Range Page); an unguarded Codeunit.Run beside the draws in a later test, in OnRun, or with a transaction
// of its own (TransactionModel::None).
codeunit 55643 "RC Guarded Run Range Second"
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
        Calls.Note('RCC Guarded Run Range Second');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Calls.TakeRange('RCC Guarded Run Range Second');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Guarded Run Range Second');
    end;
}

codeunit 55644 "RC Commit Guarded Range"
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
        Calls.Note('RCC Commit Guarded Range');
        Commit();
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Calls.TakeRange('RCC Commit Guarded Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Commit Guarded Range');
    end;
}

codeunit 55645 "RC Commit Range Guarded Second"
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
        Calls.Note('RCF Commit Range Guarded Second');
        Commit();
        Calls.TakeRange('RCF Commit Range Guarded Second');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Commit Range Guarded Second');
    end;
}

codeunit 55646 "RC Range Subscriber Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Subscriber Commit');
        Calls.TakeRange('RCC Range Subscriber Commit');
        Calls.RaiseCommit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Subscriber Commit');
    end;
}

codeunit 55648 "RC Commit Guarded Next"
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
        Calls.Note('RCC Commit Guarded Next');
        Commit();
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Calls.TakeNext('RCC Commit Guarded Next');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Commit Guarded Next');
    end;
}

codeunit 55649 "RC Commit Event Next"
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
        Calls.Note('RCF Commit Event Next');
        Commit();
        Calls.RaiseQuiet();
        Calls.TakeNext('RCF Commit Event Next');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Commit Event Next');
    end;
}

codeunit 55650 "RC Commit Next Run Second"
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
        Calls.Note('RCC Commit Next Run Second');
        Commit();
        Calls.TakeNext('RCC Commit Next Run Second');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Commit Next Run Second');
    end;
}

codeunit 55651 "RC Range Failed"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Failed');
        Calls.TakeRange('RCC Range Failed');
        Error('RC expected');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Failed');
    end;
}

codeunit 55652 "RC Commit Next Failed"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Next Failed');
        Commit();
        Calls.TakeNext('RCC Commit Next Failed');
        Error('RC expected');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Commit Next Failed');
    end;
}

codeunit 55653 "RC Range Restart"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Restart');
        Calls.TakeRange('RCC Range Restart');
        NumberSequence.Restart('RCC Range Restart');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Restart');
    end;
}

codeunit 55654 "RC Range Delete Insert"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Delete Insert');
        Calls.TakeRange('RCC Range Delete Insert');
        NumberSequence.Delete('RCC Range Delete Insert');
        NumberSequence.Insert('RCC Range Delete Insert', 500, 1);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Delete Insert');
    end;
}

codeunit 55655 "RC OnRun Next"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Calls.TakeNext('RCC OnRun Next');
    end;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC OnRun Next');
        Calls.TakeRange('RCC OnRun Next');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC OnRun Next');
    end;
}

codeunit 55656 "RC OnRun Commit"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Commit();
    end;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC OnRun Commit');
        Calls.TakeRange('RCC OnRun Commit');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC OnRun Commit');
    end;
}

codeunit 55657 "RC OnRun Guarded Run"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC OnRun Guarded Run');
        Calls.TakeRange('RCC OnRun Guarded Run');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC OnRun Guarded Run');
    end;
}

codeunit 55666 "RC Update Report Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Update Report Range');
        Report.Run(Report::"RC Update Report", false);
        Calls.TakeRange('RCC Update Report Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Update Report Range');
    end;
}

codeunit 55667 "RC None Page Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCF None Page Range');
        Calls.OpenAndClosePage();
        Calls.TakeRange('RCF None Page Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF None Page Range');
    end;
}

codeunit 55668 "RC Update Report Second"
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
        Calls.Note('RCC Update Report Second');
        Calls.TakeRange('RCC Update Report Second');
        Report.Run(Report::"RC Update Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Update Report Second');
    end;
}

codeunit 55669 "RC Update Report Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Update Report Commit');
        Calls.TakeRange('RCF Update Report Commit');
        Report.Run(Report::"RC Update Report", false);
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Update Report Commit');
    end;
}

codeunit 55670 "RC Range Range Update"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Range Update');
        Calls.TakeRange('RCC Range Range Update');
        Calls.TakeRange('RCC Range Range Update');
        Report.Run(Report::"RC Update Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Range Update');
    end;
}

codeunit 55671 "RC None Three Reports"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCF None Three Reports');
        Calls.TakeRange('RCF None Three Reports');
        Report.Run(Report::"RC Quiet Report", false);
        Report.Run(Report::"RC Quiet Report", false);
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF None Three Reports');
    end;
}

codeunit 55638 "RC None Unguarded Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCF None Unguarded Run');
        Calls.TakeRange('RCF None Unguarded Run');
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF None Unguarded Run');
    end;
}

codeunit 55639 "RC None Run Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCC None Run Range');
        Codeunit.Run(Codeunit::"RC Quiet Run");
        Calls.TakeRange('RCC None Run Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC None Run Range');
    end;
}

codeunit 55674 "RC Range Unguarded Second"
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
        Calls.Note('RCF Range Unguarded Second');
        Calls.TakeRange('RCF Range Unguarded Second');
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Range Unguarded Second');
    end;
}

codeunit 55675 "RC Unguarded Range Second"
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
        Calls.Note('RCC Unguarded Range Second');
        Codeunit.Run(Codeunit::"RC Quiet Run");
        Calls.TakeRange('RCC Unguarded Range Second');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Unguarded Range Second');
    end;
}

codeunit 55676 "RC Commit Next Unguarded"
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
        Calls.Note('RCC Commit Next Unguarded');
        Commit();
        Calls.TakeNext('RCC Commit Next Unguarded');
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Commit Next Unguarded');
    end;
}

codeunit 55677 "RC None Two Reports"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCC None Two Reports');
        Calls.TakeRange('RCC None Two Reports');
        Report.Run(Report::"RC Quiet Report", false);
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC None Two Reports');
    end;
}

codeunit 55678 "RC Update Report Import"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Update Report Import');
        Calls.TakeRange('RCF Update Report Import');
        Report.Run(Report::"RC Update Report", false);
        Calls.ImportGuarded();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Update Report Import');
    end;
}

codeunit 55679 "RC Two Imports"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Two Imports');
        Calls.TakeRange('RCC Two Imports');
        Calls.ImportGuarded();
        Calls.ImportGuarded();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Two Imports');
    end;
}

codeunit 55680 "RC None Page Twice"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCF None Page Twice');
        Calls.TakeRange('RCF None Page Twice');
        Calls.OpenAndClosePage();
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF None Page Twice');
    end;
}

codeunit 55681 "RC OnRun Unguarded Run"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC OnRun Unguarded Run');
        Calls.TakeRange('RCC OnRun Unguarded Run');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC OnRun Unguarded Run');
    end;
}

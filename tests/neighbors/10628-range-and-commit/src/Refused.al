// Refused at the read, as on main: shapes beside a Range, or beside a Next after a Commit(), that no cell of corpus PRs 2260 and
// 2242 has. A run, an isolated event, a report, an XMLport or a TestPage in a later test than its cells, in OnRun, twice, two
// kinds of them, or beside a Commit() or a second draw no cell has; before a Range with a transaction of its own; under
// TransactionModel::None, but for one TestPage's open and close after a Range (served, None Range Page); a page the test runs.
// On a sequence of every company: a run or an event before a Range, an unguarded run, a Next beside a Range. A Next beside a
// Range in a later test or with a Commit(). A Commit() in a test after one that drew. A commit inside an isolated subscriber; a
// failed test (A_Draws fails on purpose); Restart, Delete and Insert; an OnRun that wrote the sequence or committed.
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

codeunit 55647 "RC None Report Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCC None Report Run');
        Calls.TakeRange('RCC None Report Run');
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC None Report Run');
    end;
}

codeunit 55682 "RC Range Two Pages"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Two Pages');
        Calls.TakeRange('RCC Range Two Pages');
        Calls.OpenAndClosePage();
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Two Pages');
    end;
}

codeunit 55683 "RC Range Page Second"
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
        Calls.Note('RCC Range Page Second');
        Calls.TakeRange('RCC Range Page Second');
        Calls.OpenAndClosePage();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Page Second');
    end;
}

codeunit 55684 "RC OnRun Page"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Calls.OpenAndClosePage();
    end;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC OnRun Page');
        Calls.TakeRange('RCC OnRun Page');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC OnRun Page');
    end;
}

codeunit 55685 "RC Range Two Quiet Reports"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Two Quiet Reports');
        Calls.TakeRange('RCC Range Two Quiet Reports');
        Report.Run(Report::"RC Quiet Report", false);
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Two Quiet Reports');
    end;
}

codeunit 55686 "RC Range Report Second"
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
        Calls.Note('RCC Range Report Second');
        Calls.TakeRange('RCC Range Report Second');
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Report Second');
    end;
}

codeunit 55687 "RC Report Range Second"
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
        Calls.Note('RCC Report Range Second');
        Report.Run(Report::"RC Quiet Report", false);
        Calls.TakeRange('RCC Report Range Second');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Report Range Second');
    end;
}

codeunit 55688 "RC Range Import Export"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Import Export');
        Calls.TakeRange('RCC Range Import Export');
        Calls.Import();
        Calls.Export();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Import Export');
    end;
}

codeunit 55689 "RC Range Import Second"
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
        Calls.Note('RCC Range Import Second');
        Calls.TakeRange('RCC Range Import Second');
        Calls.Import();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Import Second');
    end;
}

codeunit 55690 "RC Range Export Second"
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
        Calls.Note('RCC Range Export Second');
        Calls.TakeRange('RCC Range Export Second');
        Calls.Export();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Export Second');
    end;
}

codeunit 55691 "RC None Range Import"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Draws()
    begin
        Calls.Note('RCC None Range Import');
        Calls.TakeRange('RCC None Range Import');
        Calls.Import();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC None Range Import');
    end;
}

codeunit 55692 "RC Range Commit Report"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Commit Report');
        Calls.TakeRange('RCC Range Commit Report');
        Commit();
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Commit Report');
    end;
}

codeunit 55693 "RC Range Range Report"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Range Report');
        Calls.TakeRange('RCC Range Range Report');
        Calls.TakeRange('RCC Range Range Report');
        Report.Run(Report::"RC Quiet Report", false);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Range Report');
    end;
}

codeunit 55694 "RC Range Page Run"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [PageHandler]
    procedure Shown(var QuietPage: TestPage "RC Quiet Page")
    begin
        QuietPage.Close();
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Page Run');
        Calls.TakeRange('RCC Range Page Run');
        Page.Run(Page::"RC Quiet Page");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Page Run');
    end;
}

codeunit 55695 "RC Every Unguarded Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Every Unguarded Range');
        Codeunit.Run(Codeunit::"RC Quiet Run");
        Calls.TakeRange('RCF Every Unguarded Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Every Unguarded Range');
    end;
}

codeunit 55696 "RC Every Event Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Every Event Range');
        Calls.RaiseQuiet();
        Calls.TakeRange('RCF Every Event Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Every Event Range');
    end;
}

codeunit 55697 "RC Every Next Range"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCF Every Next Range');
        Calls.TakeNext('RCF Every Next Range');
        Calls.TakeRange('RCF Every Next Range');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCF Every Next Range');
    end;
}

codeunit 55698 "RC Next Range Second"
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
        Calls.Note('RCC Next Range Second');
        Calls.TakeNext('RCC Next Range Second');
        Calls.TakeRange('RCC Next Range Second');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Next Range Second');
    end;
}

codeunit 55699 "RC Range Next Commit"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Next Commit');
        Calls.TakeRange('RCC Range Next Commit');
        Calls.TakeNext('RCC Range Next Commit');
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Next Commit');
    end;
}

codeunit 55700 "RC Range Two Guarded Runs"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Two Guarded Runs');
        Calls.TakeRange('RCC Range Two Guarded Runs');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Two Guarded Runs');
    end;
}

codeunit 55701 "RC Range Guarded Third"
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
        Calls.Note('RCC Range Guarded Third');
        Calls.TakeRange('RCC Range Guarded Third');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Guarded Third');
    end;
}

codeunit 55702 "RC Range Guarded Commit Second"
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
        Calls.Note('RCC Range Guarded Commit Second');
        Calls.TakeRange('RCC Range Guarded Commit Second');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Guarded Commit Second');
    end;
}

codeunit 55703 "RC Range Two Unguarded Runs"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Two Unguarded Runs');
        Calls.TakeRange('RCC Range Two Unguarded Runs');
        Codeunit.Run(Codeunit::"RC Quiet Run");
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Two Unguarded Runs');
    end;
}

codeunit 55704 "RC Range Commit Unguarded"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Commit Unguarded');
        Calls.TakeRange('RCC Range Commit Unguarded');
        Commit();
        Codeunit.Run(Codeunit::"RC Quiet Run");
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Commit Unguarded');
    end;
}

codeunit 55705 "RC Range Range Guarded"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Range Guarded');
        Calls.TakeRange('RCC Range Range Guarded');
        Calls.TakeRange('RCC Range Range Guarded');
        if not Codeunit.Run(Codeunit::"RC Quiet Run") then Error('run failed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Range Guarded');
    end;
}

codeunit 55706 "RC Commit Next Chain"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Commit Next Chain');
        Commit();
        Calls.TakeNext('RCC Commit Next Chain');
    end;

    [Test]
    procedure B_Draws()
    begin
        Commit();
        Calls.TakeNext('RCC Commit Next Chain');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Read('RCC Commit Next Chain');
    end;
}

codeunit 55707 "RC Range Commit Chain"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Draws()
    begin
        Calls.Note('RCC Range Commit Chain');
        Calls.TakeRange('RCC Range Commit Chain');
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.TakeRange('RCC Range Commit Chain');
        Commit();
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Read('RCC Range Commit Chain');
    end;
}

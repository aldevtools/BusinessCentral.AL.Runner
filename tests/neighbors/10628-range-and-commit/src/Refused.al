// Refused at the read, as on main: a commit of another kind before a Range in a later test, or mixed with a Commit() before a
// draw; a commit inside an isolated subscriber; a report run that commits (TransactionModel::None); a failed test (A_Draws fails
// on purpose); Restart, Delete and Insert; an OnRun that wrote the sequence or committed.
// Range Report Run (it commits nothing) and Failed Run Commit: not measured and not told apart by the log
// (docs/probes-needed.md row "Draws the log of a test cannot tell apart"); served flagged, read without an expected value.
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
    procedure B_Reads()
    begin
        Calls.Read('RCC Range Report Run');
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
    procedure B_Reads()
    begin
        Calls.Read('RCF Failed Run Commit');
    end;
}

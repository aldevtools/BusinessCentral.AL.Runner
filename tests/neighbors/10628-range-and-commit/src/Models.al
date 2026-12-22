// The TransactionModel of the test before the drawing one (pull request 10827, review round 2): an empty test and one that writes
// a row (and makes no NumberSequence call), each under AutoCommit and AutoRollback, and an empty test under None. The drawing test and its readers are the same in
// each. The cells of corpus PRs 2260 and 2286 have tests before under AutoCommit only (Q5 to Q7, Z7, H5): Before Empty and Before
// Row are served. Before Empty Rollback is served too, where main refuses it (corpus PR 2437, "LT SQSF E1 F"); the other two keep main's
// refusal.

codeunit 55784 "RC Before Empty C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Before()
    begin
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Empty C', 'R3');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Before Empty C', 3);
        Calls.TakeNext('Before Empty C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Before Empty C', 4);
    end;
}

codeunit 55785 "RC Before Empty Rollback C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Before()
    begin
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Empty Rollback C', 'R3');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Before Empty Rollback C', 3);
        Calls.TakeNext('Before Empty Rollback C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Before Empty Rollback C', 4);
    end;
}

codeunit 55786 "RC Before Row C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    procedure A_Before()
    var
        Row: Record "RC Row";
    begin
        Row.Code := 'BEFORE ROW C';
        Row.Insert();
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Row C', 'R3');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Before Row C', 3);
        Calls.TakeNext('Before Row C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Before Row C', 4);
    end;
}

codeunit 55787 "RC Before Row Rollback C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Before()
    var
        Row: Record "RC Row";
    begin
        Row.Code := 'BEFORE ROW RB C';
        Row.Insert();
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Row Rollback C', 'R3');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Before Row Rollback C', 3);
        Calls.TakeNext('Before Row Rollback C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Before Row Rollback C', 4);
    end;
}

codeunit 55788 "RC Before Empty None C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Before()
    begin
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Empty None C', 'R3');
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('Before Empty None C', 3);
        Calls.TakeNext('Before Empty None C');
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('Before Empty None C', 4);
    end;
}

// An AutoRollback test before the draws that works on temporary records only (corpus PR 2437, "LT SQSF E2 C"): served. One that reads the
// sequence: main's refusal.
codeunit 55805 "RC Before Temp Rollback C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Before()
    var
        TempRow: Record "RC Row" temporary;
    begin
        TempRow.Insert();
        TempRow.Delete();
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Temp Rollback C', 'C N');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Before Temp Rollback C', 1);
    end;
}

codeunit 55806 "RC Before Read Rollback C"
{
    Subtype = Test;

    var
        Calls: Codeunit "RC Calls";

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Before()
    begin
        if Calls.Read('Before Read Rollback C') = 0 then;
    end;

    [Test]
    procedure B_Draws()
    begin
        Calls.Steps('Before Read Rollback C', 'C N');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('Before Read Rollback C', 1);
    end;
}

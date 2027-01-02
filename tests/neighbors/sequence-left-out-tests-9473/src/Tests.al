// Issue 9473: a number sequence when the run leaves out a test of the codeunit (flags.txt excludes every test named ..._LeftOut).
// Each sequence gave number 100 before the run. A left-out test would draw 100 numbers. L1 to L8 are the cells of corpus PR 3270.
codeunit 54590 "NB94 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('NB940', 100, 1);
        if NumberSequence.Next('NB940') = 0 then;
        NumberSequence.Insert('NB941', 100, 1, false);
        if NumberSequence.Next('NB941', false) = 0 then;
        NumberSequence.Insert('NB942', 100, 1, false);
        if NumberSequence.Next('NB942', false) = 0 then;
        NumberSequence.Insert('NB943', 100, 1);
        if NumberSequence.Next('NB943') = 0 then;
        NumberSequence.Insert('NB944', 100, 1, false);
        if NumberSequence.Next('NB944', false) = 0 then;
        NumberSequence.Insert('NB945', 100, 1);
        if NumberSequence.Next('NB945') = 0 then;
        NumberSequence.Insert('NB946', 100, 1, false);
        if NumberSequence.Next('NB946', false) = 0 then;
        NumberSequence.Insert('NB947', 100, 1);
        if NumberSequence.Next('NB947') = 0 then;
        NumberSequence.Insert('NB948', 100, 1);
        if NumberSequence.Next('NB948') = 0 then;
        NumberSequence.Insert('NB949', 100, 1, false);
        if NumberSequence.Next('NB949', false) = 0 then;
        NumberSequence.Insert('NB9410', 100, 1, false);
        if NumberSequence.Next('NB9410', false) = 0 then;
        NumberSequence.Insert('NB9411', 100, 1);
        if NumberSequence.Next('NB9411') = 0 then;
        NumberSequence.Insert('NB9412', 100, 1);
        if NumberSequence.Next('NB9412') = 0 then;
        NumberSequence.Insert('NB9413', 100, 1);
        if NumberSequence.Next('NB9413') = 0 then;
        NumberSequence.Insert('NB9414', 100, 1, false);
        if NumberSequence.Next('NB9414', false) = 0 then;
        NumberSequence.Insert('NB9415', 100, 1);
        if NumberSequence.Next('NB9415') = 0 then;
        NumberSequence.Insert('NB9416', 100, 1);
        if NumberSequence.Next('NB9416') = 0 then;
        NumberSequence.Insert('NB9417', 100, 1);
        if NumberSequence.Next('NB9417') = 0 then;
        NumberSequence.Insert('NB9418', 100, 1);
        if NumberSequence.Next('NB9418') = 0 then;
        NumberSequence.Insert('NB9419', 100, 1);
        if NumberSequence.Next('NB9419') = 0 then;
        NumberSequence.Insert('NB9420', 100, 1);
        if NumberSequence.Next('NB9420') = 0 then;
        NumberSequence.Insert('NB9421', 100, 1);
        if NumberSequence.Next('NB9421') = 0 then;
        NumberSequence.Insert('NB9422', 100, 1);
        if NumberSequence.Next('NB9422') = 0 then;
        IsolatedStorage.Set('NB94', 'before', DataScope::Module);
    end;
}

codeunit 54591 "NB94 Nothing"
{
    trigger OnRun()
    begin
    end;
}

report 54592 "NB94 Nothing"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

table 54593 "NB94 Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
}

codeunit 54600 "NB94 L1 After The Draw"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB940', 3) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB940', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB940') <> 103) or (NumberSequence.Next('NB940') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54601 "NB94 L2 First Test"
{
    Subtype = Test;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB941', 100, false) = 0 then;
    end;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB941', 3, false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB941', false) <> 103) or (NumberSequence.Next('NB941', false) <> 104) then
            Error('not the last number');
    end;
}

codeunit 54602 "NB94 L3 Two In A Row"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB942', 3, false) = 0 then;
    end;

    [Test]
    procedure B_LeftOut()
    begin
        if NumberSequence.Range('NB942', 100, false) = 0 then;
    end;

    [Test]
    procedure C_LeftOut()
    begin
        if NumberSequence.Range('NB942', 100, false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB942', false) <> 103) or (NumberSequence.Next('NB942', false) <> 104) then
            Error('not the last number');
    end;
}

codeunit 54603 "NB94 L4 Two Apart"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB943', 3) = 0 then;
    end;

    [Test]
    procedure B_LeftOut()
    begin
        if NumberSequence.Range('NB943', 100) = 0 then;
    end;

    [Test]
    procedure C_Draws()
    begin
        if NumberSequence.Next('NB943') = 0 then;
    end;

    [Test]
    procedure D_LeftOut()
    begin
        if NumberSequence.Range('NB943', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB943') <> 104) or (NumberSequence.Next('NB943') <> 105) then
            Error('not the last number');
    end;
}

codeunit 54604 "NB94 L5 Around Commit"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Next('NB944', false) = 0 then;
        Commit();
        if NumberSequence.Next('NB944', false) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB944', 100, false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB944', false) <> 102) or (NumberSequence.Next('NB944', false) <> 103) then
            Error('not the last number');
    end;
}

codeunit 54605 "NB94 L6 After A Failed Draw"
{
    Subtype = Test;

    [Test]
    procedure A_DrawsAndFails()
    begin
        if NumberSequence.Range('NB945', 3) = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB945', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB945') <> 103) or (NumberSequence.Next('NB945') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54606 "NB94 L7 Before A Failed Draw"
{
    Subtype = Test;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB946', 100, false) = 0 then;
    end;

    [Test]
    procedure A_DrawsAndFails()
    begin
        if NumberSequence.Range('NB946', 3, false) = 0 then;
        Error('fails on purpose');
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB946', false) <> 103) or (NumberSequence.Next('NB946', false) <> 104) then
            Error('not the last number');
    end;
}

codeunit 54607 "NB94 L8 Before A Read"
{
    Subtype = Test;

    [Test]
    procedure A_LeftOut()
    begin
        if NumberSequence.Range('NB947', 100) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NB947') <> 100 then Error('changed');
    end;

    [Test]
    procedure C_Draws()
    begin
        if NumberSequence.Range('NB947', 3) = 0 then;
    end;

    [Test]
    procedure D_LeftOut()
    begin
        if NumberSequence.Range('NB947', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB947') <> 103) or (NumberSequence.Next('NB947') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54608 "NB94 One Next"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Next('NB948') = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB948', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB948') <> 101) or (NumberSequence.Next('NB948') <> 102) then
            Error('not the last number');
    end;
}

codeunit 54609 "NB94 Commit Then Next"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Next('NB949', false) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB949', 100, false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB949', false) <> 101) or (NumberSequence.Next('NB949', false) <> 102) then
            Error('not the last number');
    end;
}

codeunit 54610 "NB94 Commit Then Range"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        Commit();
        if NumberSequence.Range('NB9410', 3, false) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9410', 100, false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9410', false) <> 103) or (NumberSequence.Next('NB9410', false) <> 104) then
            Error('not the last number');
    end;
}

codeunit 54611 "NB94 Row Beside The Draw"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    var
        Row: Record "NB94 Row";
    begin
        Row.Insert();
        if NumberSequence.Range('NB9411', 3) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9411', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9411') <> 103) or (NumberSequence.Next('NB9411') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54612 "NB94 Five Left Out"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9412', 3) = 0 then;
    end;

    [Test]
    procedure B0_LeftOut()
    begin
        if NumberSequence.Range('NB9412', 100) = 0 then;
    end;

    [Test]
    procedure B1_LeftOut()
    begin
        if NumberSequence.Range('NB9412', 100) = 0 then;
    end;

    [Test]
    procedure B2_LeftOut()
    begin
        if NumberSequence.Range('NB9412', 100) = 0 then;
    end;

    [Test]
    procedure B3_LeftOut()
    begin
        if NumberSequence.Range('NB9412', 100) = 0 then;
    end;

    [Test]
    procedure B4_LeftOut()
    begin
        if NumberSequence.Range('NB9412', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9412') <> 103) or (NumberSequence.Next('NB9412') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54613 "NB94 Only The Last One"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9413', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9413') <> 103) or (NumberSequence.Next('NB9413') <> 104) then
            Error('not the last number');
    end;

    [Test]
    procedure Zz_LeftOut()
    begin
    end;
}

codeunit 54614 "NB94 None Left Out"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9414', 3, false) = 0 then;
    end;

    [Test]
    procedure B_Draws()
    begin
        if NumberSequence.Next('NB9414', false) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9414', false) <> 104) or (NumberSequence.Next('NB9414', false) <> 105) then
            Error('not the last number');
    end;
}

codeunit 54615 "NB94 Run"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9415', 3) = 0 then;
        Codeunit.Run(Codeunit::"NB94 Nothing");
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9415', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9415') <> 103) or (NumberSequence.Next('NB9415') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54616 "NB94 Run Between"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9416', 3) = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9416', 100) = 0 then;
    end;

    [Test]
    procedure C_Runs()
    begin
        Codeunit.Run(Codeunit::"NB94 Nothing");
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9416') <> 103) or (NumberSequence.Next('NB9416') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54617 "NB94 Trapped Error"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9417', 3) = 0 then;
        asserterror Error('trapped');
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9417', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9417') <> 103) or (NumberSequence.Next('NB9417') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54618 "NB94 Report"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9418', 3) = 0 then;
        Report.Run(Report::"NB94 Nothing", false);
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9418', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9418') <> 103) or (NumberSequence.Next('NB9418') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54619 "NB94 AutoRollback Before"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_Empty()
    begin
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9419', 100) = 0 then;
    end;

    [Test]
    procedure C_Draws()
    begin
        if NumberSequence.Range('NB9419', 3) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9419') <> 103) or (NumberSequence.Next('NB9419') <> 104) then
            Error('not the last number');
    end;
}

codeunit 54620 "NB94 Restart"
{
    Subtype = Test;

    [Test]
    procedure A_Restarts()
    begin
        NumberSequence.Restart('NB9420', 500);
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9420', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9420') <> 0) or (NumberSequence.Next('NB9420') <> 1) then
            Error('not the last number');
    end;
}

codeunit 54621 "NB94 Delete"
{
    Subtype = Test;

    [Test]
    procedure A_Deletes()
    begin
        NumberSequence.Delete('NB9421');
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9421', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9421') <> 0) or (NumberSequence.Next('NB9421') <> 1) then
            Error('not the last number');
    end;
}

codeunit 54622 "NB94 Trap Between Draws"
{
    Subtype = Test;

    [Test]
    procedure A_Draws()
    begin
        if NumberSequence.Range('NB9422', 3) = 0 then;
        asserterror Error('x');
        if NumberSequence.Next('NB9422') = 0 then;
    end;

    [Test]
    procedure Draws_LeftOut()
    begin
        if NumberSequence.Range('NB9422', 100) = 0 then;
    end;

    [Test]
    procedure Z_Reads()
    begin
        if (NumberSequence.Current('NB9422') <> 104) or (NumberSequence.Next('NB9422') <> 105) then
            Error('not the last number');
    end;
}

codeunit 54623 "NB94 Isolated Storage"
{
    Subtype = Test;

    [Test]
    procedure A_Sets()
    begin
        Commit();
        IsolatedStorage.Set('NB94', 'changed', DataScope::Module);
    end;

    [Test]
    procedure B_LeftOut()
    begin
    end;

    [Test]
    procedure Z_Reads()
    var
        Value: Text;
    begin
        IsolatedStorage.Get('NB94', DataScope::Module, Value);
        if Value <> 'before' then
            Error('not put back');
    end;
}

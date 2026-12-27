codeunit 50233 "CT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Served_First_Count_Then_FindFirst_Then_FindLast_Raise_And_Count_Again_Does_Not()
    var
        T_count: Record "CT count";
    begin
        T_count.Id := 1;
        T_count.Insert();
        Commit();
        Check('raised raised raised set', Start('count') + ' ' + Start('first') + ' ' + Start('last') + ' ' + Start('count'));
    end;

    [Test]
    procedure Served_FindFirst_With_No_Count_Before()
    var
        T_only_first: Record "CT only-first";
    begin
        T_only_first.Id := 1;
        T_only_first.Insert();
        Commit();
        Check('raised', Start('only-first'));
    end;

    [Test]
    procedure Served_FindLast_With_No_Count_Before()
    var
        T_only_last: Record "CT only-last";
    begin
        T_only_last.Id := 1;
        T_only_last.Insert();
        Commit();
        Check('raised', Start('only-last'));
    end;

    [Test]
    procedure Served_RecordRef_Count_As_The_First_Read()
    var
        T_recref: Record "CT recref";
    begin
        T_recref.Id := 1;
        T_recref.Insert();
        Commit();
        Check('raised', Start('recref'));
    end;

    [Test]
    procedure Served_Read_Of_The_Empty_Table_Before_Its_First_Row()
    var
        T_empty_before: Record "CT empty-before";
    begin
        if T_empty_before.IsEmpty() then;
        T_empty_before.Id := 1;
        T_empty_before.Insert();
        Commit();
        Check('raised', Start('empty-before'));
    end;

    [Test]
    procedure Served_FindSet_Of_A_Row()
    var
        T_findset_row: Record "CT findset-row";
    begin
        T_findset_row.Id := 1;
        T_findset_row.Insert();
        Commit();
        Check('raised', Start('findset-row'));
    end;

    [Test]
    procedure Access_Before_The_Read_A_Modify_Keeps_The_Set()
    var
        T_modify: Record "CT modify";
    begin
        T_modify.Id := 1;
        T_modify.Insert();
        Commit();
        T_modify.Val := 2;
        T_modify.Modify();
        Commit();
        Check('set', Start('modify'));
    end;

    [Test]
    procedure Table_Emptied_And_Filled_Again_Keeps_The_Set()
    var
        T_emptied: Record "CT emptied";
    begin
        T_emptied.Id := 1;
        T_emptied.Insert();
        Commit();
        T_emptied.DeleteAll();
        T_emptied.Id := 1;
        T_emptied.Insert();
        Commit();
        Check('set', Start('emptied'));
    end;

    [Test]
    procedure Access_Before_The_Read_A_Get_Of_No_Row_Keeps_The_Set()
    var
        T_miss_before: Record "CT miss-before";
    begin
        T_miss_before.Id := 1;
        T_miss_before.Insert();
        Commit();
        if T_miss_before.Get(2) then;
        Check('set', Start('miss-before'));
    end;

    [Test]
    procedure Access_Before_The_Read_The_Test_Counted_It_Keeps_The_Set()
    var
        T_test_read: Record "CT test-read";
    begin
        T_test_read.Id := 1;
        T_test_read.Insert();
        Commit();
        if T_test_read.Count() = 1 then;
        Check('set', Start('test-read'));
    end;

    [Test]
    procedure CalcFields_Count_Keeps_The_Set()
    var
        T_calc: Record "CT calc";
    begin
        T_calc.Id := 1;
        T_calc.Insert();
        Commit();
        Check('set', Start('calc'));
    end;

    [Test]
    procedure Count_After_A_CalcFields_Keeps_The_Set()
    var
        T_calc_count: Record "CT calc-count";
    begin
        T_calc_count.Id := 1;
        T_calc_count.Insert();
        Commit();
        Check('set', Start('calc-count'));
    end;

    [Test]
    procedure FindSet_Of_No_Row_Keeps_The_Set()
    begin
        Check('set', Start('findset-none'));
    end;

    [Test]
    procedure Filtered_Count_Keeps_The_Set()
    var
        T_filtered: Record "CT filtered";
    begin
        T_filtered.Id := 1;
        T_filtered.Insert();
        Commit();
        Check('set', Start('filtered'));
    end;

    [Test]
    procedure Row_Written_By_An_Earlier_Codeunit_Keeps_The_Set()
    begin
        Check('set', Start('earlier-row'));
    end;

    [Test]
    procedure Read_In_A_Later_Codeunit_Keeps_The_Set()
    begin
        Check('set', Start('earlier-read'));
    end;

    [Test]
    procedure Served_Sleep_Without_Timeout_Goes_On()
    var
        T_sleep: Record "CT sleep";
    begin
        T_sleep.Id := 1;
        T_sleep.Insert();
        Commit();
        Check('raised', Start('sleep'));
    end;

    [Test]
    procedure Sleep_With_A_Timeout_Keeps_The_Set()
    var
        T_sleep_timeout: Record "CT sleep-timeout";
        Id: Integer;
        Ran: Boolean;
    begin
        T_sleep_timeout.Id := 1;
        T_sleep_timeout.Insert();
        Commit();
        Arm('sleep-timeout');
        Ran := StartSession(Id, Codeunit::"CT Started", 60000);
        Check('set', Done(Ran));
    end;

    local procedure Start(What: Text[30]): Text
    var
        Id: Integer;
        Ran: Boolean;
    begin
        Arm(What);
        Ran := StartSession(Id, Codeunit::"CT Started");
        exit(Done(Ran));
    end;

    local procedure Arm(What: Text[30])
    var
        Setup: Record "CT Arm";
    begin
        Setup.DeleteAll();
        Setup.Id := 1;
        Setup.What := What;
        Setup.Insert();
        Commit();
    end;

    local procedure Done(Ran: Boolean): Text
    var
        Setup: Record "CT Arm";
    begin
        Setup.DeleteAll();
        Commit();
        if Ran then
            exit('set');
        exit('raised');
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('%1 expected, %2 found', Expected, Actual);
    end;
}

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

    // Matrix A_NO_CN: no read came before.
    [Test]
    procedure A_Write_Is_No_Read_So_The_First_Count_Raises()
    var
        T: Record "CT modify";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        T.Val := 2;
        T.Modify();
        Commit();
        Check('raised', Start('modify'));
    end;

    // No cell has a DeleteAll of a table that held a row: the runner keeps main's answer.
    [Test]
    procedure Table_Emptied_And_Filled_Again_Keeps_The_Set()
    var
        T: Record "CT emptied";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        T.DeleteAll();
        T.Id := 1;
        T.Insert();
        Commit();
        Check('set', Start('emptied'));
    end;

    // Matrix A_GM_CN.
    [Test]
    procedure A_Count_After_A_Get_Of_No_Row_Raises()
    var
        T: Record "CT miss-before";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Get(2) then;
        Check('raised', Start('miss-before'));
    end;

    // Matrix A_CN_CN.
    [Test]
    procedure The_Same_Count_Again_Keeps_The_Set()
    var
        T: Record "CT test-read";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Count() = 1 then;
        Check('set', Start('test-read'));
    end;

    // Corpus Read_CALC_U: BC raises, the runner keeps main's answer (issue 12172).
    [Test]
    procedure A_First_CalcFields_Raises()
    var
        T_calc: Record "CT calc";
    begin
        T_calc.Id := 1;
        T_calc.Insert();
        Commit();
        Check('raised', Start('calc'));
    end;

    // The CalcFields raises in BC already; the runner keeps main's answer.
    [Test]
    procedure A_Count_After_A_CalcFields_Raises()
    var
        T_calc_count: Record "CT calc-count";
    begin
        T_calc_count.Id := 1;
        T_calc_count.Insert();
        Commit();
        Check('raised', Start('calc-count'));
    end;

    // Matrix D_EMPTY1_FS: BC raises, the runner keeps main's answer (issue 12172).
    [Test]
    procedure FindSet_Of_A_Never_Written_Table_Raises()
    begin
        Check('raised', Start('findset-none'));
    end;

    // Matrix C_KEEP_CN.
    [Test]
    procedure A_Filtered_Count_After_A_Plain_Count_Raises()
    var
        T: Record "CT filtered";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Count() = 1 then;
        Check('raised', Start('filtered'));
    end;

    // No cell has a row an earlier codeunit wrote: the runner keeps main's answer.
    [Test]
    procedure A_Row_Written_By_An_Earlier_Codeunit_Keeps_The_Set()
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

    // Matrix A_CN_IE.
    [Test]
    procedure IsEmpty_After_A_Count_Keeps_The_Set()
    var
        T: Record "CT ie-after-count";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Count() = 1 then;
        Check('set', Start('ie-after-count'));
    end;

    // Matrix A_FN_FF.
    [Test]
    procedure FindFirst_After_A_FindSet_Read_To_Its_End_Keeps_The_Set()
    var
        T: Record "CT fetched";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.FindSet() then
            repeat
            until T.Next() = 0;
        Check('set', Start('fetched'));
    end;

    // Matrix A_FS_FF.
    [Test]
    procedure FindFirst_After_A_FindSet_With_No_Next_Raises()
    var
        T: Record "CT open-set";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.FindSet() then;
        Check('raised', Start('open-set'));
    end;

    // Matrix A_GT_GT.
    [Test]
    procedure The_Same_Get_Again_Keeps_The_Set()
    var
        T: Record "CT get-twice";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Get(1) then;
        Check('set', Start('get-twice'));
    end;

    // Matrix D_MOD_CN.
    [Test]
    procedure A_Count_After_A_Committed_Modify_Raises()
    var
        T: Record "CT modified-between";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Count() = 1 then;
        T.Val := 2;
        T.Modify();
        Commit();
        Check('raised', Start('modified-between'));
    end;

    // Matrix D_INS_GT.
    [Test]
    procedure A_Get_After_A_Committed_Insert_Of_Another_Row_Keeps_The_Set()
    var
        T: Record "CT other-row";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Get(1) then;
        T.Id := 2;
        T.Insert();
        Commit();
        Check('set', Start('other-row'));
    end;

    // Corpus Read_FISEMPTY_U.
    [Test]
    procedure IsEmpty_Through_A_RecordRef_After_IsEmpty_Keeps_The_Set()
    var
        T: Record "CT recref-empty";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.IsEmpty() then;
        Check('set', Start('recref-empty'));
    end;

    // Matrix F_LOGIN_1_CN_NO.
    [Test]
    procedure A_First_Count_In_OnAfterLogin_Keeps_The_Set()
    var
        T: Record "CT login";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        Check('set', Start('login'));
    end;

    // Corpus Virtual_INT: a computed table starts nothing, the first read too.
    [Test]
    procedure A_First_FindSet_Of_A_Virtual_Table_Keeps_The_Set()
    begin
        Check('set', Start('virtual'));
    end;

    // Corpus "LT CTX Tests" Later_S_NU: a Get of AllObj starts nothing at Snapshot.
    [Test]
    procedure A_Get_Of_AllObj_At_Snapshot_Keeps_The_Set()
    begin
        Check('set', Start('allobj-snapshot'));
    end;

    // A standalone probe: a Get of Integer starts nothing at Browse.
    [Test]
    procedure A_Get_Of_Integer_At_Browse_Keeps_The_Set()
    begin
        Check('set', Start('int-browse'));
    end;

    // A FindSet of a computed table starts nothing (corpus Virtual_INT), so the caught set takes effect. The runner does not know
    // how a caught set is used, so it flags the test.
    [Test]
    procedure A_Set_Caught_By_A_Try_Function_Is_Flagged()
    begin
        Check('set', Start('try-set'));
    end;

    // Main's answer: the first filtered Count of User is not known to be the first on the server. BC raises on it when it
    // is (corpus Table_USER, OWN_USER_CN; issue 12221). The same Count again is OWN_USER_CN_AGAIN.
    [Test]
    procedure A_First_Count_Of_User_With_A_Filter_Keeps_The_Set()
    begin
        Check('set set', Start('user') + ' ' + Start('user'));
    end;

    // Corpus Table_SESSION.
    [Test]
    procedure Every_Read_Of_Active_Session_Raises()
    begin
        Check('raised raised', Start('session') + ' ' + Start('session'));
    end;

    // Corpus Kind_AUTO.
    [Test]
    procedure A_Table_With_AutoIncrement_Is_Read_Like_Any_Other()
    var
        T: Record "CT auto";
    begin
        T.Insert(true);
        Commit();
        Check('raised set', Start('auto') + ' ' + Start('auto'));
    end;

    // Corpus RowLimit_PLAIN1024.
    [Test]
    procedure FindFirst_After_A_FindSet_Of_1024_Rows_Keeps_The_Set()
    var
        T: Record "CT rows-1024";
        N: Integer;
    begin
        for N := 1 to 1024 do begin
            T.Id := N;
            T.Val := N;
            T.Insert();
        end;
        Commit();
        T.SetFilter(Val, '<>%1', -1);
        if T.FindSet() then
            repeat
            until T.Next() = 0;
        Commit();
        Check('set', Start('rows-1024'));
    end;

    // Corpus RowLimit_PLAIN1025.
    [Test]
    procedure FindFirst_After_A_FindSet_Of_1025_Rows_Raises()
    var
        T: Record "CT rows-1025";
        N: Integer;
    begin
        for N := 1 to 1025 do begin
            T.Id := N;
            T.Val := N;
            T.Insert();
        end;
        Commit();
        T.SetFilter(Val, '<>%1', -1);
        if T.FindSet() then
            repeat
            until T.Next() = 0;
        Commit();
        Check('raised', Start('rows-1025'));
    end;

    // Corpus "LT CTX Server Cache Tests": a filtered IsEmpty after a plain Count.
    [Test]
    procedure A_Filtered_IsEmpty_After_A_Plain_Count_Raises()
    var
        T: Record "CT filtered-ie";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Count() = 1 then;
        Check('raised', Start('filtered-ie'));
    end;

    // Corpus "LT CTX Server Cache Tests": a FindFirst filtered to the row of an earlier Get.
    [Test]
    procedure A_FindFirst_Filtered_To_The_Row_Of_A_Get_Keeps_The_Set()
    var
        T: Record "CT get-first";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        if T.Get(1) then;
        Check('set', Start('get-first'));
    end;

    // Corpus Raise_INIT_FUNC.
    [Test]
    procedure A_First_Count_In_OnAfterInitialization_Raises()
    var
        T: Record "CT init";
    begin
        T.Id := 1;
        T.Insert();
        Commit();
        Check('raised', Start('init'));
    end;

    // Last: the runner refuses this StartSession under Disabled test isolation, which marks the tests after it.
    [Test]
    procedure Sleep_With_A_Timeout_Keeps_The_Set()
    var
        T_sleep_timeout: Record "CT sleep-timeout";
        Id: Integer;
        Ran: Boolean;
        Timeout: Duration;
    begin
        T_sleep_timeout.Id := 1;
        T_sleep_timeout.Insert();
        Commit();
        Arm('sleep-timeout');
        Timeout := 60000;
        Ran := StartSession(Id, Codeunit::"CT Started", Timeout);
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

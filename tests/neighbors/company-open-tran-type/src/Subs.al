// The company-open subscriber of the app under test: it makes the read the armed case names, then sets the type to Update.
// The Commit after its own Get gives each case a transaction that no read has started.
// The set raises only where the read started the transaction; the error makes StartSession return false.
codeunit 50231 "CT Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "CT Arm";
        Ref: RecordRef;
        T_count: Record "CT count";
        T_only_first: Record "CT only-first";
        T_only_last: Record "CT only-last";
        T_recref: Record "CT recref";
        T_empty_before: Record "CT empty-before";
        T_modify: Record "CT modify";
        T_emptied: Record "CT emptied";
        T_miss_before: Record "CT miss-before";
        T_calc: Record "CT calc";
        T_calc_count: Record "CT calc-count";
        T_findset_row: Record "CT findset-row";
        T_findset_none: Record "CT findset-none";
        T_filtered: Record "CT filtered";
        T_test_read: Record "CT test-read";
        T_sleep_timeout: Record "CT sleep-timeout";
        T_sleep: Record "CT sleep";
        T_earlier_row: Record "CT earlier-row";
        T_earlier_read: Record "CT earlier-read";
        T_ie_after_count: Record "CT ie-after-count";
        T_fetched: Record "CT fetched";
        T_open_set: Record "CT open-set";
        T_get_twice: Record "CT get-twice";
        T_modified_between: Record "CT modified-between";
        T_other_row: Record "CT other-row";
        T_auto: Record "CT auto";
        T_rows1024: Record "CT rows-1024";
        T_rows1025: Record "CT rows-1025";
        T_filtered_ie: Record "CT filtered-ie";
        T_get_first: Record "CT get-first";
        Numbers: Record Integer;
        Users: Record User;
        Sessions: Record "Active Session";
        Objects: Record AllObj;
    begin
        if not Arm.Get(1) then
            exit;
        if (Arm.What = 'login') or (Arm.What = 'init') then
            exit;
        Commit();
        case Arm.What of
            'count':
                if T_count.Count() = 1 then;
            'first':
                if T_count.FindFirst() then;
            'last':
                if T_count.FindLast() then;
            'only-first':
                if T_only_first.FindFirst() then;
            'only-last':
                if T_only_last.FindLast() then;
            'recref':
                begin Ref.Open(Database::"CT recref"); if Ref.Count() = 1 then; end;
            'empty-before':
                if T_empty_before.Count() = 1 then;
            'modify':
                if T_modify.Count() = 1 then;
            'emptied':
                if T_emptied.Count() = 1 then;
            'miss-before':
                if T_miss_before.Count() = 1 then;
            'calc':
                begin Arm.CalcFields(Cnt); end;
            'calc-count':
                begin Arm.CalcFields(CntLater); if T_calc_count.Count() = 1 then; end;
            'findset-row':
                if T_findset_row.FindSet() then;
            'findset-none':
                if T_findset_none.FindSet() then;
            'filtered':
                begin T_filtered.SetRange(Val, 0); if T_filtered.Count() = 1 then; end;
            'test-read':
                if T_test_read.Count() = 1 then;
            'sleep-timeout':
                begin Sleep(1); if T_sleep_timeout.Count() = 1 then; end;
            'sleep':
                begin Sleep(1); if T_sleep.Count() = 1 then; end;
            'earlier-row':
                if T_earlier_row.Count() = 1 then;
            'earlier-read':
                if T_earlier_read.Count() = 1 then;
            'ie-after-count':
                if T_ie_after_count.IsEmpty() then;
            'fetched':
                if T_fetched.FindFirst() then;
            'open-set':
                if T_open_set.FindFirst() then;
            'get-twice':
                if T_get_twice.Get(1) then;
            'modified-between':
                if T_modified_between.Count() = 1 then;
            'other-row':
                if T_other_row.Get(1) then;
            'recref-empty':
                begin Ref.Open(Database::"CT recref-empty"); if Ref.IsEmpty() then; end;
            'virtual':
                begin Numbers.SetRange(Number, 7720, 7722); if Numbers.FindSet() then; end;
            'user':
                begin Users.SetFilter("User Name", '<>%1', 'ct-neighbor'); if Users.Count() = 1 then; end;
            'session':
                begin Sessions.SetFilter("Client Computer Name", '<>%1', 'ct-neighbor'); if Sessions.Count() = 1 then; end;
            'auto':
                if T_auto.Count() = 1 then;
            'rows-1024':
                begin T_rows1024.SetFilter(Val, '<>%1', -1); if T_rows1024.FindFirst() then; end;
            'rows-1025':
                begin T_rows1025.SetFilter(Val, '<>%1', -1); if T_rows1025.FindFirst() then; end;
            'filtered-ie':
                begin T_filtered_ie.SetRange(Val, 0); if T_filtered_ie.IsEmpty() then; end;
            'get-first':
                begin T_get_first.SetRange(Id, 1); if T_get_first.FindFirst() then; end;
            'allobj-snapshot':
                begin CurrentTransactionType(TransactionType::Snapshot); if Objects.Get(Objects."Object Type"::Codeunit, Codeunit::"CT Started") then; end;
            'int-browse':
                begin CurrentTransactionType(TransactionType::Browse); if Numbers.Get(7720) then; end;
            'try-set':
                begin Numbers.SetRange(Number, 7720, 7722); if Numbers.FindSet() then; if TrySetUpdate() then; end;
        end;
        CurrentTransactionType(TransactionType::Update);
    end;

    [TryFunction]
    local procedure TrySetUpdate()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    // Raised inside the company open, before or after the subscriber above, which leaves this case alone.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Arm: Record "CT Arm";
        T_init: Record "CT init";
    begin
        if not Arm.Get(1) then
            exit;
        if Arm.What <> 'init' then
            exit;
        Commit();
        if T_init.Count() = 1 then;
        CurrentTransactionType(TransactionType::Update);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Arm: Record "CT Arm";
        T_login: Record "CT login";
    begin
        if not Arm.Get(1) then
            exit;
        if Arm.What <> 'login' then
            exit;
        if T_login.Count() = 1 then;
        CurrentTransactionType(TransactionType::Update);
    end;
}

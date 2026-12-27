// The company-open subscriber of the app under test: it makes the read the armed case names, then sets the type to Update.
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
    begin
        if not Arm.Get(1) then
            exit;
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
        end;
        CurrentTransactionType(TransactionType::Update);
    end;
}

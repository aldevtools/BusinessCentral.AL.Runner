// A store with a report variable, no page and no Dialog: the shape the shared-instance rule serves.
interface "NCA Clearer"
{
    procedure DoClear();
}

codeunit 78640 "NCA Publisher"
{
    procedure Raise(var Hits: Integer)
    begin
        OnHit(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnHit(var Hits: Integer)
    begin
    end;
}

codeunit 78642 "NCA Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NCA Publisher", OnHit, '', false, false)]
    local procedure Hit(var Hits: Integer)
    begin
        Hits += 1;
    end;
}

report 78656 "NCA Var Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NCA Row")
        {
        }
    }

    var
        TempRow: Record "NCA Row" temporary;
        Sub: Codeunit "NCA Subscriber";
        Clearer: Interface "NCA Clearer";
        HasClearer: Boolean;
        Num: Integer;

    trigger OnPreReport()
    begin
        if HasClearer then
            Clearer.DoClear();
    end;

    procedure Write()
    begin
        Num := 5;
        TempRow.No := 1;
        if TempRow.Insert() then;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('num=%1 rows=%2', Num, TempRow.Count()));
    end;

    procedure Give(var Outside: Record "NCA Row" temporary)
    begin
        Outside.Copy(TempRow, true);
    end;

    procedure Bind()
    begin
        BindSubscription(Sub);
    end;

    procedure CallBack(NewClearer: Interface "NCA Clearer")
    begin
        Write();
        NewClearer.DoClear();
        if TempRow.Count() = 0 then
            Error('the temporary record is empty');
    end;

    procedure CallBackNoUse(NewClearer: Interface "NCA Clearer")
    begin
        Write();
        NewClearer.DoClear();
    end;

    procedure SetClearer(NewClearer: Interface "NCA Clearer")
    begin
        Clearer := NewClearer;
        HasClearer := true;
    end;
}

report 78657 "NCA Numbers Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    var
        Num: Integer;

    procedure CallBack(Clearer: Interface "NCA Clearer"): Integer
    begin
        Num := 7;
        Clearer.DoClear();
        Num += 1;
        exit(Num);
    end;
}

codeunit 78643 "NCA Var Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Rp: Report "NCA Var Report";

    procedure Keep()
    begin
        TempRow.No := 1;
        if TempRow.Insert() then;
    end;

    procedure Use()
    begin
        Keep();
        Rp.Write();
    end;

    procedure View()
    var
        R: Record "NCA Row";
    begin
        Use();
        R.SetRange(No, 1, 5);
        Rp.SetTableView(R);
    end;

    procedure RunIt()
    begin
        Use();
        Rp.Run();
    end;

    procedure RunModalIt()
    begin
        Use();
        Rp.RunModal();
    end;

    procedure ExecuteIt()
    begin
        Use();
        Rp.Execute('');
    end;

    procedure RunWithRequestPage()
    begin
        Use();
        Rp.UseRequestPage(true);
        Rp.Run();
    end;

    procedure Share(var Outside: Record "NCA Row" temporary)
    begin
        Use();
        Rp.Give(Outside);
    end;

    procedure Bind()
    begin
        Keep();
        Rp.Bind();
    end;

    procedure CallBack(Clearer: Interface "NCA Clearer")
    begin
        Keep();
        Rp.CallBack(Clearer);
    end;

    procedure CallBackNoUse(Clearer: Interface "NCA Clearer")
    begin
        Keep();
        Rp.CallBackNoUse(Clearer);
    end;

    procedure RunCallingBack(Clearer: Interface "NCA Clearer")
    begin
        Keep();
        Rp.SetClearer(Clearer);
        Rp.Run();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('store=%1 %2', TempRow.Count(), Rp.State()));
    end;
}

codeunit 78644 "NCA Var Array Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Rps: array[2] of Report "NCA Var Report";

    procedure Use()
    begin
        TempRow.No := 1;
        if TempRow.Insert() then;
        Rps[1].Write();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('store=%1 %2', TempRow.Count(), Rps[1].State()));
    end;
}

codeunit 78655 "NCA Numbers Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Rp: Report "NCA Numbers Report";

    procedure CallBack(Clearer: Interface "NCA Clearer"): Integer
    begin
        TempRow.No := 1;
        if TempRow.Insert() then;
        exit(Rp.CallBack(Clearer));
    end;
}

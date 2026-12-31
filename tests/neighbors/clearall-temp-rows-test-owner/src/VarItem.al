// A report whose data item trigger clears the store that holds it, while the report runs.
report 78658 "NCA Var Item Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NCA Row")
        {
            trigger OnAfterGetRecord()
            begin
                Clearer.DoClear();
            end;
        }
    }

    var
        TempRow: Record "NCA Row" temporary;
        Clearer: Interface "NCA Clearer";

    trigger OnPreReport()
    begin
        TempRow.No := 1;
        if TempRow.Insert() then;
    end;

    procedure SetClearer(NewClearer: Interface "NCA Clearer")
    begin
        Clearer := NewClearer;
    end;
}

codeunit 78658 "NCA Var Item Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Rp: Report "NCA Var Item Report";

    procedure RunItems(Clearer: Interface "NCA Clearer")
    var
        Row: Record "NCA Row";
    begin
        Row.No := 1;
        if Row.Insert() then;
        TempRow.No := 1;
        if TempRow.Insert() then;
        Rp.SetClearer(Clearer);
        Rp.Run();
    end;
}

codeunit 78656 "NCA Var Item Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Item Store";

    procedure DoClear()
    begin
        ClearAll();
    end;

    [Test]
    procedure VarRunningItemTrigger()
    begin
        asserterror Store.RunItems(this);
        if GetLastErrorText() <> 'The record is not open.' then
            Error('got %1', GetLastErrorText());
    end;
}

codeunit 78657 "NCA Var Item Clear Tests" implements "NCA Clearer"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Var Item Store";

    procedure DoClear()
    begin
        Clear(Store);
    end;

    // Clear of the store in the trigger keeps main's answer: the run goes on.
    [Test]
    procedure VarRunningItemTriggerClearStore()
    begin
        Store.RunItems(this);
    end;
}

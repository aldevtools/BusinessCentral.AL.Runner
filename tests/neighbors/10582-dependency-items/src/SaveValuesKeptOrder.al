// The data item cells of savevalues-taken-order.al (corpus pull request 2736, "RPT SVS Kept Order Tests" and "RPT SVS Sorted Item
// Tests"), and one shape left as on main: a stored order alone on a data item of a report extension.
table 50900 "NB SVO Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(ByGrp; Grp) { }
    }
}

report 50900 "NB SVO Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB SVO Row")
        {
            RequestFilterFields = "No.";

            trigger OnAfterGetRecord()
            begin
                Rows += Format("No.");
                if Mark() then
                    Rows += '*';
            end;
        }
        dataitem(Sorted; "NB SVO Row")
        {
            DataItemTableView = sorting(Grp) order(descending) where("No." = filter(< 3));

            trigger OnAfterGetRecord()
            begin
                Rows += '|' + Format("No.");
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Qty; Qty) { ApplicationArea = All; }
            }
        }
    }

    var
        Qty: Integer;
        Rows: Text;

    procedure GetRows() Result: Text
    begin
        Result := Rows;
        Rows := '';
    end;
}

table 50901 "NB SVO Other"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

report 50901 "NB SVO Extended"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Base; "NB SVO Row")
        {
            DataItemTableView = where("No." = filter(0));
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    procedure GetRows() Result: Text
    begin
        Result := Rows;
        Rows := '';
    end;

    protected var
        Rows: Text;
}

reportextension 50900 "NB SVO Ext" extends "NB SVO Extended"
{
    dataset
    {
        addafter(Base)
        {
            dataitem(Extra; "NB SVO Other")
            {
                trigger OnPreDataItem()
                begin
                    Rows += '|';
                end;

                trigger OnAfterGetRecord()
                begin
                    Rows += Format("No.");
                end;
            }
        }
    }
}

codeunit 50900 "NB Dependency Items Kept Order"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The caller's unfiltered view wins over a stored order, on the request page (cell ViewE_N_D_P, measured on a local BC 28.5;
    // corpus pull request 2736 holds the SaveAs form, ViewNoFilter_StoredDesc_SaveAs). It runs first: main does not see the DeleteAll of Store.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_CallersUnfilteredView_OverAStoredOrder()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Row.Reset();
        Saved.SetTableView(Row);
        Shows(Saved, true, '123|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure NoPage_NothingOfTheUserStored()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Store(Row);
        Shows(Saved, false, '123|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_FreshVariable_Descending()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_StoredAgainUnchanged_Descending()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Saved.GetRows();
        Store(Row);
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_CallersView_Marks()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        StoreMarked(Row);
        Row.Reset();
        Row.SetRange("No.", 2, 3);
        Saved.SetTableView(Row);
        Shows(Saved, true, '23|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure NoPage_FreshVariable_Descending()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Shows(Saved, false, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_UsedBeforeADeleteAll_Descending()
    var
        ObjectOptions: Record "Object Options";
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Saved.GetRows();
        ObjectOptions.SetRange("Object ID", Report::"NB SVO Saved");
        ObjectOptions.DeleteAll();
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_UsedBeforeAnotherStore_Descending()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Saved.GetRows();
        Row.Ascending(true);
        Store(Row);
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_FreshVariable_Marks()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        StoreMarked(Row);
        Shows(Saved, true, '123|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_FreshVariable_SetAscending()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.SetAscending("No.", false);
        Store(Row);
        Shows(Saved, true, '123|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure NoPage_FreshVariable_StoredKey()
    var
        Row: Record "NB SVO Row";
        Saved: Report "NB SVO Saved";
    begin
        Row.SetCurrentKey(Grp);
        Store(Row);
        Shows(Saved, false, '321|1|2');
    end;

    // Not measured: a stored order alone on a data item of a report extension, without the request page. The answer is main's.
    [Test]
    [HandlerFunctions('ExtPageHandler')]
    procedure NoPage_ExtensionItem_StoredOrderAlone()
    var
        Other: Record "NB SVO Other";
        Store: Report "NB SVO Extended";
        Saved: Report "NB SVO Extended";
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Other."No." := No;
            if Other.Insert() then;
        end;
        Other.Ascending(false);
        Store.SetTableView(Other);
        Store.RunModal();
        Commit();
        Saved.UseRequestPage(false);
        Saved.RunModal();
        if Saved.GetRows() <> '|123' then
            Error('unexpected rows');
    end;

    [RequestPageHandler]
    procedure ExtPageHandler(var RequestPage: TestRequestPage "NB SVO Extended")
    begin
        RequestPage.OK().Invoke();
    end;

    local procedure StoreMarked(var Row: Record "NB SVO Row")
    begin
        Add();
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Store(Row);
    end;

    // Each store starts with nothing stored, as the measured cells do.
    local procedure Store(var Row: Record "NB SVO Row")
    var
        ObjectOptions: Record "Object Options";
        Saved: Report "NB SVO Saved";
    begin
        ObjectOptions.SetRange("Object ID", Report::"NB SVO Saved");
        ObjectOptions.DeleteAll();
        Add();
        Saved.SetTableView(Row);
        Saved.RunModal();
        Commit();
    end;

    // "No." 1 has the highest Grp.
    local procedure Add()
    var
        Row: Record "NB SVO Row";
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Row."No." := No;
            Row.Grp := 4 - No;
            if Row.Insert() then;
        end;
        Commit();
    end;

    local procedure Shows(var Saved: Report "NB SVO Saved"; Page: Boolean; Expected: Text)
    var
        Rows: Text;
    begin
        Saved.UseRequestPage(Page);
        Commit();
        Saved.RunModal();
        Rows := Saved.GetRows();
        if Rows <> Expected then
            Error('%1, expected %2', Rows, Expected);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "NB SVO Saved")
    begin
        RequestPage.OK().Invoke();
    end;
}

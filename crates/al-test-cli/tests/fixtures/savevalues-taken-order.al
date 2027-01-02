// What a SaveValues report keeps of its data items (corpus pull request 2736, "RPT SVS Kept Order Tests"): the user's filters, the
// sort key and the direction, of the variable's first use. Marks are not kept.
table 50891 "SVO Row"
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

report 50891 "SVO Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "SVO Row")
        {
            RequestFilterFields = "No.";

            trigger OnAfterGetRecord()
            begin
                Rows += Format("No.");
                if Mark() then
                    Rows += '*';
            end;
        }
        dataitem(Sorted; "SVO Row")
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

codeunit 50891 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure NoPage_NothingOfTheUserStored()
    var
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
    begin
        Store(Row);
        Shows(Saved, false, '123|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_FreshVariable_Descending()
    var
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_StoredAgainUnchanged_Descending()
    var
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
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
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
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
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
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
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
    begin
        Row.Ascending(false);
        Store(Row);
        Saved.GetRows();
        ObjectOptions.SetRange("Object ID", Report::"SVO Saved");
        ObjectOptions.DeleteAll();
        Shows(Saved, true, '321|1|2');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Page_UsedBeforeAnotherStore_Descending()
    var
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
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
        Row: Record "SVO Row";
        Saved: Report "SVO Saved";
    begin
        StoreMarked(Row);
        Shows(Saved, true, '123|1|2');
    end;

    local procedure StoreMarked(var Row: Record "SVO Row")
    begin
        Add();
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Store(Row);
    end;

    // Each store starts with nothing stored, as the measured cells do: what a request page shows of a caller's unfiltered view
    // over a stored order is not measured.
    local procedure Store(var Row: Record "SVO Row")
    var
        ObjectOptions: Record "Object Options";
        Saved: Report "SVO Saved";
    begin
        ObjectOptions.SetRange("Object ID", Report::"SVO Saved");
        ObjectOptions.DeleteAll();
        Add();
        Saved.SetTableView(Row);
        Saved.RunModal();
        Commit();
    end;

    // "No." 1 has the highest Grp.
    local procedure Add()
    var
        Row: Record "SVO Row";
        No: Integer;
    begin
        for No := 1 to 3 do begin
            Row."No." := No;
            Row.Grp := 4 - No;
            if Row.Insert() then;
        end;
        Commit();
    end;

    local procedure Shows(var Saved: Report "SVO Saved"; Page: Boolean; Expected: Text)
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
    procedure PageHandler(var RequestPage: TestRequestPage "SVO Saved")
    begin
        RequestPage.OK().Invoke();
    end;
}

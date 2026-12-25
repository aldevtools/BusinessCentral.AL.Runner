// What a DeleteAll on the "Object Options" rows takes of the values the runner keeps outside them (al-vm
// `Session::saved_rows_deleted`). A report variable's save writes no row here. The "Keeps" rows are main's answer, unmeasured.
report 50880 "SVD Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Value; Value) { ApplicationArea = All; }
            }
        }
    }

    var
        Value: Text;
        DeleteInTheRun: Boolean;

    trigger OnPreReport()
    var
        ObjectOptions: Record "Object Options";
    begin
        if DeleteInTheRun then begin
            ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
            ObjectOptions.SetRange("Object ID", Report::"SVD Saved");
            ObjectOptions.DeleteAll();
        end;
    end;

    procedure DeleteWhileRunning()
    begin
        DeleteInTheRun := true;
    end;
}

codeunit 50880 "SVD DeleteAll Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        SetMode: Boolean;
        Seen: Text;

    local procedure Store(DeleteInTheRun: Boolean)
    var
        Saved: Report "SVD Saved";
    begin
        ClearOwnRows();
        SetMode := true;
        if DeleteInTheRun then
            Saved.DeleteWhileRunning();
        Saved.RunModal();
        Commit();
    end;

    local procedure ClearOwnRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVD Saved");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure NextRunShows(Expected: Text)
    begin
        SetMode := false;
        Seen := 'not read';
        Commit();
        Report.RunModal(Report::"SVD Saved");
        if Seen <> Expected then
            Error('page shows "%1", expected "%2"', Seen, Expected);
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_OwnRows_NextRunIsBlank()
    begin
        Store(false);
        ClearOwnRows();
        NextRunShows('');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_AllRows_NextRunIsBlank()
    var
        ObjectOptions: Record "Object Options";
    begin
        Store(false);
        ObjectOptions.DeleteAll();
        NextRunShows('');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_OtherReportsRows_Keeps()
    var
        ObjectOptions: Record "Object Options";
    begin
        Store(false);
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVD Saved" + 1);
        ObjectOptions.DeleteAll();
        NextRunShows('stored');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_WithASystemFieldFilter_Keeps()
    var
        ObjectOptions: Record "Object Options";
    begin
        Store(false);
        ObjectOptions.SetFilter(SystemCreatedAt, '..%1', CurrentDateTime());
        ObjectOptions.DeleteAll();
        NextRunShows('stored');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_InTheRunOfTheReport_Keeps()
    begin
        Store(true);
        NextRunShows('stored');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure DeleteAll_RolledBack_Keeps()
    begin
        Store(false);
        asserterror DeleteThenFail();
        NextRunShows('stored');
    end;

    local procedure DeleteThenFail()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.DeleteAll();
        Error('rolled back');
    end;

    [RequestPageHandler]
    procedure Handler(var RequestPage: TestRequestPage "SVD Saved")
    begin
        if SetMode then begin
            RequestPage.Value.SetValue('stored');
            RequestPage.OK().Invoke();
        end else begin
            Seen := RequestPage.Value.Value();
            RequestPage.Cancel().Invoke();
        end;
    end;
}

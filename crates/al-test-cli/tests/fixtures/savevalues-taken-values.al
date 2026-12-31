// A SaveValues report without an extension: a report variable that holds a stored value from its first use on.
report 50890 "SVT Saved"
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
                field(Qty; Qty) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Qty: Integer;
        Note: Text[30];
        Fail: Boolean;

    trigger OnPreReport()
    begin
        if Fail then
            Error('stop');
    end;

    procedure SetFail(NewFail: Boolean)
    begin
        Fail := NewFail;
    end;

    procedure GetQty(): Integer
    begin
        exit(Qty);
    end;

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;
}

table 50890 "SVT Blob"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Content; Blob) { }
    }
}

codeunit 50890 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Option Store,Read;
        Kept: Report "SVT Saved";
        KeptUnused: Report "SVT Saved";
        KeptPage: Report "SVT Saved";
        KeptEmpty: Report "SVT Saved";

    // First: no earlier test has stored a value.
    [Test]
    procedure NothingStored_RunWithoutPage()
    var
        Saved: Report "SVT Saved";
    begin
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same(Saved, 0);
        KeptEmpty.UseRequestPage(false);
        KeptEmpty.RunModal();
    end;

    [Test]
    procedure NothingStored_LaterGetter()
    begin
        Same(KeptEmpty, 0);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure UseRequestPage_RunModal()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure UseRequestPage_Execute()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.UseRequestPage(false);
        Saved.Execute('');
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure UseRequestPage_ExecuteLeavingTheFieldOut()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.UseRequestPage(false);
        Saved.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters name="SVT Saved" id="50890"><Options><Field name="Note">y</Field></Options></ReportParameters>');
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure UseRequestPage_SaveAs()
    var
        Saved: Report "SVT Saved";
        Blob: Record "SVT Blob";
        Output: OutStream;
    begin
        Store();
        Saved.UseRequestPage(false);
        Blob.Content.CreateOutStream(Output);
        if Saved.SaveAs('', ReportFormat::Xml, Output) then;
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure SetterOfTheOtherVariable_RunWithoutPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.SetNote('z');
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterUseRequestPage_RunModalWithPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.UseRequestPage(true);
        DeleteRows();
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterAGetter_RunModalWithPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.GetQty();
        DeleteRows();
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterASetter_RunModalWithPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.SetNote('z');
        DeleteRows();
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterUseRequestPage_RunWithoutPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.UseRequestPage(false);
        DeleteRows();
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterAGetter_RunWithoutPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.GetQty();
        DeleteRows();
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same(Saved, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure DeleteAll_AfterASetter_RunWithoutPage()
    var
        Saved: Report "SVT Saved";
    begin
        Store();
        Saved.SetNote('z');
        DeleteRows();
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same(Saved, 7);
    end;

    // `Kept` is a global of the codeunit, so a later test reads or runs the variable an earlier one started. Only a run that failed
    // can be started again (`report-variable-started-once`).
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Global_FailedRunWithoutPage()
    begin
        Store();
        Kept.UseRequestPage(false);
        Kept.SetFail(true);
        asserterror Kept.RunModal();
        Same(Kept, 7);
    end;

    [Test]
    procedure Global_LaterGetter()
    begin
        Same(Kept, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Global_NeverUsedExecute()
    begin
        Store();
        KeptUnused.Execute('');
    end;

    [Test]
    procedure Global_NeverUsedLaterGetter()
    begin
        Same(KeptUnused, 7);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Global_RunWithPageAfterDeleteAll()
    begin
        Store();
        KeptPage.GetQty();
        DeleteRows();
        KeptPage.RunModal();
    end;

    [Test]
    procedure Global_RunWithPageLaterGetter()
    begin
        Same(KeptPage, 7);
    end;

    // The failed `RunModal` of `Global_FailedRunWithoutPage` left a new instance, so this run shows the request page again: real BC
    // answers it so (cell S_Global2 of the probe for corpus PR 3103, assumption `report-run-modal-raised`).
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Global_LaterRunAfterDeleteAll()
    begin
        DeleteRows();
        Kept.SetFail(false);
        Kept.RunModal();
        Same(Kept, 7);
    end;

    // `Clear` gives a new instance that no raised run stands behind.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Global_ClearedThenGetter()
    begin
        Store();
        Clear(Kept);
        Same(Kept, 7);
    end;

    local procedure Store()
    var
        Saved: Report "SVT Saved";
    begin
        Mode := Mode::Store;
        Saved.RunModal();
        Commit();
        Mode := Mode::Read;
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVT Saved");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Same(var Saved: Report "SVT Saved"; Expected: Integer)
    begin
        if Saved.GetQty() <> Expected then
            Error('%1, expected %2', Saved.GetQty(), Expected);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SVT Saved")
    begin
        if Mode = Mode::Store then begin
            RequestPage.Qty.SetValue(7);
            RequestPage.OK().Invoke();
        end else
            RequestPage.Cancel().Invoke();
    end;
}

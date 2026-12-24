// A dependency app's report: one extension in this app; then one in the report's own app beside one in this app.
reportextension 50873 "SVX Dep Saved Ext" extends "SVX Dep Saved"
{
    requestpage { layout { addlast(Content) { field(Quantity; Quantity) { ApplicationArea = All; } } } }

    trigger OnPreReport()
    begin
    end;

    var
        Quantity: Integer;
}

reportextension 50874 "SVX Dep Two Ext" extends "SVX Dep Two"
{
    requestpage { layout { addlast(Content) { field(Quantity; Quantity) { ApplicationArea = All; } } } }

    trigger OnPreReport()
    begin
    end;

    var
        Quantity: Integer;
}

codeunit 50871 "SVX Dep Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('DepHandler')]
    procedure Refuses_Ok_IntegerSet_OnADependencyReport()
    begin
        Commit();
        Report.RunModal(Report::"SVX Dep Saved");
    end;

    [Test]
    [HandlerFunctions('TwoHandler')]
    procedure Refuses_Ok_IntegerSet_WithTwoExtensions()
    begin
        Commit();
        Report.RunModal(Report::"SVX Dep Two");
    end;

    [RequestPageHandler]
    procedure DepHandler(var RequestPage: TestRequestPage "SVX Dep Saved")
    begin
        RequestPage.Quantity.SetValue(7);
        RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TwoHandler(var RequestPage: TestRequestPage "SVX Dep Two")
    begin
        RequestPage.Quantity.SetValue(7);
        RequestPage.OK().Invoke();
    end;
}

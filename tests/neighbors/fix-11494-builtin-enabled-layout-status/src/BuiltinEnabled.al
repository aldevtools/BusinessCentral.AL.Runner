table 78940 "NB BE Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 78941 "NB BE List"
{
    PageType = List;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
}

page 78942 "NB BE Std"
{
    PageType = StandardDialog;
    layout { area(Content) { } }
}

page 78943 "NB BE Confirm"
{
    PageType = ConfirmationDialog;
}

report 78944 "NB BE Report"
{
    ProcessingOnly = true;
}

codeunit 78945 "NB BE Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'A';
        Row.Insert();
    end;

    // Pinned shape: a modal list on a row.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ModalListOnARow()
    begin
        Seed();
        Page.RunModal(Page::"NB BE List");
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure ModalListWithoutARow()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Page.RunModal(Page::"NB BE List");
    end;

    [Test]
    procedure TestPageOpenedByTheTest()
    var
        P: TestPage "NB BE List";
    begin
        Seed();
        P.OpenEdit();
        Require(P.OK().Enabled());
    end;

    [Test]
    [HandlerFunctions('StdHandler')]
    procedure ModalStandardDialog()
    begin
        Page.RunModal(Page::"NB BE Std");
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ModalConfirmationDialogYes()
    begin
        Page.RunModal(Page::"NB BE Confirm");
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPageOK()
    begin
        Report.RunModal(Report::"NB BE Report");
    end;

    local procedure Require(Value: Boolean)
    begin
        if not Value then
            Error('expected Yes');
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "NB BE List")
    begin
        Require(P.OK().Enabled());
    end;

    [ModalPageHandler]
    procedure StdHandler(var P: TestPage "NB BE Std")
    begin
        Require(P.OK().Enabled());
    end;

    [ModalPageHandler]
    procedure ConfirmHandler(var P: TestPage "NB BE Confirm")
    begin
        Require(P.Yes().Enabled());
    end;

    [RequestPageHandler]
    procedure RequestHandler(var P: TestRequestPage "NB BE Report")
    begin
        Require(P.OK().Enabled());
    end;
}

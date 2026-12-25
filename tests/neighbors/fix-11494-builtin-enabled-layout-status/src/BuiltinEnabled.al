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

page 78946 "NB BE Card"
{
    PageType = Card;
    SourceTable = "NB BE Row";
    layout { area(Content) { field("Code"; Rec."Code") { } } }
}

page 78947 "NB BE Trigger"
{
    PageType = List;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;
}

page 78948 "NB BE ReadOnly"
{
    PageType = List;
    SourceTable = "NB BE Row";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
}

page 78950 "NB BE Later Trigger"
{
    PageType = List;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.LookupMode(true);
    end;
}

page 78951 "NB BE Init Mode"
{
    PageType = List;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }

    trigger OnInit()
    begin
        CurrPage.LookupMode(true);
    end;
}

page 78952 "NB BE Find Nothing"
{
    PageType = List;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(false);
    end;
}

page 78953 "NB BE Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
}

page 78954 "NB BE Sheet No Insert"
{
    PageType = Worksheet;
    SourceTable = "NB BE Row";
    InsertAllowed = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
}

page 78955 "NB BE Sheet ReadOnly"
{
    PageType = Worksheet;
    SourceTable = "NB BE Row";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
}

page 78956 "NB BE Plain"
{
    SourceTable = "NB BE Row";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { } } } }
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

    // Pinned shape: the value of the static call is used.
    [Test]
    [HandlerFunctions('LookupListHandler')]
    procedure ModalListUsedOnARow()
    begin
        Seed();
        Require(Page.RunModal(Page::"NB BE List") = Action::LookupCancel);
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure ModalCardVariableWithoutLookupMode()
    var
        Card: Page "NB BE Card";
    begin
        Seed();
        Card.RunModal();
    end;

    [Test]
    [HandlerFunctions('ListNoCancelHandler')]
    procedure ModalListVariableWithoutARow()
    var
        Row: Record "NB BE Row";
        List: Page "NB BE List";
    begin
        Row.DeleteAll();
        List.RunModal();
    end;

    [Test]
    [HandlerFunctions('TriggerHandler')]
    procedure LookupModeSetOnOpenPage()
    begin
        Seed();
        Page.RunModal(Page::"NB BE Trigger");
    end;

    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure ModalListNotEditable()
    begin
        Seed();
        Page.RunModal(Page::"NB BE ReadOnly");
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
    [HandlerFunctions('FindNothingHandler')]
    procedure LookupListWhoseFindTriggerAnswersNoRow()
    var
        Row: Record "NB BE Row";
    begin
        Seed();
        Require(Page.RunModal(Page::"NB BE Find Nothing") <> Action::None);
    end;

    [ModalPageHandler]
    procedure FindNothingHandler(var P: TestPage "NB BE Find Nothing")
    begin
        asserterror Require(P.OK().Enabled());
        RequireNotFound();
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure EmptyWorksheetLookup()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Require(Page.RunModal(Page::"NB BE Sheet", Row) <> Action::None);
    end;

    [ModalPageHandler]
    procedure SheetHandler(var P: TestPage "NB BE Sheet")
    begin
        Require(P.OK().Enabled());
    end;

    [Test]
    [HandlerFunctions('SheetNoInsertHandler')]
    procedure EmptyWorksheetLookupWithoutInsert()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Require(Page.RunModal(Page::"NB BE Sheet No Insert", Row) <> Action::None);
    end;

    [ModalPageHandler]
    procedure SheetNoInsertHandler(var P: TestPage "NB BE Sheet No Insert")
    begin
        asserterror Require(P.OK().Enabled());
        RequireNotFound();
    end;

    [Test]
    [HandlerFunctions('SheetReadOnlyHandler')]
    procedure EmptyWorksheetLookupNotEditable()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Require(Page.RunModal(Page::"NB BE Sheet ReadOnly", Row) <> Action::None);
    end;

    [ModalPageHandler]
    procedure SheetReadOnlyHandler(var P: TestPage "NB BE Sheet ReadOnly")
    begin
        asserterror Require(P.OK().Enabled());
        RequireNotFound();
    end;

    [Test]
    [HandlerFunctions('PlainHandler')]
    procedure EmptyNoPageTypeLookup()
    var
        Row: Record "NB BE Row";
    begin
        Row.DeleteAll();
        Require(Page.RunModal(Page::"NB BE Plain", Row) <> Action::None);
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

    [Test]
    [HandlerFunctions('LaterHandler')]
    procedure LookupModeSetAgainByARowTrigger()
    var
        Row: Record "NB BE Row";
    begin
        Seed();
        Require(Page.RunModal(Page::"NB BE Later Trigger", Row) <> Action::None);
    end;

    [ModalPageHandler]
    procedure LaterHandler(var P: TestPage "NB BE Later Trigger")
    begin
        Require(P.OK().Enabled());
    end;

    [Test]
    [HandlerFunctions('InitHandler')]
    procedure LookupModeSetByOnInit()
    var
        Row: Record "NB BE Row";
    begin
        Seed();
        Require(Page.RunModal(Page::"NB BE Init Mode", Row) <> Action::None);
    end;

    [ModalPageHandler]
    procedure InitHandler(var P: TestPage "NB BE Init Mode")
    begin
        Require(P.OK().Enabled());
    end;

    [ModalPageHandler]
    procedure PlainHandler(var P: TestPage "NB BE Plain")
    begin
        asserterror Require(P.OK().Enabled());
        RequireNotFound();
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
    procedure LookupListHandler(var P: TestPage "NB BE List")
    begin
        Require(P.OK().Enabled());
        Require(P.Cancel().Enabled());
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NB BE Card")
    begin
        Require(P.OK().Enabled());
    end;

    [ModalPageHandler]
    procedure ListNoCancelHandler(var P: TestPage "NB BE List")
    begin
        Require(P.OK().Enabled());
        asserterror Require(P.Cancel().Enabled());
        RequireNotFound();
    end;

    [ModalPageHandler]
    procedure TriggerHandler(var P: TestPage "NB BE Trigger")
    begin
        Require(P.OK().Enabled());
        asserterror Require(P.Cancel().Enabled());
        RequireNotFound();
    end;

    [ModalPageHandler]
    procedure ReadOnlyHandler(var P: TestPage "NB BE ReadOnly")
    begin
        Require(P.OK().Enabled());
    end;

    local procedure RequireNotFound()
    begin
        if GetLastErrorCode() <> 'TestActionNotFound' then
            Error('expected TestActionNotFound, got %1', GetLastErrorCode());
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

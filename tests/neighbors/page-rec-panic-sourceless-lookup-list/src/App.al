table 50800 "PRP Row" { fields { field(1; Id; Integer) { } field(2; Msg; Text[30]) { } } keys { key(PK; Id) { } } }

page 50801 "PRP Sourceless List RO"
{
    PageType = List; Editable = false; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(NoteCtl; Note) { ApplicationArea = All; } } } }
    var Note: Text[30];
}

page 50802 "PRP Sourceless List Edit"
{
    PageType = List; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(NoteCtl; Note) { ApplicationArea = All; } } } }
    var Note: Text[30];
}

// One codeunit per test: a panic of the main binary stops the rest of its codeunit, so each shape shows its own result.
codeunit 50810 "PRP Lookup RO Ok"
{
    Subtype = Test;
    var Reply: Action;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List RO") begin Reply := Action::LookupOK; end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnlyList_RunModalResultUsed_HandlerOk() begin if Page.RunModal(Page::"PRP Sourceless List RO") = Action::LookupOK then; end;
}

codeunit 50811 "PRP Lookup RO Cancel"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List RO") begin end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnlyList_RunModalResultUsed_HandlerCancel() begin if Page.RunModal(Page::"PRP Sourceless List RO") = Action::LookupOK then; end;
}

codeunit 50812 "PRP Lookup RO Close"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List RO") begin Pg.Close(); end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnlyList_RunModalResultUsed_HandlerClose() begin if Page.RunModal(Page::"PRP Sourceless List RO") = Action::LookupOK then; end;
}

codeunit 50813 "PRP Lookup RO Rec"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List RO") begin end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnlyList_RunModalWithRecordResultUsed_HandlerCancel()
    var Row: Record "PRP Row";
    begin
        if Page.RunModal(Page::"PRP Sourceless List RO", Row) = Action::LookupOK then;
    end;
}

codeunit 50814 "PRP Lookup RO Discarded"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List RO") begin end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnlyList_RunModalResultDiscarded_HandlerCancel() begin Page.RunModal(Page::"PRP Sourceless List RO"); end;
}

codeunit 50815 "PRP Lookup Edit Ok"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var Pg: TestPage "PRP Sourceless List Edit") begin end;
    [Test] [HandlerFunctions('H')]
    procedure EditableList_RunModalResultUsed_HandlerCancel() begin if Page.RunModal(Page::"PRP Sourceless List Edit") = Action::LookupOK then; end;
}

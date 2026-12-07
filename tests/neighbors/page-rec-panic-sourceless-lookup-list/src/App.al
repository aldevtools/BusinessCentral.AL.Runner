// Sourceless List pages with an event log, as probed on BC 27.5, 28.5 and 29.0 (corpus probe PR cited in differences.tsv).
// Every test asserts the action value, the error or the event log it expects from BC; a test passes only when they match.
codeunit 50800 "PRP Log"
{
    SingleInstance = true;
    var Lines: Text; ModeText: Text;
    procedure Add(L: Text) begin Lines += L + ';'; end;
    procedure Dump(): Text begin exit(Lines); end;
    procedure Clr() begin Lines := ''; ModeText := ''; end;
    procedure SetMode(M: Text) begin ModeText := M; end;
    procedure Mode(): Text begin exit(ModeText); end;
    procedure Check(What: Text; Expected: Text; Actual: Text) begin if Expected <> Actual then Error('%1: expected [%2] actual [%3]', What, Expected, Actual); end;
}

table 50801 "PRP Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

page 50802 "PRP List Unset"
{
    PageType = List; ApplicationArea = All; UsageCategory = None; 
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    trigger OnOpenPage() begin Log.Add('U.page.OnOpenPage'); end;
    trigger OnClosePage() begin Log.Add('U.page.OnClosePage'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin Log.Add('U.page.OnQueryClosePage'); exit(true); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('U.page.OnAfterGetCurrRecord'); end;
    var Txt: Text; Log: Codeunit "PRP Log";
}

codeunit 50804 "PRP Subs Unset"
{
    var Log: Codeunit "PRP Log";

    [EventSubscriber(ObjectType::Page, Page::"PRP List Unset", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenPageEvent() begin Log.Add('U.OnOpenPageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List Unset", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosePageEvent() begin Log.Add('U.OnClosePageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List Unset", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryClosePageEvent() begin Log.Add('U.OnQueryClosePageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List Unset", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnAfterGetCurrRecordEvent() begin Log.Add('U.OnAfterGetCurrRecordEvent'); end;

}

page 50803 "PRP List False"
{
    PageType = List; ApplicationArea = All; UsageCategory = None; Editable = false; 
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    trigger OnOpenPage() begin Log.Add('F.page.OnOpenPage'); end;
    trigger OnClosePage() begin Log.Add('F.page.OnClosePage'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin Log.Add('F.page.OnQueryClosePage'); exit(true); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('F.page.OnAfterGetCurrRecord'); end;
    var Txt: Text; Log: Codeunit "PRP Log";
}

codeunit 50805 "PRP Subs False"
{
    var Log: Codeunit "PRP Log";

    [EventSubscriber(ObjectType::Page, Page::"PRP List False", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenPageEvent() begin Log.Add('F.OnOpenPageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List False", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosePageEvent() begin Log.Add('F.OnClosePageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List False", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryClosePageEvent() begin Log.Add('F.OnQueryClosePageEvent'); end;

    [EventSubscriber(ObjectType::Page, Page::"PRP List False", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnAfterGetCurrRecordEvent() begin Log.Add('F.OnAfterGetCurrRecordEvent'); end;

}

page 50806 "PRP List True" { PageType = List; Editable = true; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50807 "PRP List Insert" { PageType = List; InsertAllowed = false; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50808 "PRP Card Nosrc" { PageType = Card; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50809 "PRP Worksheet Nosrc" { PageType = Worksheet; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }

codeunit 50810 "PRP Unset RMId OK"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List Unset") begin Log.Add('handler U'); if Log.Mode() = 'OK' then P.OK().Invoke(); if Log.Mode() = 'Cancel' then P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalId_OK()
    begin
        Log.Clr(); Log.SetMode('OK');
        Act := Page.RunModal(Page::"PRP List Unset");
        Log.Check('action', 'LookupOK', Format(Act));
        Log.Check('log', 'U.page.OnOpenPage;U.OnOpenPageEvent;U.page.OnAfterGetCurrRecord;U.OnAfterGetCurrRecordEvent;handler U;U.page.OnQueryClosePage;U.OnQueryClosePageEvent;U.page.OnClosePage;U.OnClosePageEvent;', Log.Dump());
    end;
}

codeunit 50811 "PRP Unset RMId Cancel"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List Unset") begin Log.Add('handler U'); if Log.Mode() = 'OK' then P.OK().Invoke(); if Log.Mode() = 'Cancel' then P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalId_Cancel()
    begin
        Log.Clr(); Log.SetMode('Cancel');
        Act := Page.RunModal(Page::"PRP List Unset");
        Log.Check('action', 'LookupCancel', Format(Act));
        Log.Check('log', 'U.page.OnOpenPage;U.OnOpenPageEvent;U.page.OnAfterGetCurrRecord;U.OnAfterGetCurrRecordEvent;handler U;U.page.OnAfterGetCurrRecord;U.OnAfterGetCurrRecordEvent;U.page.OnQueryClosePage;U.OnQueryClosePageEvent;U.page.OnClosePage;U.OnClosePageEvent;', Log.Dump());
    end;
}

codeunit 50812 "PRP Unset RMUsed Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalUsed_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Act := Page.RunModal(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50813 "PRP Unset RMUsed WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalUsed_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Act := Page.RunModal(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50814 "PRP Unset RMStmt Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalStatement_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Page.RunModal(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50815 "PRP Unset RMStmt WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalStatement_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Page.RunModal(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50816 "PRP Unset RMInIf Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalInIf_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror if Page.RunModal(Page::"PRP List Unset", Row) = Action::LookupOK then;
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50817 "PRP Unset RMInIf WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunModalInIf_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror if Page.RunModal(Page::"PRP List Unset", Row) = Action::LookupOK then;
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50818 "PRP Unset RunStmt Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunStatement_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Page.Run(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50819 "PRP Unset RunStmt WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure Unset_RunStatement_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Page.Run(Page::"PRP List Unset", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50820 "PRP False RMId OK"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List False") begin Log.Add('handler F'); if Log.Mode() = 'OK' then P.OK().Invoke(); if Log.Mode() = 'Cancel' then P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModalId_OK()
    begin
        Log.Clr(); Log.SetMode('OK');
        Act := Page.RunModal(Page::"PRP List False");
        Log.Check('action', 'LookupOK', Format(Act));
        Log.Check('log', 'F.page.OnOpenPage;F.OnOpenPageEvent;F.page.OnAfterGetCurrRecord;F.OnAfterGetCurrRecordEvent;handler F;F.page.OnQueryClosePage;F.OnQueryClosePageEvent;F.page.OnClosePage;F.OnClosePageEvent;', Log.Dump());
    end;
}

codeunit 50821 "PRP False RMId Cancel"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List False") begin Log.Add('handler F'); if Log.Mode() = 'OK' then P.OK().Invoke(); if Log.Mode() = 'Cancel' then P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModalId_Cancel()
    begin
        Log.Clr(); Log.SetMode('Cancel');
        Act := Page.RunModal(Page::"PRP List False");
        Log.Check('action', 'LookupCancel', Format(Act));
        Log.Check('log', 'F.page.OnOpenPage;F.OnOpenPageEvent;F.page.OnAfterGetCurrRecord;F.OnAfterGetCurrRecordEvent;handler F;F.page.OnAfterGetCurrRecord;F.OnAfterGetCurrRecordEvent;F.page.OnQueryClosePage;F.OnQueryClosePageEvent;F.page.OnClosePage;F.OnClosePageEvent;', Log.Dump());
    end;
}

codeunit 50822 "PRP False RMUsed Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalUsed_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Act := Page.RunModal(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50823 "PRP False RMUsed WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalUsed_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Act := Page.RunModal(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50824 "PRP False RMStmt Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalStatement_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Page.RunModal(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50825 "PRP False RMStmt WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalStatement_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Page.RunModal(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50826 "PRP False RMInIf Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalInIf_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror if Page.RunModal(Page::"PRP List False", Row) = Action::LookupOK then;
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50827 "PRP False RMInIf WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunModalInIf_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror if Page.RunModal(Page::"PRP List False", Row) = Action::LookupOK then;
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50828 "PRP False RunStmt Empty"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunStatement_Empty()
    begin
        Log.Clr(); Log.SetMode('OK');
        asserterror Page.Run(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50829 "PRP False RunStmt WithRow"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [Test]
    procedure False_RunStatement_WithRow()
    begin
        Log.Clr(); Log.SetMode('OK');
        Row.Id := 7; Row.Insert(); asserterror Page.Run(Page::"PRP List False", Row);
        Log.Check('error', 'The table IDs do not match.', GetLastErrorText());
        Log.Check('code', 'TableIdMismatch', GetLastErrorCode());
        Log.Check('log', '', Log.Dump());
    end;
}

codeunit 50830 "PRP EditableTrue RMRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List True") begin end;
    [Test] [HandlerFunctions('H')]
    procedure EditableTrue_RunModalRec()
    begin
        Page.RunModal(Page::"PRP List True", Row);
    end;
}

codeunit 50831 "PRP InsertAllowedFalse RMRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List Insert") begin end;
    [Test] [HandlerFunctions('H')]
    procedure InsertAllowedFalse_RunModalRec()
    begin
        Page.RunModal(Page::"PRP List Insert", Row);
    end;
}

codeunit 50832 "PRP Card RMRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP Card Nosrc") begin end;
    [Test] [HandlerFunctions('H')]
    procedure Card_RunModalRec()
    begin
        Page.RunModal(Page::"PRP Card Nosrc", Row);
    end;
}

codeunit 50833 "PRP Worksheet RMRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP Worksheet Nosrc") begin end;
    [Test] [HandlerFunctions('H')]
    procedure Worksheet_RunModalRec()
    begin
        Page.RunModal(Page::"PRP Worksheet Nosrc", Row);
    end;
}

codeunit 50834 "PRP EditableTrue RunRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List True") begin end;
    [Test] [HandlerFunctions('H')]
    procedure EditableTrue_RunRec()
    begin
        Page.Run(Page::"PRP List True", Row);
    end;
}

codeunit 50835 "PRP ReadOnly RMIdDiscarded"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List False") begin end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnly_RunModalIdDiscarded()
    begin
        Page.RunModal(Page::"PRP List False");
    end;
}

codeunit 50836 "PRP ReadOnly RMZeroRec"
{
    Subtype = Test;
    var Log: Codeunit "PRP Log";
    var Row: Record "PRP Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRP List False") begin end;
    [Test] [HandlerFunctions('H')]
    procedure ReadOnly_RunModalZeroRec()
    begin
        Page.RunModal(0, Row);
    end;
}

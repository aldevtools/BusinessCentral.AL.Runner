// What a part's refusal or error does to the OK of a test-opened page, to Page.RunModal(0, Rec) and to TestField.Lookup()
// (corpus PR 2985, "LT MXS Close Matrix": TestOk_*, Run0_*, Field_*), and what Page.GetRecord gives after it.
table 78750 "NPC End Row"
{
    LookupPageId = "NPC End List";
    fields { field(1; Id; Integer) { } field(2; Link; Integer) { TableRelation = "NPC End Row".Id; ValidateTableRelation = false; } }
    keys { key(PK; Id) { } }
}

codeunit 78750 "NPC End Ctl"
{
    SingleInstance = true;
    var
        Ending: Text;

    procedure Arm(NewEnding: Text)
    begin
        Ending := NewEnding;
    end;

    procedure PartQuery(): Boolean
    begin
        if Ending = 'raise' then
            Error('PARTERR');
        if Ending = 'empty' then
            Error('');
        exit((Ending <> 'refuse') and (Ending <> 'refuseraise'));
    end;

    procedure PartSubscriber()
    begin
        if Ending = 'refuseraise' then
            Error('SUBERR');
    end;
}

codeunit 78752 "NPC End Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NPC End Part", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQuery(var AllowClose: Boolean)
    var
        Ctl: Codeunit "NPC End Ctl";
    begin
        Ctl.PartSubscriber();
    end;
}

page 78750 "NPC End Part"
{
    PageType = ListPart;
    SourceTable = "NPC End Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Ctl: Codeunit "NPC End Ctl";
    begin
        exit(Ctl.PartQuery());
    end;
}

page 78751 "NPC End Card"
{
    PageType = Card;
    SourceTable = "NPC End Row";
    layout { area(Content) { field(Id; Rec.Id) { } field(Link; Rec.Link) { } part(P; "NPC End Part") { } } }
}

page 78752 "NPC End List"
{
    PageType = List;
    SourceTable = "NPC End Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "NPC End Part") { } } }
}

page 78753 "NPC End Document"
{
    PageType = Document;
    SourceTable = "NPC End Row";
    layout { area(Content) { field(Id; Rec.Id) { } part(P; "NPC End Part") { } } }
}

codeunit 78751 "NPC End Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Arm(Ending: Text)
    var
        Row: Record "NPC End Row";
        Ctl: Codeunit "NPC End Ctl";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Insert();
        end;
        Commit();
        ClearLastError();
        Ctl.Arm(Ending);
    end;

    // First in the codeunit: no test that main refuses runs before it. BC gives row 1 here (runner issue 12511): main's
    // answer, the row the page is on, is kept.
    [Test]
    [HandlerFunctions('PickCatches')]
    procedure GetRecord_AfterRefusal()
    var
        List: Page "NPC End List";
        Row: Record "NPC End Row";
    begin
        Arm('refuse');
        List.LookupMode(true);
        List.RunModal();
        List.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    [Test]
    procedure TestOk_Raise_NoHandler()
    var
        Card: TestPage "NPC End Card";
    begin
        Arm('raise');
        Card.OpenEdit();
        asserterror Card.OK().Invoke();
        if GetLastErrorCode() <> 'TestWrapped:MissingUIHandler' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure TestOk_Raise_Handler()
    var
        Card: TestPage "NPC End Card";
    begin
        Arm('raise');
        Card.OpenEdit();
        Card.OK().Invoke();
        if (GetLastErrorText() <> 'PARTERR') or (Card.Id.AsInteger() <> 1) then
            Error('%1 %2', GetLastErrorText(), Card.Id.Value());
    end;

    [Test]
    procedure TestOk_Empty()
    var
        Card: TestPage "NPC End Card";
    begin
        Arm('empty');
        Card.OpenEdit();
        Card.OK().Invoke();
        if (GetLastErrorText() <> '') or (Card.Id.AsInteger() <> 1) then
            Error('%1 %2', GetLastErrorText(), Card.Id.Value());
    end;

    [Test]
    [HandlerFunctions('PickCatches')]
    procedure Run0_Raise_NoHandler()
    var
        Row: Record "NPC End Row";
        Result: Action;
    begin
        Arm('raise');
        Row.Get(1);
        Result := Page.RunModal(0, Row);
        if (Result <> Action::LookupOK) or (Row.Id <> 1) then
            Error('%1 %2', Result, Row.Id);
    end;

    [Test]
    [HandlerFunctions('PickReturns,Shown')]
    procedure Run0_Raise_Handler()
    var
        Row: Record "NPC End Row";
        Result: Action;
    begin
        Arm('raise');
        Row.Get(1);
        Result := Page.RunModal(0, Row);
        if (Result = Action::LookupOK) or (Row.Id <> 1) then
            Error('%1 %2', Result, Row.Id);
    end;

    [Test]
    [HandlerFunctions('PickCatches')]
    procedure Field_Raise_NoHandler()
    var
        Card: TestPage "NPC End Card";
    begin
        Arm('raise');
        Card.OpenEdit();
        Card.Link.Lookup();
        if Card.Link.AsInteger() <> 0 then
            Error('link %1', Card.Link.Value());
    end;

    // Main does not run the subscribers after a trigger that refused, so it passes here. The subscriber's error ends the OK
    // and GetRecord is refused.
    [Test]
    [HandlerFunctions('PickCatches')]
    procedure GetRecord_AfterRefusalThenSubscriberRaise()
    var
        List: Page "NPC End List";
        Row: Record "NPC End Row";
    begin
        Arm('refuseraise');
        List.LookupMode(true);
        List.RunModal();
        List.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    // A page without a repeater keeps the row it is on. Main does not run it.
    [Test]
    [HandlerFunctions('PickCard')]
    procedure GetRecord_CardAfterRaise()
    var
        Card: Page "NPC End Card";
        Row: Record "NPC End Row";
    begin
        Arm('raise');
        Card.LookupMode(true);
        Card.RunModal();
        Card.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    // The Card twin of GetRecord_AfterRefusalThenSubscriberRaise. Main passes it, so the head must too.
    [Test]
    [HandlerFunctions('PickCardUnchanged')]
    procedure GetRecord_CardAfterRefusalThenSubscriberRaise()
    var
        Card: Page "NPC End Card";
        Row: Record "NPC End Row";
    begin
        Arm('refuseraise');
        Card.LookupMode(true);
        Card.RunModal();
        Card.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    [ModalPageHandler]
    procedure PickCardUnchanged(var Card: TestPage "NPC End Card")
    begin
        Card.GoToKey(2);
        asserterror
        begin
            Card.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickCard(var Card: TestPage "NPC End Card")
    begin
        Card.GoToKey(2);
        Card.Link.SetValue(3);
        asserterror
        begin
            Card.OK().Invoke();
            Error('returned');
        end;
    end;

    // Refused after a part's error. Last in the codeunit, as main and head do not run it.
    [Test]
    [HandlerFunctions('PickCatches')]
    procedure GetRecord_AfterRaise()
    var
        List: Page "NPC End List";
        Row: Record "NPC End Row";
    begin
        Arm('raise');
        List.LookupMode(true);
        List.RunModal();
        List.GetRecord(Row);
    end;

    // Refused: no cell measures the record after a part's error on a page type other than Card.
    [Test]
    [HandlerFunctions('PickDocument')]
    procedure GetRecord_DocumentAfterRaise()
    var
        Doc: Page "NPC End Document";
        Row: Record "NPC End Row";
    begin
        Arm('raise');
        Doc.LookupMode(true);
        Doc.RunModal();
        Doc.GetRecord(Row);
    end;

    // Main's answer is kept: main does not run the subscriber after the trigger's false answer.
    [Test]
    [HandlerFunctions('PickDocument')]
    procedure GetRecord_DocumentAfterRefusalThenSubscriberRaise()
    var
        Doc: Page "NPC End Document";
        Row: Record "NPC End Row";
    begin
        Arm('refuseraise');
        Doc.LookupMode(true);
        Doc.RunModal();
        Doc.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    [ModalPageHandler]
    procedure PickDocument(var Doc: TestPage "NPC End Document")
    begin
        Doc.GoToKey(2);
        asserterror
        begin
            Doc.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickCatches(var List: TestPage "NPC End List")
    begin
        List.GoToKey(2);
        asserterror
        begin
            List.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickReturns(var List: TestPage "NPC End List")
    begin
        List.GoToKey(2);
        List.OK().Invoke();
    end;

    [MessageHandler]
    procedure Shown(Message: Text[1024])
    begin
    end;
}

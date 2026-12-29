// What a part's refusal or error does to the OK of a test-opened page, to Page.RunModal(0, Rec), to TestField.Lookup() and to
// Page.GetRecord (corpus PR 2985, "LT MXS Close Matrix": TestOk_*, Run0_*, Field_*, PageLookup_*).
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
        exit(Ending <> 'refuse');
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

// Shapes of GetRecord after a part's refusal that no cell measures: main's answer, the row the page is on.
page 78753 "NPC End Wks"
{
    PageType = Worksheet;
    SourceTable = "NPC End Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Link; Rec.Link) { } } part(P; "NPC End Part") { } } }
}

page 78754 "NPC End Card Lines"
{
    PageType = Card;
    SourceTable = "NPC End Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "NPC End Part") { } } }
}

page 78755 "NPC End List Opening"
{
    PageType = List;
    SourceTable = "NPC End Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "NPC End Part") { } } }

    trigger OnOpenPage()
    begin
        if Rec.FindLast() then;
    end;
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

    // First in the codeunit: no test that main refuses runs before them.
    [Test]
    [HandlerFunctions('PickEdits')]
    procedure GetRecord_Changed_Refusal()
    var
        Wks: Page "NPC End Wks";
        Row: Record "NPC End Row";
    begin
        Arm('refuse');
        Wks.LookupMode(true);
        Wks.RunModal();
        Wks.GetRecord(Row);
        if (Row.Id <> 2) or (Row.Link <> 1) then
            Error('row %1 link %2', Row.Id, Row.Link);
    end;

    [Test]
    [HandlerFunctions('PickLastThenKey')]
    procedure GetRecord_LastThenKey_Refusal()
    var
        Wks: Page "NPC End Wks";
        Row: Record "NPC End Row";
    begin
        Arm('refuse');
        Wks.LookupMode(true);
        Wks.RunModal();
        Wks.GetRecord(Row);
        if Row.Id <> 3 then
            Error('row %1', Row.Id);
    end;

    [Test]
    [HandlerFunctions('PickCardLines')]
    procedure GetRecord_CardRepeater_Refusal()
    var
        Card: Page "NPC End Card Lines";
        Row: Record "NPC End Row";
    begin
        Arm('refuse');
        Card.LookupMode(true);
        Card.RunModal();
        Card.GetRecord(Row);
        if Row.Id <> 2 then
            Error('row %1', Row.Id);
    end;

    [Test]
    [HandlerFunctions('PickOpening')]
    procedure GetRecord_OnOpenPage_Refusal()
    var
        List: Page "NPC End List Opening";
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
        if Row.Id <> 1 then
            Error('row %1', Row.Id);
    end;

    [ModalPageHandler]
    procedure PickEdits(var Wks: TestPage "NPC End Wks")
    begin
        Wks.GoToKey(2);
        Wks.Link.SetValue(1);
        asserterror
        begin
            Wks.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickLastThenKey(var Wks: TestPage "NPC End Wks")
    begin
        Wks.Last();
        Wks.GoToKey(3);
        asserterror
        begin
            Wks.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickCardLines(var Card: TestPage "NPC End Card Lines")
    begin
        Card.GoToKey(2);
        asserterror
        begin
            Card.OK().Invoke();
            Error('returned');
        end;
    end;

    [ModalPageHandler]
    procedure PickOpening(var List: TestPage "NPC End List Opening")
    begin
        List.GoToKey(2);
        asserterror
        begin
            List.OK().Invoke();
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

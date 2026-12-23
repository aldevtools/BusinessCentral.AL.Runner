// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testpage-class
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
//
// Probe: written against BC 27.5, 28.5 and 29.0. A [ModalPageHandler] marks rows of a temporary Integer list page, turns
// MarkedOnly on through an action, and invokes OK on a lookup-mode modal page. The page is built four ways: with
// OnAfterGetRecord, with neither trigger, with OnAfterGetCurrRecord, with both. Per test: the order of the page triggers
// (open, OnAfterGetRecord, OnAfterGetCurrRecord, the Mark field's OnValidate, the action, OnQueryClosePage with its
// CloseAction, OnClosePage), the RunModal result, and the page record the caller sees after RunModal (count, current row,
// current mark, MarkedOnly). The scenarios: one mark with and without MarkedOnly, no mark, several marks, and the client rows
// the handler reads before OK. Where the test names "Enumerated" the handler reads every row of the TestPage first.
// Filed from al-runner issue 10550.
// BC versions: 27, 28, 29
// local object: the list pages, their triggers, the Mark field and the MarkedOnly action are the thing under test (standing rule 2).

codeunit 64658 "MOM Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Reset()
    begin
        Trace := '';
    end;

    procedure Add(EventText: Text)
    begin
        if Trace <> '' then
            Trace += ',';
        Trace += EventText;
    end;

    procedure Get(): Text
    begin
        exit(Trace);
    end;
}

page 64658 "MOM Marked Agr"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowHideMark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('open');
        if RowCount = 0 then
            RowCount := 2;
        for i := 1 to RowCount do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetRowCount(NewRowCount: Integer)
    begin
        RowCount := NewRowCount;
    end;

    procedure GetSelectionCount(): Integer
    begin
        exit(Rec.Count());
    end;

    procedure GetCurrentNumber(): Integer
    begin
        exit(Rec.Number);
    end;

    procedure GetMarkedOnly(): Boolean
    begin
        exit(Rec.MarkedOnly());
    end;

    procedure GetCurrentMark(): Boolean
    begin
        exit(Rec.Mark());
    end;

    var
        Log: Codeunit "MOM Log";
        ShowMarkedOnly: Boolean;
        Marked: Boolean;
        RowCount: Integer;
}

page 64659 "MOM Marked Plain"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowHideMark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('open');
        if RowCount = 0 then
            RowCount := 2;
        for i := 1 to RowCount do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        Rec.FindFirst();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetRowCount(NewRowCount: Integer)
    begin
        RowCount := NewRowCount;
    end;

    procedure GetSelectionCount(): Integer
    begin
        exit(Rec.Count());
    end;

    procedure GetCurrentNumber(): Integer
    begin
        exit(Rec.Number);
    end;

    procedure GetMarkedOnly(): Boolean
    begin
        exit(Rec.MarkedOnly());
    end;

    procedure GetCurrentMark(): Boolean
    begin
        exit(Rec.Mark());
    end;

    var
        Log: Codeunit "MOM Log";
        ShowMarkedOnly: Boolean;
        Marked: Boolean;
        RowCount: Integer;
}

page 64660 "MOM Marked Agcr"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowHideMark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('open');
        if RowCount = 0 then
            RowCount := 2;
        for i := 1 to RowCount do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr' + Format(Rec.Number));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetRowCount(NewRowCount: Integer)
    begin
        RowCount := NewRowCount;
    end;

    procedure GetSelectionCount(): Integer
    begin
        exit(Rec.Count());
    end;

    procedure GetCurrentNumber(): Integer
    begin
        exit(Rec.Number);
    end;

    procedure GetMarkedOnly(): Boolean
    begin
        exit(Rec.MarkedOnly());
    end;

    procedure GetCurrentMark(): Boolean
    begin
        exit(Rec.Mark());
    end;

    var
        Log: Codeunit "MOM Log";
        ShowMarkedOnly: Boolean;
        Marked: Boolean;
        RowCount: Integer;
}

page 64661 "MOM Marked Both"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.Number) + Format(Marked, 0, 2));
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowHideMark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act' + Format(ShowMarkedOnly, 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('open');
        if RowCount = 0 then
            RowCount := 2;
        for i := 1 to RowCount do begin
            Rec.Number := i;
            Rec.Insert(false);
        end;
        Rec.FindFirst();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.Number));
        Marked := Rec.Mark();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr' + Format(Rec.Number));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetRowCount(NewRowCount: Integer)
    begin
        RowCount := NewRowCount;
    end;

    procedure GetSelectionCount(): Integer
    begin
        exit(Rec.Count());
    end;

    procedure GetCurrentNumber(): Integer
    begin
        exit(Rec.Number);
    end;

    procedure GetMarkedOnly(): Boolean
    begin
        exit(Rec.MarkedOnly());
    end;

    procedure GetCurrentMark(): Boolean
    begin
        exit(Rec.Mark());
    end;

    var
        Log: Codeunit "MOM Log";
        ShowMarkedOnly: Boolean;
        Marked: Boolean;
        RowCount: Integer;
}

codeunit 64723 "MOM Marked Tests 64723"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_NoMarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,val11,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64724 "MOM Marked Tests 64724"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64725 "MOM Marked Tests 64725"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_ZeroMarks()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,agr1,act1,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,agr1,act1,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64726 "MOM Marked Tests 64726"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_SeveralMarks()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr3,agr1,handler,val11,agr3,val31,agr3,act1,agr3,agr3,agr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr3,agr1,handler,val11,agr3,val31,agr3,act1,agr3,agr3,agr1,h2,agr3,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64727 "MOM Marked Tests 64727"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_OneMark_PlainOk()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := true;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64728 "MOM Marked Tests 64728"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_NoMarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;2;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '2');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,val11,h2,agr2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64729 "MOM Marked Tests 64729"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,val11,agr1,act1,agr1,agr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64730 "MOM Marked Tests 64730"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_ZeroMarks_Enumerated()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,handler,agr1,act1,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,handler,agr1,act1,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64731 "MOM Marked Tests 64731"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgr')]
    procedure PageAgr_MarkedOnly_SeveralMarks_Enumerated()
    var
        Selection: Page "MOM Marked Agr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;3;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr3,agr1,handler,val11,agr3,val31,agr3,act1,agr3,agr3,agr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr3,agr1,handler,val11,agr3,val31,agr3,act1,agr3,agr3,agr1,h2,agr3,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgr(var Selection: TestPage "MOM Marked Agr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgr(var Selection: TestPage "MOM Marked Agr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64732 "MOM Marked Tests 64732"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_NoMarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,handler,val11,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64733 "MOM Marked Tests 64733"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,handler,val11,act1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,val11,act1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64734 "MOM Marked Tests 64734"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_ZeroMarks()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,handler,act1,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,act1,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64735 "MOM Marked Tests 64735"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_SeveralMarks()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,handler,val11,val31,act1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,val11,val31,act1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64736 "MOM Marked Tests 64736"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_NoMarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;2;');
        Observer.Expect('events at ok', 'open,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '2');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,handler,val11,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64737 "MOM Marked Tests 64737"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;');
        Observer.Expect('events at ok', 'open,handler,val11,act1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,val11,act1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64738 "MOM Marked Tests 64738"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_ZeroMarks_Enumerated()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '');
        Observer.Expect('events at ok', 'open,handler,act1,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,act1,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64739 "MOM Marked Tests 64739"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectPlain')]
    procedure PagePlain_MarkedOnly_SeveralMarks_Enumerated()
    var
        Selection: Page "MOM Marked Plain";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;3;');
        Observer.Expect('events at ok', 'open,handler,val11,val31,act1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,handler,val11,val31,act1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectPlain(var Selection: TestPage "MOM Marked Plain")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHidePlain(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkPlain(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHidePlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkPlain(var Selection: TestPage "MOM Marked Plain")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64740 "MOM Marked Tests 64740"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_NoMarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agcr1,handler,val11,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64741 "MOM Marked Tests 64741"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,act1,agcr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,val11,act1,agcr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64742 "MOM Marked Tests 64742"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_ZeroMarks()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agcr1,handler,act1,agcr0,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,act1,agcr0,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64743 "MOM Marked Tests 64743"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_SeveralMarks()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,agcr2,agcr3,val31,act1,agcr3,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,val11,agcr2,agcr3,val31,act1,agcr3,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64744 "MOM Marked Tests 64744"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_NoMarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;2;');
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,h2,agcr2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '2');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agcr1,handler,val11,h2,agcr2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64745 "MOM Marked Tests 64745"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;');
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,act1,agcr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,val11,act1,agcr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64746 "MOM Marked Tests 64746"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_ZeroMarks_Enumerated()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '');
        Observer.Expect('events at ok', 'open,agcr1,handler,act1,agcr0,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,act1,agcr0,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64747 "MOM Marked Tests 64747"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectAgcr')]
    procedure PageAgcr_MarkedOnly_SeveralMarks_Enumerated()
    var
        Selection: Page "MOM Marked Agcr";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;3;');
        Observer.Expect('events at ok', 'open,agcr1,handler,val11,agcr2,agcr3,val31,act1,agcr3,h2,agcr1,agcr3');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agcr1,handler,val11,agcr2,agcr3,val31,act1,agcr3,h2,agcr1,agcr3,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectAgcr(var Selection: TestPage "MOM Marked Agcr")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideAgcr(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkAgcr(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkAgcr(var Selection: TestPage "MOM Marked Agcr")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64748 "MOM Marked Tests 64748"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_NoMarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64749 "MOM Marked Tests 64749"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_OneMark()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,agr1,act1,agr1,agr1,agr1,agcr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,agr1,act1,agr1,agr1,agr1,agcr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64750 "MOM Marked Tests 64750"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_ZeroMarks()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,agr1,act1,agcr0,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,agr1,act1,agcr0,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64751 "MOM Marked Tests 64751"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_SeveralMarks()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := false;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('events at ok', 'open,agr1,agr2,agr3,agr1,agr1,agcr1,handler,val11,agr2,agr2,agcr2,agr3,agr3,agcr3,val31,agr3,act1,agr3,agr3,agr1,agr3,agr3,agcr3,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr3,agr1,agr1,agcr1,handler,val11,agr2,agr2,agcr2,agr3,agr3,agcr3,val31,agr3,act1,agr3,agr3,agr1,agr3,agr3,agcr3,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64752 "MOM Marked Tests 64752"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_NoMarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := false;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;2;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,h2,agr2,agr2,agcr2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '2');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'No');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,h2,agr2,agr2,agcr2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64753 "MOM Marked Tests 64753"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_OneMark_Enumerated()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,agr1,act1,agr1,agr1,agr1,agcr1,h2');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '1');
        Observer.Expect('current', '1');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,val11,agr1,act1,agr1,agr1,agr1,agcr1,h2,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64754 "MOM Marked Tests 64754"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_ZeroMarks_Enumerated()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr1,agr1,agcr1,handler,agr1,act1,agcr0,h2');
        Observer.Expect('ok|text', 'The built-in action = OK is not found on the page.');
        Observer.Expect('ok|code', 'TestActionNotFound');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupCancel');
        Observer.Expect('count', '0');
        Observer.Expect('current', '0');
        Observer.Expect('currentmark', 'No');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr1,agr1,agcr1,handler,agr1,act1,agcr0,h2,qc:LookupCancel,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

codeunit 64755 "MOM Marked Tests 64755"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOM Log";
        Marks: Text;
        DoMarkedOnly: Boolean;
        PlainOk: Boolean;
        Enumerate: Boolean;

    [Test]
    [HandlerFunctions('SelectBoth')]
    procedure PageBoth_MarkedOnly_SeveralMarks_Enumerated()
    var
        Selection: Page "MOM Marked Both";
        Result: Action;
    begin
        Log.Reset();
        Marks := '1,3';
        DoMarkedOnly := true;
        PlainOk := false;
        Enumerate := true;
        Selection.SetRowCount(3);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Observer.Observe('result', Format(Result));
        Observer.Observe('count', Format(Selection.GetSelectionCount()));
        Observer.Observe('current', Format(Selection.GetCurrentNumber()));
        Observer.Observe('currentmark', Format(Selection.GetCurrentMark()));
        Observer.Observe('markedonly', Format(Selection.GetMarkedOnly()));
        Observer.Observe('events', Log.Get());
        Observer.Expect('clientrows', '1;3;');
        Observer.Expect('events at ok', 'open,agr1,agr2,agr3,agr1,agr1,agcr1,handler,val11,agr2,agr2,agcr2,agr3,agr3,agcr3,val31,agr3,act1,agr3,agr3,agr1,agr3,agr3,agcr3,h2,agr1,agr1,agcr1,agr3,agr3,agcr3');
        Observer.Expect('handler end', 'returning');
        Observer.Expect('result', 'LookupOK');
        Observer.Expect('count', '2');
        Observer.Expect('current', '3');
        Observer.Expect('currentmark', 'Yes');
        Observer.Expect('markedonly', 'Yes');
        Observer.Expect('events', 'open,agr1,agr2,agr3,agr1,agr1,agcr1,handler,val11,agr2,agr2,agcr2,agr3,agr3,agcr3,val31,agr3,act1,agr3,agr3,agr1,agr3,agr3,agcr3,h2,agr1,agr1,agcr1,agr3,agr3,agcr3,qc:LookupOK,close');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure SelectBoth(var Selection: TestPage "MOM Marked Both")
    var
        Parts: List of [Text];
        Part: Text;
        Rows: Text;
        RowKey: Integer;
    begin
        Log.Add('handler');
        if Marks <> '' then begin
            Parts := Marks.Split(',');
            foreach Part in Parts do begin
                Evaluate(RowKey, Part);
                Selection.GoToKey(RowKey);
                Selection.Mark.SetValue(true);
            end;
        end;
        if DoMarkedOnly then
            if not TryShowHideBoth(Selection) then
                Observer.ObserveError('showhide');
        Log.Add('h2');
        if Enumerate then begin
            if Selection.First() then
                repeat
                    Rows += Selection.Number.Value() + ';';
                until not Selection.Next();
            Observer.Observe('clientrows', Rows);
        end;
        Observer.Observe('events at ok', Log.Get());
        if PlainOk then
            Selection.OK().Invoke()
        else
            if not TryOkBoth(Selection) then
                Observer.ObserveError('ok');
        Observer.Observe('handler end', 'returning');
    end;

    [TryFunction]
    local procedure TryShowHideBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.ShowHideMark.Invoke();
    end;

    [TryFunction]
    local procedure TryOkBoth(var Selection: TestPage "MOM Marked Both")
    begin
        Selection.OK().Invoke();
    end;
}

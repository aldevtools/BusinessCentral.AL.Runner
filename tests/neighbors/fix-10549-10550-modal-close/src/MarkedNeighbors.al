page 64670 "NB Marked List"
{
    PageType = List;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;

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
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMarked)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                    Log.Add('act');
                    if UpdateMode = 1 then
                        CurrPage.Update(true);
                    if UpdateMode = 2 then
                        CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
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

    procedure Setup(NewRowCount: Integer; NewUpdateMode: Integer)
    begin
        RowCount := NewRowCount;
        UpdateMode := NewUpdateMode;
    end;

    procedure Result(): Text
    begin
        exit(StrSubstNo('count %1 current %2', Rec.Count(), Rec.Number));
    end;

    var
        Log: Codeunit "MOM Log";
        Marked: Boolean;
        RowCount: Integer;
        UpdateMode: Integer;
}

page 64671 "NB Marked Sheet"
{
    PageType = Worksheet;
    SourceTable = Integer;
    SourceTableTemporary = true;
    UsageCategory = None;
    ApplicationArea = All;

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
                    end;
                }
                field(Number; Rec.Number)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMarked)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.MarkedOnly(true);
                    Log.Add('act');
                    if UpdateMode = 1 then
                        CurrPage.Update(true);
                    if UpdateMode = 2 then
                        CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
    begin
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

    procedure Setup(NewRowCount: Integer; NewUpdateMode: Integer)
    begin
        RowCount := NewRowCount;
        UpdateMode := NewUpdateMode;
    end;

    procedure Result(): Text
    begin
        exit(StrSubstNo('count %1 current %2', Rec.Count(), Rec.Number));
    end;

    var
        Log: Codeunit "MOM Log";
        Marked: Boolean;
        RowCount: Integer;
        UpdateMode: Integer;
}

codeunit 64760 "NB Marked Tests 64760"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_UpdateTrue()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 1;
        Shape := '';
        Selection.Setup(3, 1);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64761 "NB Marked Tests 64761"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_UpdateFalse()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 1;
        Shape := '';
        Selection.Setup(3, 2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64762 "NB Marked Tests 64762"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_UpdateFalse_ZeroMarks()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 0;
        Shape := '';
        Selection.Setup(3, 2);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64763 "NB Marked Tests 64763"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectSheet')]
    procedure Marked_Worksheet()
    var
        Selection: Page "NB Marked Sheet";
        Result: Action;
    begin
        Log.Reset();
        Marks := 1;
        Shape := '';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectSheet(var Selection: TestPage "NB Marked Sheet")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64764 "NB Marked Tests 64764"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectSheet')]
    procedure Marked_Worksheet_ZeroMarks()
    var
        Selection: Page "NB Marked Sheet";
        Result: Action;
    begin
        Log.Reset();
        Marks := 0;
        Shape := '';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectSheet(var Selection: TestPage "NB Marked Sheet")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64765 "NB Marked Tests 64765"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_CurrentRowUnmarked()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 1;
        Shape := 'current-unmarked';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64766 "NB Marked Tests 64766"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_GoToUnmarkedAfterAction()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 1;
        Shape := 'goto-unmarked';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64767 "NB Marked Tests 64767"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_ZeroMarks_First()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 0;
        Shape := 'blank-first';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64768 "NB Marked Tests 64768"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_ZeroMarks_New()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 0;
        Shape := 'blank-new';
        Selection.Setup(3, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64769 "NB Marked Tests 64769"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_NineteenMarks()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 19;
        Shape := '';
        Selection.Setup(25, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

codeunit 64770 "NB Marked Tests 64770"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MOM Log";
        Marks: Integer;
        Shape: Text;

    [Test]
    [HandlerFunctions('SelectList')]
    procedure Marked_TwentyMarks()
    var
        Selection: Page "NB Marked List";
        Result: Action;
    begin
        Log.Reset();
        Marks := 20;
        Shape := '';
        Selection.Setup(25, 0);
        Selection.LookupMode(true);
        Result := Selection.RunModal();
        Error('%1; %2; %3', Format(Result), Selection.Result(), Log.Get());
    end;

    [ModalPageHandler]
    procedure SelectList(var Selection: TestPage "NB Marked List")
    var
        RowKey: Integer;
    begin
        for RowKey := 1 to Marks do begin
            Selection.GoToKey(RowKey);
            Selection.Mark.SetValue(true);
        end;
        if Shape = 'current-unmarked' then
            Selection.GoToKey(Marks + 1);
        Selection.ShowMarked.Invoke();
        if Shape = 'goto-unmarked' then
            Log.Add('goto ' + Format(Selection.GoToKey(Marks + 1)));
        if Shape = 'blank-first' then
            Log.Add('first ' + Format(Selection.First()) + ' ' + Selection.Number.Value());
        if Shape = 'blank-new' then begin
            Selection.New();
            Log.Add('new ' + Selection.Number.Value());
        end;
        Log.Add('h2');
        if not (Shape in ['blank-first', 'blank-new']) then
            Selection.OK().Invoke();
    end;
}

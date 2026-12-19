// Neighbors of al-runner issue 6924 (assumption last-long-list-code, corpus PR 2357): `Last` past the first window of a long
// list page. The pages NB LL NoPart, NB LL Part and NB LL Ext are copies of the cells' pages (corpus PR 2357,
// LastOnLongListCode.al); the other pages change facts the walk does not read (the base app's page with parts, a hidden
// control, a hidden part and an extension of a second app) or one fact it does (a find page, a descending view, a cursor
// off the first row). A test whose shape the head refuses ends as not run on both binaries.
page 63493 "NB LL NoPart"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63494 "NB LL Part"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Details; "NB LL PartPage")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                Caption = 'Ping';

                trigger OnAction()
                begin
                    Log.Add('A', Rec.Id);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63495 "NB LL Ext"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Details; "NB LL PartPage")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                Caption = 'Ping';

                trigger OnAction()
                begin
                    Log.Add('A', Rec.Id);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}


page 63499 "NB LL OpenPage"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := 7;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
        Opened: Integer;
}


page 63504 "NB LL Descending"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Id) order(descending);
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}


page 63496 "NB LL PartPage"
{
    PageType = CardPart;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(PartId; Rec.Id) { ApplicationArea = All; }
            field(PartName; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('P', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('Q', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}


pageextension 63497 "NB LL Ext Ext" extends "NB LL Ext"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtName; Rec.Name) { ApplicationArea = All; Caption = 'Ext Name'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('E', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}


pageextension 63511 "NB LL Rich Ext" extends "NB LL Rich"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtName; Rec.Name) { ApplicationArea = All; Caption = 'Ext Name'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('E', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63512 "NB LL Find"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
}

page 63520 "NB LL FindFull"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F', Rec.Id);
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N', Moved);
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63521 "NB LL FindPart"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Details; "NB LL PartPage")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F', Rec.Id);
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N', Moved);
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63522 "NB LL FindExt"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F', Rec.Id);
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N', Moved);
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63524 "NB LL FindDesc"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = sorting(Id) order(descending);
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F', Rec.Id);
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N', Moved);
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    procedure SetSelection(var Row: Record "NB LL Row")
    begin
        CurrPage.SetSelectionFilter(Row);
    end;

    var
        Log: Codeunit "NB LL Log";
}

pageextension 63523 "NB LL FindExt Ext" extends "NB LL FindExt"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtName; Rec.Name) { ApplicationArea = All; Caption = 'Ext Name'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('E', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63525 "NB LL Fn"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

// The row trigger of the walk's rows: at row 25 it changes the view of Rec, or writes the row (the two bodies no cell has).
page 63526 "NB LL MovesView"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec.Id = 25 then
            Rec.SetRange(Id, 1, 30);
    end;
}

page 63527 "NB LL WritesRow"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec.Id = 25 then begin
            Rec.Name := 'm';
            Rec.Modify();
        end;
    end;
}

page 63528 "NB LL Virtual"
{
    PageType = List;
    SourceTable = AllObjWithCaption;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ObjectID; Rec."Object ID") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', 0);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', 0);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63531 "NB LL FnC"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63532 "NB LL FnFind"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F(', 0);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N', Steps);
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63533 "NB LL FnPart"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Calc; Calc()) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Details; "NB LL PartPage") { ApplicationArea = All; SubPageLink = Id = field(Id); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('v' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NB LL Log";
}

codeunit 63510 "NB LL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL Log";
        OpenLog: Text;
        LastLog: Text;
        ShownId: Text;
        EditableAnswer: Text;
        PartShown: Text;
        Moved: Boolean;
        Action: Action;
        Picked: Integer;
        SelectionCount: Integer;
        SelectionFilter: Text;

    local procedure Initialize(Count: Integer)
    var
        Row: Record "NB LL Row";
        Other: Record "NB LL Other";
        i: Integer;
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Log.Take();
        for i := 1 to Count do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'N' + Format(i);
            Row.Insert();
            Other.Init();
            Other.Id := i;
            Other.Name := 'O' + Format(i);
            Other.Insert();
        end;
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    // The entries the log holds, as a count: "24:".
    local procedure Count(): Text
    var
        LogText: Text;
    begin
        LogText := Log.Take();
        exit(CopyStr(LogText, 1, StrPos(LogText, ':')));
    end;

    local procedure ReadSelection(var Row: Record "NB LL Row")
    begin
        SelectionCount := Row.Count();
        SelectionFilter := Row.GetFilters();
        Row.FindLast();
        Picked := Row.Id;
    end;

    local procedure OpenView_NoPart(Rows: Integer)
    var
        P: TestPage "NB LL NoPart";
    begin
        Initialize(Rows);
        P.OpenView();
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_NoPart(var P: TestPage "NB LL NoPart")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure EditableThenLastThenOk_NoPart(var P: TestPage "NB LL NoPart")
    begin
        EditableAnswer := Format(P.Editable());
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_NoPart(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL NoPart";
    begin
        Initialize(Rows);
        if NotEditable then
            List.Editable(false);
        List.LookupMode(true);
        Action := List.RunModal();
        List.GetRecord(Row);
        Picked := Row.Id;
        Check('log after OK', '0:', Count());
        List.SetSelection(Selected);
        ReadSelection(Selected);
    end;

    local procedure OpenView_Part(Rows: Integer)
    var
        P: TestPage "NB LL Part";
    begin
        Initialize(Rows);
        P.OpenView();
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Details.PartId.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_Part(var P: TestPage "NB LL Part")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Details.PartId.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_Part(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL Part";
    begin
        Initialize(Rows);
        if NotEditable then
            List.Editable(false);
        List.LookupMode(true);
        Action := List.RunModal();
        List.GetRecord(Row);
        Picked := Row.Id;
        Check('log after OK', '0:', Count());
        List.SetSelection(Selected);
        ReadSelection(Selected);
    end;

    local procedure OpenView_Ext(Rows: Integer)
    var
        P: TestPage "NB LL Ext";
    begin
        Initialize(Rows);
        P.OpenView();
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Details.PartId.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_Ext(var P: TestPage "NB LL Ext")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Details.PartId.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_Ext(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL Ext";
    begin
        Initialize(Rows);
        if NotEditable then
            List.Editable(false);
        List.LookupMode(true);
        Action := List.RunModal();
        List.GetRecord(Row);
        Picked := Row.Id;
        Check('log after OK', '0:', Count());
        List.SetSelection(Selected);
        ReadSelection(Selected);
    end;

    local procedure OpenView_Rich(Rows: Integer)
    var
        P: TestPage "NB LL Rich";
    begin
        Initialize(Rows);
        P.OpenView();
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Same.PartId.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_Rich(var P: TestPage "NB LL Rich")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Same.PartId.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_Rich(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL Rich";
    begin
        Initialize(Rows);
        if NotEditable then
            List.Editable(false);
        List.LookupMode(true);
        Action := List.RunModal();
        List.GetRecord(Row);
        Picked := Row.Id;
        Check('log after OK', '0:', Count());
        List.SetSelection(Selected);
        ReadSelection(Selected);
    end;

    local procedure OpenView_OpenPage(Rows: Integer)
    var
        P: TestPage "NB LL OpenPage";
    begin
        Initialize(Rows);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;

    local procedure OpenView_Descending(Rows: Integer)
    var
        P: TestPage "NB LL Descending";
    begin
        Initialize(Rows);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;

    local procedure OpenView_Find(Rows: Integer)
    var
        P: TestPage "NB LL Find";
    begin
        Initialize(Rows);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;

    local procedure OpenView_FindFull(Rows: Integer)
    var
        P: TestPage "NB LL FindFull";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_FindFull(var P: TestPage "NB LL FindFull")
    begin
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure OpenView_FindPart(Rows: Integer)
    var
        P: TestPage "NB LL FindPart";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    local procedure OpenView_FindExt(Rows: Integer)
    var
        P: TestPage "NB LL FindExt";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    local procedure OpenEdit_NoPart(Rows: Integer)
    var
        P: TestPage "NB LL NoPart";
    begin
        Initialize(Rows);
        P.OpenEdit();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;

    local procedure RunStatic_NoPart(Rows: Integer)
    var
        Row: Record "NB LL Row";
    begin
        Initialize(Rows);
        Page.RunModal(Page::"NB LL NoPart", Row);
    end;

    local procedure OpenLastThen_NoPart(What: Integer)
    var
        P: TestPage "NB LL NoPart";
    begin
        P.OpenView();
        case What of
            1:
                begin
                    P.Last();
                    P.Next();
                end;
            2:
                begin
                    P.Last();
                    P.Previous();
                end;
            3:
                begin
                    P.Last();
                    PartShown := P.Name.Value();
                end;
            5:
                begin
                    P.Next();
                    P.Last();
                end;
            6:
                begin
                    P.Next();
                    P.Next();
                    P.Last();
                end;
            7:
                begin
                    Count();
                    P.Last();
                    Count();
                    P.Previous();
                    PartShown := Count();
                    P.Last();
                    OpenLog := Count();
                end;
        end;
        ShownId := P.Id.Value();
        P.Close();
    end;

    // The find page of the probe (corpus PR 2357 branch, LastOnLongListFindPage.al): OnFindRecord and OnNextRecord log and pass through,
    // OnAfterGetRecord and OnAfterGetCurrRecord. The log counts are those of the cells: 41 rows `47:`, 100 rows `165:`, 61 rows `87:`.

    [Test]
    procedure FindFull_OpenView_41Rows_Last()
    begin
        OpenView_FindFull(41);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
        Check('log of Last', '47:', LastLog);
    end;

    [Test]
    procedure FindFull_OpenView_100Rows_Last()
    begin
        OpenView_FindFull(100);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '100', ShownId);
        Check('log of Last', '165:', LastLog);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_FindFull')]
    procedure FindFull_LookupVar_61Rows_Last()
    var
        Row: Record "NB LL Row";
        List: Page "NB LL FindFull";
    begin
        Initialize(61);
        List.LookupMode(true);
        Action := List.RunModal();
        List.GetRecord(Row);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '61', ShownId);
        Check('log of Last', '87:', LastLog);
        Check('picked', '61', Format(Row.Id));
        Check('log after OK', '0:', Count());
    end;

    // What the walk does not read, on a find page: a part, a page extension.

    [Test]
    procedure FindPart_OpenView_41Rows_Last()
    begin
        OpenView_FindPart(41);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure FindExt_OpenView_41Rows_Last()
    begin
        OpenView_FindExt(41);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
    end;

    // The cells of corpus PR 2357 (LastOnLongListCode.al): served on the head through assumption last-long-list-code, not run on main.

    [Test]
    procedure NoPart_OpenView_41Rows_Last()
    begin
        OpenView_NoPart(41);
        Check('open', '23:', OpenLog);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
        Check('log of Last', '24:', LastLog);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_Part')]
    procedure Part_LookupVar_61Rows_Last()
    begin
        Lookup_Part(61, false);
        Check('open', '25:', OpenLog);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '61', ShownId);
        Check('part', '61', PartShown);
        Check('log of Last', '46:', LastLog);
        Check('action', 'LookupOK', Format(Action));
        Check('GetRecord', '61', Format(Picked));
        Check('selection count', '1', Format(SelectionCount));
        Check('selection filter', 'Id: 61', SelectionFilter);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_Ext')]
    procedure Ext_LookupVarNotEditable_100Rows_Last()
    begin
        Lookup_Ext(100, true);
        Check('open', '47:', OpenLog);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '100', ShownId);
        Check('part', '100', PartShown);
        Check('log of Last', '167:', LastLog);
        Check('action', 'LookupOK', Format(Action));
        Check('GetRecord', '100', Format(Picked));
        Check('selection count', '1', Format(SelectionCount));
        Check('selection filter', 'Id: 100', SelectionFilter);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_NoPart')]
    procedure NoPart_LookupVar_41Rows_Last()
    begin
        Lookup_NoPart(41, false);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
        Check('log of Last', '24:', LastLog);
        Check('action', 'LookupOK', Format(Action));
        Check('selection filter', 'Id: 41', SelectionFilter);
    end;

    [Test]
    [HandlerFunctions('EditableThenLastThenOk_NoPart')]
    procedure NoPart_LookupVar_41Rows_Last_ReadEditable()
    begin
        Lookup_NoPart(41, false);
        Check('Editable', 'No', EditableAnswer);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
        Check('log of Last', '24:', LastLog);
        Check('action', 'LookupOK', Format(Action));
    end;

    [Test]
    procedure Part_OpenView_100Rows_Last()
    begin
        OpenView_Part(100);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '100', ShownId);
        Check('part', '100', PartShown);
        Check('log of Last', '85:', LastLog);
    end;

    // Facts the walk does not read: the row count past the window, the code and parts of the page, a page extension of a
    // second app, OnOpenPage, a hidden control and part, how the page was opened.

    [Test]
    procedure NoPart_OpenView_40Rows_Last()
    begin
        OpenView_NoPart(40);
        Check('shown', '40', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_120Rows_Last()
    begin
        OpenView_NoPart(120);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '120', ShownId);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_NoPart')]
    procedure NoPart_LookupVar_120Rows_Last()
    begin
        Lookup_NoPart(120, false);
        Check('shown', '120', ShownId);
        Check('action', 'LookupOK', Format(Action));
        Check('GetRecord', '120', Format(Picked));
        Check('selection filter', 'Id: 120', SelectionFilter);
    end;

    [Test]
    procedure OpenPage_OpenView_41Rows_Last()
    begin
        OpenView_OpenPage(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure Rich_OpenView_41Rows_Last()
    begin
        OpenView_Rich(41);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', ShownId);
        Check('part', '41', PartShown);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_Rich')]
    procedure Rich_LookupVar_120Rows_Last()
    begin
        Lookup_Rich(120, false);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '120', ShownId);
        Check('action', 'LookupOK', Format(Action));
        Check('GetRecord', '120', Format(Picked));
        Check('selection filter', 'Id: 120', SelectionFilter);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_Rich')]
    procedure Rich_LookupVarNotEditable_61Rows_Last()
    begin
        Lookup_Rich(61, true);
        Check('shown', '61', ShownId);
        Check('GetRecord', '61', Format(Picked));
    end;

    // The steps after the walk (corpus ReadTriggerLongListCells.al: Previous `R1060 R1060 C1060`, a second Last `R1061 R1061 C1061`).

    [Test]
    procedure NoPart_OpenView_61Rows_Last_Previous_Last()
    begin
        Initialize(61);
        OpenLastThen_NoPart(7);
        Check('shown', '61', ShownId);
        Check('log of Previous', '3:', PartShown);
        Check('log of the second Last', '3:', OpenLog);
    end;

    // A function column (probe cells walk steps 1a): F after each R but the first, and after C. Counts of the log entries:
    // the Last of 41 rows 47 (R20, 21 x R;F, R;F;C;F), of the find page 70.
    [Test]
    procedure FnC_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(41);
        P.OpenView();
        Count(); // the open's own log of a function column is main's (43 entries, BC 45): follow-up issue, not this walk
        Moved := P.Last();
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '47:', Count());
    end;

    [Test]
    [HandlerFunctions('LastThenOk_FnC')]
    procedure FnC_LookupVar_41Rows_Last()
    var
        List: Page "NB LL FnC";
    begin
        Initialize(41);
        List.Editable(false);
        List.LookupMode(true);
        Action := List.RunModal();
        Check('log of Last', '47:', LastLog);
    end;

    [ModalPageHandler]
    procedure LastThenOk_FnC(var P: TestPage "NB LL FnC")
    begin
        Count();
        Moved := P.Last();
        LastLog := Count();
        P.OK().Invoke();
    end;

    [Test]
    procedure FnFind_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL FnFind";
    begin
        Initialize(41);
        P.OpenView();
        Count(); // as FnC_OpenView_41Rows_Last: the open of a function column is main's (follow-up issue)
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
        Check('log of Last', '70:', Count());
    end;

    [Test]
    procedure NoPart_OpenView_41Rows_Last_ThenNext()
    begin
        Initialize(41);
        OpenLastThen_NoPart(1);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_41Rows_Last_ThenPrevious()
    begin
        Initialize(41);
        OpenLastThen_NoPart(2);
        Check('shown', '40', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_41Rows_Last_ThenReadName()
    begin
        Initialize(41);
        OpenLastThen_NoPart(3);
        Check('shown', '41', ShownId);
    end;

    // Neighbors the walk reads: the state it starts from, and the find page.

    [Test]
    procedure NoPart_OpenView_25Rows_Last()
    begin
        OpenView_NoPart(25);
        Check('shown', '25', ShownId);
    end;

    [Test]
    procedure NoPart_OpenEdit_41Rows_Last()
    begin
        OpenEdit_NoPart(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_NoPart')]
    procedure NoPart_StaticRunModal_41Rows_Last()
    begin
        RunStatic_NoPart(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_41Rows_NextThenLast()
    begin
        Initialize(41);
        OpenLastThen_NoPart(5);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_41Rows_TwoNextThenLast()
    begin
        Initialize(41);
        OpenLastThen_NoPart(6);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure Descending_OpenView_41Rows_Last()
    begin
        OpenView_Descending(41);
        Check('shown', '1', ShownId);
    end;

    [Test]
    procedure Find_OpenView_25Rows_Last()
    begin
        OpenView_Find(25);
        Check('shown', '25', ShownId);
    end;

    [Test]
    procedure Find_OpenView_40Rows_Last()
    begin
        OpenView_Find(40);
        Check('shown', '40', ShownId);
    end;

    [Test]
    procedure Find_OpenView_41Rows_Last()
    begin
        OpenView_Find(41);
        Check('shown', '41', ShownId);
    end;


    // What it reads, on a find page: exactly one window, a descending view, the cursor off the first row. Main's answer.




    // What the walk reads and refuses (main refuses these too): a function column (cell FN), a row trigger that changes the view of
    // Rec or writes the row (cell TB), an action since the open (cell PC), a page run by Page.Run and caught by a trap (cell RT).





}

// The shapes the walk refuses (a view of exactly one window, a descending find page, the cursor off the first row, a function column, a
// row trigger that changes the view of Rec or writes the row, an action since the open, a page run by Page.Run and caught by a trap):
// in a codeunit of their own, so that a refusal does not flag the passes after it (ADR-083).
codeunit 63530 "NB LL Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL Log";
        Moved: Boolean;
        ShownId: Text;

    local procedure Initialize(Count: Integer)
    var
        Row: Record "NB LL Row";
        i: Integer;
    begin
        Row.DeleteAll();
        Log.Take();
        for i := 1 to Count do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'N' + Format(i);
            Row.Insert();
        end;
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    local procedure OpenView_FindFull(Rows: Integer)
    var
        P: TestPage "NB LL FindFull";
    begin
        Initialize(Rows);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;

    [Test]
    procedure FindFull_OpenView_20Rows_Last()
    begin
        OpenView_FindFull(20);
        Check('shown', '20', ShownId);
    end;
    [Test]
    procedure FindFull_OpenView_41Rows_NextThenLast()
    begin
        OpenView_FindFull_NextThenLast(41);
        Check('shown', '41', ShownId);
    end;
    [Test]
    procedure Fn_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL Fn";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
    end;
    [Test]
    procedure FnC_OpenView_41Rows_LastThenPrevious()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Moved := P.Previous();
        ShownId := P.Id.Value();
    end;

    [Test]
    procedure FnC_OpenView_41Rows_NextThenLast()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Next();
        Moved := P.Last();
        ShownId := P.Id.Value();
    end;

    [Test]
    procedure FnC_OpenView_41Rows_LastThenReadCalc()
    var
        P: TestPage "NB LL FnC";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Calc.Value();
    end;

    [Test]
    procedure FnPart_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL FnPart";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        ShownId := P.Id.Value();
    end;

    [Test]
    procedure MovesView_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL MovesView";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Check('shown', '30', P.Id.Value());
    end;
    [Test]
    procedure WritesRow_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL WritesRow";
    begin
        Initialize(41);
        P.OpenView();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
    end;
    [Test]
    procedure Part_OpenView_41Rows_ActionThenLast()
    var
        P: TestPage "NB LL Part";
    begin
        Initialize(41);
        P.OpenView();
        P.Ping.Invoke();
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
    end;
    [Test]
    procedure NoPart_PageRunTrap_41Rows_Last()
    var
        P: TestPage "NB LL NoPart";
        Row: Record "NB LL Row";
    begin
        Initialize(41);
        P.Trap();
        Page.Run(Page::"NB LL NoPart", Row);
        Moved := P.Last();
        Check('shown', '41', P.Id.Value());
    end;
    local procedure OpenView_FindFull_NextThenLast(Rows: Integer)
    var
        P: TestPage "NB LL FindFull";
    begin
        Initialize(Rows);
        P.OpenView();
        P.Next();
        Moved := P.Last();
        ShownId := P.Id.Value();
        P.Close();
    end;
    [Test]
    procedure Virtual_OpenView_Last()
    var
        P: TestPage "NB LL Virtual";
    begin
        P.OpenView();
        Moved := P.Last();
    end;
}

// A shape no cell measures (the descending find page, follow-up issue 10972): main's answer stays. Its own codeunit, so that a
// refused test in another codeunit does not flag it on main only.
codeunit 63531 "NB LL Unmeasured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL Log";

    [Test]
    procedure FindDesc_OpenView_41Rows_Last()
    var
        P: TestPage "NB LL FindDesc";
        Row: Record "NB LL Row";
        i: Integer;
    begin
        Row.DeleteAll();
        Log.Take();
        for i := 1 to 41 do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'N' + Format(i);
            Row.Insert();
        end;
        P.OpenView();
        P.Last();
        if P.Id.Value() <> '1' then
            Error('shown: expected 1, got %1', P.Id.Value());
        P.Close();
    end;
}

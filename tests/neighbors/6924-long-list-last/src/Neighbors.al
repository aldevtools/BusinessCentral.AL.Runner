// Neighbors of al-runner issue 6924 (assumption last-long-list-code, corpus PR 2357): `Last` past the first window of a long
// list page with code. The pages NB LL NoPart, NB LL Part and NB LL Ext are copies of the cells' pages (corpus PR 2357,
// LastOnLongListCode.al, pages 63492 to 63496); every other page changes one fact of them. The tests check what the cells
// observed; a test whose shape the head refuses ends as not run on both binaries.
table 63490 "NB LL Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 63491 "NB LL Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 63492 "NB LL Log"
{
    SingleInstance = true;

    var
        Kinds: List of [Text];
        Ids: List of [Integer];

    procedure Add(Kind: Text; Id: Integer)
    begin
        Kinds.Add(Kind);
        Ids.Add(Id);
    end;

    procedure Take() Result: Text
    var
        Kind: Text;
        Index: Integer;
        Last: Integer;
        Step: Integer;
    begin
        Result := Format(Ids.Count()) + ':';
        Index := 1;
        while Index <= Ids.Count() do begin
            Kind := Kinds.Get(Index);
            Last := Index;
            Step := 0;
            while Continues(Last, Kind, Step) do begin
                if Step = 0 then
                    Step := Ids.Get(Last + 1) - Ids.Get(Last);
                Last += 1;
            end;
            Result += ' ' + Kind + RunText(Ids.Get(Index), Ids.Get(Last));
            Index := Last + 1;
        end;
        Clear(Kinds);
        Clear(Ids);
    end;

    local procedure Continues(At: Integer; Kind: Text; Step: Integer): Boolean
    begin
        if At >= Ids.Count() then
            exit(false);
        if Kinds.Get(At + 1) <> Kind then
            exit(false);
        if Step = 0 then
            exit(Abs(Ids.Get(At + 1) - Ids.Get(At)) = 1);
        exit(Ids.Get(At + 1) - Ids.Get(At) = Step);
    end;

    local procedure RunText(First: Integer; Last: Integer): Text
    begin
        if First = Last then
            exit(Format(First));
        exit(Format(First) + '..' + Format(Last));
    end;
}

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

page 63498 "NB LL BodyChanged"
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
        Log.Add('X', Rec.Id);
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

page 63500 "NB LL NotReadOnly"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    UsageCategory = None;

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

page 63501 "NB LL PartOther"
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
            part(Details; "NB LL OtherPart")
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

page 63503 "NB LL ExtBare"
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

page 63506 "NB LL BodyComputes"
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
    var
        Other: Record "NB LL Other";
        Text1: Text;
    begin
        Text1 := Rec.Name + '/' + Format(Rec.Id);
        if Other.Get(Rec.Id) then
            Text1 += Other.Name;
        Counter += 1;
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
        Counter: Integer;
}

page 63507 "NB LL BodyMoves"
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
            Rec.Next();
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
    end;

    var
        Log: Codeunit "NB LL Log";
}

page 63508 "NB LL BodyModifies"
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
    var
        Other: Record "NB LL Other";
    begin
        if Other.Get(Rec.Id) then begin
            Other.Name := 'M';
            Other.Modify();
        end;
        Log.Add('R', Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C', Rec.Id);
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

page 63502 "NB LL OtherPart"
{
    PageType = CardPart;
    SourceTable = "NB LL Other";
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

pageextension 63505 "NB LL ExtBare Ext" extends "NB LL ExtBare"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('E', Rec.Id);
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

    local procedure OpenView_BodyComputes(Rows: Integer)
    var
        P: TestPage "NB LL BodyComputes";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    local procedure OpenView_BodyMoves(Rows: Integer)
    var
        P: TestPage "NB LL BodyMoves";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    local procedure OpenView_BodyModifies(Rows: Integer)
    var
        P: TestPage "NB LL BodyModifies";
    begin
        Initialize(Rows);
        P.OpenView();
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    local procedure OpenView_BodyChanged(Rows: Integer)
    var
        P: TestPage "NB LL BodyChanged";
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
    procedure LastThenOk_BodyChanged(var P: TestPage "NB LL BodyChanged")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_BodyChanged(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL BodyChanged";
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
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.Close();
    end;

    [ModalPageHandler]
    procedure LastThenOk_OpenPage(var P: TestPage "NB LL OpenPage")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_OpenPage(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL OpenPage";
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

    local procedure OpenView_NotReadOnly(Rows: Integer)
    var
        P: TestPage "NB LL NotReadOnly";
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
    procedure LastThenOk_NotReadOnly(var P: TestPage "NB LL NotReadOnly")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_NotReadOnly(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL NotReadOnly";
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

    local procedure OpenView_PartOther(Rows: Integer)
    var
        P: TestPage "NB LL PartOther";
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
    procedure LastThenOk_PartOther(var P: TestPage "NB LL PartOther")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_PartOther(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL PartOther";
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

    local procedure OpenView_ExtBare(Rows: Integer)
    var
        P: TestPage "NB LL ExtBare";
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
    procedure LastThenOk_ExtBare(var P: TestPage "NB LL ExtBare")
    begin
        Check('opened on', '1', P.Id.Value());
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        PartShown := P.Details.PartId.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_ExtBare(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL ExtBare";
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

    local procedure OpenView_Descending(Rows: Integer)
    var
        P: TestPage "NB LL Descending";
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
    procedure LastThenOk_Descending(var P: TestPage "NB LL Descending")
    begin
        OpenLog := Count();
        Moved := P.Last();
        ShownId := P.Id.Value();
        LastLog := Count();
        P.OK().Invoke();
    end;

    local procedure Lookup_Descending(Rows: Integer; NotEditable: Boolean)
    var
        Row: Record "NB LL Row";
        Selected: Record "NB LL Row";
        List: Page "NB LL Descending";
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
            4:
                begin
                    P.Filter.SetFilter(Id, '>5');
                    P.Last();
                end;
            5:
                begin
                    P.Next();
                    P.Last();
                end;
        end;
        ShownId := P.Id.Value();
        P.Close();
    end;

    // Served on the head through assumption last-long-list-code (corpus PR 2357), not run on main.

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
    procedure Part_OpenView_100Rows_Last()
    begin
        OpenView_Part(100);
        Check('Last', 'Yes', Format(Moved));
        Check('shown', '100', ShownId);
        Check('part', '100', PartShown);
        Check('log of Last', '85:', LastLog);
    end;

    // Neighbors: one fact of the measured shape differs; both binaries give the same outcome.

    [Test]
    procedure NoPart_OpenView_25Rows_Last()
    begin
        OpenView_NoPart(25);
        Check('shown', '25', ShownId);
    end;

    [Test]
    procedure NoPart_OpenView_40Rows_Last()
    begin
        OpenView_NoPart(40);
        Check('shown', '40', ShownId);
    end;

    [Test]
    [HandlerFunctions('LastThenOk_NoPart')]
    procedure NoPart_LookupVar_120Rows_Last()
    begin
        Lookup_NoPart(120, false);
        Check('shown', '120', ShownId);
        Check('action', 'LookupOK', Format(Action));
    end;

    [Test]
    procedure NoPart_OpenView_120Rows_Last()
    begin
        OpenView_NoPart(120);
        Check('shown', '120', ShownId);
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

    [Test]
    procedure NoPart_OpenView_41Rows_FilterThenLast()
    begin
        Initialize(41);
        OpenLastThen_NoPart(4);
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
    procedure BodyChanged_OpenView_41Rows_Last()
    begin
        OpenView_BodyChanged(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure OpenPage_OpenView_41Rows_Last()
    begin
        OpenView_OpenPage(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure NotReadOnly_OpenView_41Rows_Last()
    begin
        OpenView_NotReadOnly(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure PartOther_OpenView_41Rows_Last()
    begin
        OpenView_PartOther(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure ExtBare_OpenView_41Rows_Last()
    begin
        OpenView_ExtBare(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure Descending_OpenView_41Rows_Last()
    begin
        OpenView_Descending(41);
        Check('shown', '1', ShownId);
    end;

    [Test]
    procedure BodyComputes_OpenView_41Rows_Last()
    begin
        OpenView_BodyComputes(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure BodyMoves_OpenView_41Rows_Last()
    begin
        OpenView_BodyMoves(41);
        Check('shown', '41', ShownId);
    end;

    [Test]
    procedure BodyModifies_OpenView_41Rows_Last()
    begin
        OpenView_BodyModifies(41);
        Check('shown', '41', ShownId);
    end;
}

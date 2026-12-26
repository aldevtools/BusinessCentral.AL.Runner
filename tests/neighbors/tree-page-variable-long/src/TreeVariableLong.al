table 50200 "TV Row"
{
    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Entry No."; Integer) { }
        field(3; Level; Integer) { }
        field(4; Name; Text[30]) { }
    }
    keys { key(PK; "Group Code", "Entry No.") { Clustered = true; } }
}
codeunit 50201 "TV Log"
{
    SingleInstance = true;
    var
        Reads: Integer;
    procedure Add()
    begin
        Reads += 1;
    end;
    procedure Take() Result: Integer
    begin
        Result := Reads;
        Reads := 0;
    end;
}
page 50202 "TV Facts"
{
    PageType = CardPart;
    SourceTable = "TV Row";
    layout { area(Content) { field(Name; Rec.Name) { } } }
}

page 50203 "TV Tree"
{
    PageType = List;
    SourceTable = "TV Row";
    
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
        }
            area(FactBoxes)
            {
                part(Facts; "TV Facts") { SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No."); }
            }
    }
    var
        IndentVar: Integer;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        Log.Add();
    end;
}

page 50204 "TV Tree ExpandAll"
{
    PageType = List;
    SourceTable = "TV Row";
    
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = ExpandAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
        }
            area(FactBoxes)
            {
                part(Facts; "TV Facts") { SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No."); }
            }
    }
    var
        IndentVar: Integer;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        Log.Add();
    end;
}

page 50205 "TV Tree No Part"
{
    PageType = List;
    SourceTable = "TV Row";
    
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
    var
        IndentVar: Integer;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        Log.Add();
    end;
}

page 50206 "TV Tree Current"
{
    PageType = List;
    SourceTable = "TV Row";
    
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
        }
            area(FactBoxes)
            {
                part(Facts; "TV Facts") { SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No."); }
            }
    }
    var
        IndentVar: Integer;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        Log.Add();
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 50207 "TV Tree Pinned"
{
    PageType = List;
    SourceTable = "TV Row";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
    var
        IndentVar: Integer;
        Log: Codeunit "TV Log";

    trigger OnOpenPage()
    begin
    end;

    trigger OnClosePage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        Log.Add();
    end;
}

page 50209 "TV Info"
{
    PageType = CardPart;
    SourceTable = "TV Row";
    layout { area(Content) { field(Name; Rec.Name) { } } }

    procedure SetRow(EntryNo: Integer)
    begin
        Rec.SetRange("Entry No.", EntryNo);
        CurrPage.Update(false);
    end;
}

page 50210 "TV Tree Styled"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { StyleExpr = StyleVar; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "TV Info") { }
        }
    }
    var
        IndentVar: Integer;
        StyleVar: Text;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        StyleVar := 'Strong';
        Log.Add();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Info.Page.SetRow(Rec."Entry No.");
    end;
}

table 50211 "TV Coded Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Level; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    trigger OnInsert()
    begin
    end;
}

page 50212 "TV Coded Info"
{
    PageType = CardPart;
    SourceTable = "TV Coded Row";
    layout { area(Content) { field(Name; Rec.Name) { } } }

    procedure SetRow(EntryNo: Integer)
    begin
        Rec.SetRange("Entry No.", EntryNo);
        CurrPage.Update(false);
    end;
}

page 50213 "TV Tree Styled Coded"
{
    PageType = List;
    SourceTable = "TV Coded Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field(Name; Rec.Name) { StyleExpr = StyleVar; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "TV Coded Info") { }
        }
    }
    var
        IndentVar: Integer;
        StyleVar: Text;

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        StyleVar := 'Strong';
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Info.Page.SetRow(Rec."Entry No.");
    end;
}

page 50214 "TV Field Tree"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = Rec.Level;
                TreeInitialState = CollapseAll;
                field(Name; Rec.Name) { }
                field(Seen; Seen) { }
            }
        }
    }
    var
        Seen: Integer;

    trigger OnAfterGetCurrRecord()
    var
        Other: Record "TV Row";
    begin
        Other.Copy(Rec);
        Seen := Other.Count();
    end;
}

page 50215 "TV Event Tree"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = Rec.Level;
                field(Name; Rec.Name) { }
            }
        }
    }
}

codeunit 50216 "TV Event Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"TV Event Tree", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Current(var Rec: Record "TV Row")
    begin
    end;
}

page 50217 "TV Field Styled"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = Rec.Level;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { StyleExpr = StyleVar; }
            }

        }
        area(FactBoxes)
        {
            part(Info; "TV Info") { }
        }
    }
    var
        IndentVar: Integer;
        StyleVar: Text;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        StyleVar := 'Strong';
        Log.Add();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Info.Page.SetRow(Rec."Entry No.");
    end;
}

page 50218 "TV Bool Styled"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { Style = Strong; StyleExpr = IsLate; }
            }

        }
        area(FactBoxes)
        {
            part(Info; "TV Info") { }
        }
    }
    var
        IndentVar: Integer;
        IsLate: Boolean;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        IsLate := true;
        Log.Add();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Info.Page.SetRow(Rec."Entry No.");
    end;
}

page 50219 "TV Outside Styled"
{
    PageType = List;
    SourceTable = "TV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowAsTree = true;
                IndentationColumn = IndentVar;
                TreeInitialState = CollapseAll;
                field("Entry No."; Rec."Entry No.") { }
                field(Name; Rec.Name) { }
            }
            group(Below)
            {
                field(Shown; Rec.Name) { StyleExpr = StyleVar; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "TV Info") { }
        }
    }
    var
        IndentVar: Integer;
        StyleVar: Text;
        Log: Codeunit "TV Log";

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Level;
        StyleVar := 'Strong';
        Log.Add();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Info.Page.SetRow(Rec."Entry No.");
    end;
}

codeunit 50208 "TV Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "TV Log";

    local procedure Seed(GroupCode: Code[10]; FirstEntry: Integer; Count: Integer; Every: Integer)
    var
        Row: Record "TV Row";
        i: Integer;
    begin
        if FirstEntry = 1 then
            Row.DeleteAll();
        for i := 1 to Count do begin
            Row.Init();
            Row."Group Code" := GroupCode;
            Row."Entry No." := FirstEntry + i - 1;
            Row.Level := 1;
            if (i - 1) mod Every = 0 then
                Row.Level := 0;
            Row.Name := 'N' + Format(Row."Entry No.", 0, 9);
            Row.Insert();
        end;
        Log.Take();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, was %2', Expected, Actual);
    end;

    [Test]
    procedure ShortView_AsBefore()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 10, 5);
        P.OpenView();
        Check(Format(Log.Take()), '11');
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Level: Integer)
    var
        Row: Record "TV Row";
    begin
        Row."Group Code" := GroupCode;
        Row."Entry No." := EntryNo;
        Row.Level := Level;
        Row.Name := GroupCode + Format(EntryNo, 0, 9);
        Row.Insert();
    end;

    local procedure Walk(var P: TestPage "TV Tree") Shown: Text
    begin
        P.First();
        repeat
            Shown += P.Name.Value() + ',';
        until not P.Next();
    end;

    // No single key field tells the hidden row (G,2) from the shown ones: (H,2) shows its entry number, (G,1) its group.
    [Test]
    procedure Served_RowsCutPageCodeSeesAllRows()
    var
        P: TestPage "TV Field Tree";
    begin
        SeedRepeatingKeys();
        P.OpenView();
        P.First();
        P.Expand(true);
        P.Next();
        Check(P.Name.Value() + ' ' + Format(P.Seen.AsInteger()), 'G2 4');
    end;

    local procedure SeedRepeatingKeys()
    var
        Row: Record "TV Row";
    begin
        Row.DeleteAll();
        AddRow('G', 1, 0);
        AddRow('G', 2, 1);
        AddRow('H', 1, 0);
        AddRow('H', 2, 1);
    end;

    [Test]
    procedure Served_HiddenRowNoKeyFieldTells()
    var
        P: TestPage "TV Tree";
        Row: Record "TV Row";
    begin
        Row.DeleteAll();
        AddRow('G', 1, 0);
        AddRow('G', 2, 1);
        AddRow('H', 1, 0);
        AddRow('H', 2, 0);
        P.OpenView();
        Check(Walk(P), 'G1,H1,H2,');
        Check(P.Filter.GetFilter("Group Code") + P.Filter.GetFilter("Entry No."), '');
        P.First();
        P.Expand(true);
        Check(Walk(P), 'G1,G2,H1,H2,');
    end;

    [Test]
    procedure Served_StyledOpen()
    var
        P: TestPage "TV Tree Styled";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
        Check(Format(Log.Take()), '48');
        Check(P.Info.Name.Value(), 'N1');
    end;

    [Test]
    procedure Served_StyledFilterAndExpand()
    var
        P: TestPage "TV Tree Styled";
        Row: Record "TV Row";
    begin
        Seed('G', 1, 45, 5);
        Seed('H', 1001, 30, 5);
        P.OpenView();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'H');
        Check(Format(Log.Take()), '33');
        Row.Get('H', 1006);
        P.GoToRecord(Row);
        P.Expand(true);
        Row.Get('H', 1007);
        P.GoToRecord(Row);
        Check(P.Info.Name.Value(), 'N1007');
    end;

    [Test]
    procedure Served_StyledTableWithCode()
    var
        P: TestPage "TV Tree Styled Coded";
        Row: Record "TV Coded Row";
        i: Integer;
    begin
        for i := 1 to 45 do begin
            Row."Entry No." := i;
            Row.Level := 1;
            if (i - 1) mod 5 = 0 then
                Row.Level := 0;
            Row.Insert();
        end;
        P.OpenView();
        P.First();
    end;

    [Test]
    procedure Served_GoToMissShowsTheLastRow()
    var
        P: TestPage "TV Tree";
        Row: Record "TV Row";
    begin
        Seed('G', 1, 51, 5);
        P.OpenView();
        Row.Get('G', 46);
        P.GoToRecord(Row);
        Row.Get('G', 47);
        if P.GoToRecord(Row) then
            Error('found');
        Check(P.Facts.Name.Value(), 'N51');
    end;

    [Test]
    procedure Served_ShortFilterWithoutTheRow()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 60, 5);
        Seed('H', 1001, 10, 5);
        P.OpenView();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'H');
        Check(Format(Log.Take()), '10');
    end;

    [Test]
    procedure Served_TwentyOneRows()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 21, 5);
        P.OpenView();
        Check(Format(Log.Take()), '23');
    end;

    [Test]
    procedure Served_PinnedShapeWalk()
    var
        P: TestPage "TV Tree Pinned";
    begin
        Seed('G', 1, 25, 5);
        P.OpenView();
        Log.Take();
        P.First();
        while P.Next() do;
        P.Close();
        Check(Format(Log.Take()), '1');
    end;

    [Test]
    procedure Refused_NextAfterLongView()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 51, 5);
        P.OpenView();
        P.Next();
    end;

    [Test]
    procedure Refused_ExpandFalse()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 51, 5);
        P.OpenView();
        P.Expand(false);
    end;

    [Test]
    procedure Refused_ShortFilterKeepsTheRow()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 51, 5);
        P.OpenView();
        P.Filter.SetFilter("Entry No.", '1..10');
    end;

    [Test]
    procedure Refused_GoToKeyOnThePinnedShape()
    var
        P: TestPage "TV Tree Pinned";
    begin
        Seed('G', 1, 25, 5);
        P.OpenView();
        P.GoToKey('G', 6);
    end;

    [Test]
    procedure Refused_AllLevelZero()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 45, 1);
        P.OpenView();
    end;

    [Test]
    procedure Refused_OtherLevels()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 45, 3);
        P.OpenView();
    end;

    [Test]
    procedure Refused_ExactlyOneWindow()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 20, 5);
        P.OpenView();
    end;

    [Test]
    procedure Refused_ExpandAll()
    var
        P: TestPage "TV Tree ExpandAll";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
    end;

    [Test]
    procedure Refused_NoPart()
    var
        P: TestPage "TV Tree No Part";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
    end;

    [Test]
    procedure Refused_CurrRecordTrigger()
    var
        P: TestPage "TV Tree Current";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
    end;

    [Test]
    procedure Served_GoToMissFurtherUp()
    var
        P: TestPage "TV Tree";
        Row: Record "TV Row";
    begin
        Seed('G', 1, 61, 5);
        P.OpenView();
        Row.Get('G', 46);
        P.GoToRecord(Row);
        Row.Get('G', 47);
        if P.GoToRecord(Row) then
            Error('found');
        Check(P.Facts.Name.Value(), 'N61');
    end;

    [Test]
    procedure Refused_WriteOnRowsCut()
    var
        P: TestPage "TV Field Tree";
    begin
        SeedRepeatingKeys();
        P.OpenEdit();
        P.First();
        P.Expand(true);
        P.Name.SetValue('z');
    end;

    [Test]
    procedure Refused_PageEventOnRowsCut()
    var
        P: TestPage "TV Event Tree";
    begin
        SeedRepeatingKeys();
        P.OpenView();
        P.First();
        P.Expand(true);
        P.Next();
    end;

    [Test]
    procedure Kept_FieldTreeWithStyle()
    var
        P: TestPage "TV Field Styled";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
        Check(Format(Log.Take()), '22');
        P.IsExpanded();
    end;

    [Test]
    procedure Refused_FilterAfterWalkStyled()
    var
        P: TestPage "TV Tree Styled";
    begin
        Seed('G', 1, 45, 5);
        Seed('H', 1001, 30, 5);
        P.OpenView();
        P.First();
        P.Next();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G');
        Error('served, reads %1', Log.Take());
    end;

    [Test]
    procedure Refused_FilterAfterExpandStyled()
    var
        P: TestPage "TV Tree Styled";
    begin
        Seed('G', 1, 45, 5);
        Seed('H', 1001, 30, 5);
        P.OpenView();
        P.First();
        P.Expand(true);
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G');
        Error('served, reads %1', Log.Take());
    end;

    [Test]
    procedure Refused_FilterAfterExpandLinked()
    var
        P: TestPage "TV Tree";
    begin
        Seed('G', 1, 45, 5);
        Seed('H', 1001, 30, 5);
        P.OpenView();
        P.Expand(true);
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G');
        Error('served, reads %1', Log.Take());
    end;

    [Test]
    procedure Refused_FilterAfterWriteBetween()
    var
        P: TestPage "TV Tree Styled";
        Row: Record "TV Row";
    begin
        Seed('G', 1, 45, 5);
        Seed('H', 1001, 30, 5);
        P.OpenView();
        Row.Get('G', 3);
        Row.Name := 'z';
        Row.Modify();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G');
        Error('served, reads %1', Log.Take());
    end;

    [Test]
    procedure Refused_BooleanStyleExpr()
    var
        P: TestPage "TV Bool Styled";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
    end;

    [Test]
    procedure Refused_StyleOutsideRepeater()
    var
        P: TestPage "TV Outside Styled";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
    end;

    [Test]
    procedure Refused_GoToMissStyled()
    var
        P: TestPage "TV Tree Styled";
        Row: Record "TV Row";
    begin
        Seed('G', 1, 45, 5);
        P.OpenView();
        Row.Get('G', 2);
        P.GoToRecord(Row);
    end;

    [Test]
    procedure Refused_ExpandWithUnsavedEdit()
    var
        P: TestPage "TV Field Tree";
    begin
        SeedRepeatingKeys();
        P.OpenEdit();
        P.First();
        P.Name.SetValue('z');
        P.Expand(true);
        P.Next();
    end;
}

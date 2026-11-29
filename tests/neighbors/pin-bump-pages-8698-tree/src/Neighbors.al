// Neighbors of the refusal of CurrPage.Update in a repeater control's OnValidate on a tree List page off the measured cells
// (al-vm pages/validate_view_refresh.rs `tree_update_off_cells`). Rows A (G0), B (G1), C (G1) under B.

table 99520 "NB TU Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Entry No."; Integer) { }
        field(3; Name; Text[30]) { }
        field(4; Indentation; Integer) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
    }
}

codeunit 99521 "NB TU Log"
{
    SingleInstance = true;

    var
        Buffer: Text;

    procedure Add(Entry: Text)
    begin
        Buffer += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Buffer;
        Buffer := '';
        exit(Result);
    end;
}

// The refused shape: a tree List over the database table, a repeater control bound to a field, Update(false) in its OnValidate.
page 99522 "NB TU Tree False"
{
    PageType = List;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
                field(Other; OtherText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
        OtherText: Text[30];
}

// The same with Update(true).
page 99523 "NB TU Tree True"
{
    PageType = List;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

// The same code without ShowAsTree.
page 99524 "NB TU Flat"
{
    PageType = List;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

// The tree as a Worksheet.
page 99525 "NB TU Tree Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

// The tree over a temporary table, filled in OnOpenPage.
page 99526 "NB TU Tree Temp"
{
    PageType = List;
    SourceTable = "NB TU Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        Row: Record "NB TU Row";
    begin
        if Row.FindSet() then
            repeat
                Rec := Row;
                Rec.Insert();
            until Row.Next() = 0;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

// The tree whose OnValidate calls no CurrPage.Update.
page 99527 "NB TU Tree NoUpdate"
{
    PageType = List;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('V(' + Rec.Name + ')');
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

// Page 97718 of TreeValidateFilterRefresh.al line for line (a measured cell page), its table 97716 and its log's Add.
page 99528 "NB TU Issue Tree"
{
    PageType = List;
    SourceTable = "NB TU Row";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = Name;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(Name; Rec.Name)
                {
                    trigger OnValidate()
                    begin
                        Rec.SetRange("Group Code", 'G1');
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB TU Log";
}

codeunit 99530 "NB TU Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB TU Log";

    local procedure Initialize()
    var
        Row: Record "NB TU Row";
    begin
        Row.DeleteAll();
        AddRow('G0', 1, 'A', 0);
        AddRow('G1', 2, 'B', 0);
        AddRow('G1', 3, 'C', 1);
        Commit();
        Log.Take();
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Name: Text[30]; Indentation: Integer)
    var
        Row: Record "NB TU Row";
    begin
        Row."Group Code" := GroupCode;
        Row."Entry No." := EntryNo;
        Row.Name := Name;
        Row.Indentation := Indentation;
        Row.Insert();
    end;

    [Test]
    procedure TreeList_VariableControl_MainKept()
    var
        P: TestPage "NB TU Tree False";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Other.SetValue('X');
        P.Close();
    end;

    [Test]
    procedure TreeList_ActionUpdate_MainKept()
    var
        P: TestPage "NB TU Tree False";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Refresh.Invoke();
        P.Close();
    end;

    [Test]
    procedure FlatList_UpdateFalse_MainKept()
    var
        P: TestPage "NB TU Flat";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('C2');
        P.Close();
    end;

    [Test]
    procedure TreeWorksheet_UpdateFalse_MainKept()
    var
        P: TestPage "NB TU Tree Worksheet";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('B2');
        P.Close();
    end;

    [Test]
    procedure TreeTemp_UpdateFalse_MainKept()
    var
        P: TestPage "NB TU Tree Temp";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('B2');
        P.Close();
    end;

    [Test]
    procedure TreeList_NoUpdate_MainKept()
    var
        P: TestPage "NB TU Tree NoUpdate";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('B2');
        P.Close();
    end;

    [Test]
    procedure IssueTree_Cell_AsBefore()
    var
        P: TestPage "NB TU Issue Tree";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('C2');
        P.First();
        P.Close();
    end;
}

codeunit 99531 "NB TU Refused 1"
{
    Subtype = Test;

    var
        Log: Codeunit "NB TU Log";

    local procedure Initialize()
    var
        Row: Record "NB TU Row";
    begin
        Row.DeleteAll();
        AddRow('G0', 1, 'A', 0);
        AddRow('G1', 2, 'B', 0);
        AddRow('G1', 3, 'C', 1);
        Commit();
        Log.Take();
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Name: Text[30]; Indentation: Integer)
    var
        Row: Record "NB TU Row";
    begin
        Row."Group Code" := GroupCode;
        Row."Entry No." := EntryNo;
        Row.Name := Name;
        Row.Indentation := Indentation;
        Row.Insert();
    end;

    [Test]
    procedure TreeList_UpdateFalse_Refused()
    var
        P: TestPage "NB TU Tree False";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('B2');
        P.Close();
    end;
}

codeunit 99532 "NB TU Refused 2"
{
    Subtype = Test;

    var
        Log: Codeunit "NB TU Log";

    local procedure Initialize()
    var
        Row: Record "NB TU Row";
    begin
        Row.DeleteAll();
        AddRow('G0', 1, 'A', 0);
        AddRow('G1', 2, 'B', 0);
        AddRow('G1', 3, 'C', 1);
        Commit();
        Log.Take();
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Name: Text[30]; Indentation: Integer)
    var
        Row: Record "NB TU Row";
    begin
        Row."Group Code" := GroupCode;
        Row."Entry No." := EntryNo;
        Row.Name := Name;
        Row.Indentation := Indentation;
        Row.Insert();
    end;

    [Test]
    procedure TreeList_UpdateTrue_Refused()
    var
        P: TestPage "NB TU Tree True";
    begin
        Initialize();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('B2');
        P.Close();
    end;
}

codeunit 99533 "NB TU Refused 3"
{
    Subtype = Test;

    var
        Log: Codeunit "NB TU Log";

    local procedure Initialize()
    var
        Row: Record "NB TU Row";
    begin
        Row.DeleteAll();
        AddRow('G0', 1, 'A', 0);
        AddRow('G1', 2, 'B', 0);
        AddRow('G1', 3, 'C', 1);
        Commit();
        Log.Take();
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Name: Text[30]; Indentation: Integer)
    var
        Row: Record "NB TU Row";
    begin
        Row."Group Code" := GroupCode;
        Row."Entry No." := EntryNo;
        Row.Name := Name;
        Row.Indentation := Indentation;
        Row.Insert();
    end;

    [Test]
    procedure IssueTree_FourRows_OffCells_Refused()
    var
        P: TestPage "NB TU Issue Tree";
    begin
        Initialize();
        AddRow('G2', 4, 'D', 0);
        Commit();
        P.OpenEdit();
        P.Last();
        P.Name.SetValue('D2');
        P.Close();
    end;
}

// Neighbors of the tree refusal's carve-out (al-vm pages/validate_view_refresh.rs `tree_update_keeps_mains_path`): off the
// cells, CurrPage.Update(true) whose filter left the page's row out of the view keeps main's path; Update(false) that drops the
// row refuses. Rows A (G0), B (G1), C (G1) under B; the OnValidate filters to G0.

page 99534 "NB TU Tree True Drop"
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
                        Rec.SetRange("Group Code", 'G0');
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

page 99535 "NB TU Tree False Drop"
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
                        Rec.SetRange("Group Code", 'G0');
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

codeunit 99536 "NB TU Drop Main"
{
    Subtype = Test;

    // Update(true) from B, which the G0 filter leaves out: main's path on both binaries.
    [Test]
    procedure TreeTrue_RowDropped_MainKept()
    var
        P: TestPage "NB TU Tree True Drop";
    begin
        Initialize();
        P.OpenEdit();
        P.Next();
        P.Name.SetValue('B2');
        P.Close();
    end;

    local procedure Initialize()
    var
        Row: Record "NB TU Row";
        Log: Codeunit "NB TU Log";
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
}

codeunit 99537 "NB TU Drop Refused"
{
    Subtype = Test;

    // Update(false) from B, which the G0 filter leaves out: refused.
    [Test]
    procedure TreeFalse_RowDropped_Refused()
    var
        P: TestPage "NB TU Tree False Drop";
        Row: Record "NB TU Row";
        Log: Codeunit "NB TU Log";
    begin
        Row.DeleteAll();
        Row."Group Code" := 'G0';
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert();
        Row."Group Code" := 'G1';
        Row."Entry No." := 2;
        Row.Name := 'B';
        Row.Insert();
        Commit();
        Log.Take();
        P.OpenEdit();
        P.Next();
        P.Name.SetValue('B2');
        P.Close();
    end;
}

codeunit 99538 "NB TU Kept Refused"
{
    Subtype = Test;

    // Update(true) from A, which the G0 filter keeps: refused (TreeValidateFilterRefresh.al:830 contradicts main).
    [Test]
    procedure TreeTrue_RowKept_Refused()
    var
        P: TestPage "NB TU Tree True Drop";
        Row: Record "NB TU Row";
        Log: Codeunit "NB TU Log";
    begin
        Row.DeleteAll();
        Row."Group Code" := 'G0';
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Insert();
        Row."Group Code" := 'G1';
        Row."Entry No." := 2;
        Row.Name := 'B';
        Row.Insert();
        Commit();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('A2');
        P.Close();
    end;
}

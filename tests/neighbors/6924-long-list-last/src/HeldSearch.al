// Searches and page moves next to the cells of HeldView.al, on a list whose whole view the client holds. Each log is the measured
// BC log of the cell named beside the test (corpus pull request 2632). The column function that fails is not measured.
page 63555 "NB LL H GPl"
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
        Held.Add('R' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63556 "NB LL H GCVa"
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
                field(VarCol; Shown) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add('R' + Format(Rec.Id));
        Shown := 'w' + Format(Rec.Id);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
        Shown := 'w' + Format(Rec.Id);
    end;

    var
        Held: Codeunit "NB LL Held Log";
        Shown: Text;
}

page 63557 "NB LL H Fails"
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
                field(CalcCol; Calc()) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Held.Add('R' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    local procedure Calc(): Text
    begin
        if Switch.Armed() and (Rec.Id = 1) then
            Error('calc failed');
        exit('v' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
        Switch: Codeunit "NB LL Held Switch";
}

codeunit 63558 "NB LL Held Switch"
{
    SingleInstance = true;

    var
        IsArmed: Boolean;

    procedure Arm(Value: Boolean)
    begin
        IsArmed := Value;
    end;

    procedure Armed(): Boolean
    begin
        exit(IsArmed);
    end;
}

codeunit 63559 "NB LL Held Search"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Held: Codeunit "NB LL Held Log";
        Switch: Codeunit "NB LL Held Switch";
        Moved: Boolean;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Held.Take();
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Cell GCPl_Edit_N3R_Bl_FnBlankValue.
    [Test]
    procedure BlankValue_FromBlankLine_Forward()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Moved := P.Next();
        Held.Take();
        Moved := P.FindNextField(P.Name, '');
        Check('');
    end;

    // Cell GCPl_Edit_N3R_Bl_FpBlankValue.
    [Test]
    procedure BlankValue_FromBlankLine_Backward()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Moved := P.Next();
        Held.Take();
        Moved := P.FindPreviousField(P.Name, '');
        Check('R3;R3;C3;R2;R2;C2;R1;R1;C1;C0;');
    end;

    // Cell GCPl_Edit_N3R_Lst_FpBlankValue.
    [Test]
    procedure BlankValue_FromRow()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindPreviousField(P.Name, '');
        Check('R2;R2;C2;R1;R1;C1;R3;R3;C3;');
    end;

    // Cell GCFn_View_K3R_Lst_FnCur.
    [Test]
    procedure FunctionColumn_Hit_AfterLast()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindNextField(P.CalcCol, 'v3');
        Check('');
    end;

    // Cell GCFn_Edit_K3R_Bl_FnM.
    [Test]
    procedure FunctionColumn_Hit_FromBlankLine()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Moved := P.Next();
        Held.Take();
        Moved := P.FindNextField(P.CalcCol, 'v2');
        Check('');
    end;

    // Cell GCVa_Edit_W3R_Lst_FnCur.
    [Test]
    procedure VariableColumn_FindNext_LastRow()
    var
        P: TestPage "NB LL H GCVa";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindNextField(P.VarCol, 'w3');
        Check('C0;R3;R3;C3;');
    end;

    // Cell NTPl_Find_3R_Lst_Next.
    [Test]
    procedure FindList_NoRowTriggers_Next()
    var
        P: TestPage "NB LL H NTPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Next();
        Check('');
    end;

    // Cell GCPl_View_3R_Gk_MissFn.
    [Test]
    procedure Miss_FromMiddleRow_Forward()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.FindNextField(P.Name, 'zzz');
        Check('R3;R3;C3;R2;R2;C2;');
    end;

    // Cell GCPl_View_3R_Lst_MissFp.
    [Test]
    procedure Miss_FromLastRow_Backward()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindPreviousField(P.Name, 'zzz');
        Check('R2;R2;C2;R1;R1;C1;R3;R3;C3;');
    end;

    // Cell GPl_Edit_20R_Lst_MissFf.
    [Test]
    procedure Miss_AfterLast_20Rows_BlankLine()
    var
        P: TestPage "NB LL H GPl";
    begin
        Held.Fill(20);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('');
    end;

    // Not measured: the column function raises an error while the search reads the rows.
    [Test]
    procedure Unmeasured_FunctionColumn_Fails()
    var
        P: TestPage "NB LL H Fails";
    begin
        Held.Fill(3);
        Switch.Arm(false);
        P.OpenView();
        Moved := P.Last();
        Switch.Arm(true);
        asserterror Moved := P.FindFirstField(P.CalcCol, 'v2');
        Switch.Arm(false);
        if GetLastErrorText() <> 'calc failed' then
            Error('got %1', GetLastErrorText());
    end;

    // Main refuses this one: it is last, so that no other test of the codeunit runs after a refused one.
    // Cell GPl_View_20R_Lst_MissFf.
    [Test]
    procedure Miss_AfterLast_20Rows_GetRecordAlone()
    var
        P: TestPage "NB LL H GPl";
    begin
        Held.Fill(20);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('');
    end;
}

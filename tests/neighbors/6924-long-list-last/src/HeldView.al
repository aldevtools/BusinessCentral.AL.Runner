// The steps on a list whose whole view the client holds (`held_visits` in crates/al-vm/src/pages/held_view_steps.rs). Each test
// is one cell of the table behind corpus pull request 2632: the moves before the step, the step, and its log (R =
// OnAfterGetRecord, C = OnAfterGetCurrRecord, F = the function column, F(..) and N(..) = OnFindRecord and OnNextRecord).

codeunit 63546 "NB LL Held Log"
{
    SingleInstance = true;

    var
        Entries: List of [Text];

    procedure Add(Entry: Text)
    begin
        Entries.Add(Entry);
    end;

    procedure Take() Result: Text
    var
        Entry: Text;
    begin
        foreach Entry in Entries do
            Result += Entry + ';';
        Clear(Entries);
    end;

    procedure Fill(Count: Integer)
    var
        Row: Record "NB LL Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to Count do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'N' + Format(i);
            Row.Insert();
        end;
        Clear(Entries);
    end;
}

page 63547 "NB LL H GCPl"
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

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63548 "NB LL H GCFn"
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
        Held.Add('F' + Format(Rec.Id));
        exit('v' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63549 "NB LL H CPl"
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

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63550 "NB LL H GCPlF"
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
        Held.Add('F(' + Which + ')=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Held.Add('N(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Held.Add('R' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63551 "NB LL H NTPlF"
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
        Held.Add('F(' + Which + ')=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Held.Add('N(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63552 "NB LL H GFn"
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

    local procedure Calc(): Text
    begin
        Held.Add('F' + Format(Rec.Id));
        exit('v' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63553 "NB LL H GPlF"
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
        Held.Add('F(' + Which + ')=' + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Held.Add('N(' + Format(Steps) + ')=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Held.Add('R' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

codeunit 63554 "NB LL Held"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Held: Codeunit "NB LL Held Log";
        Moved: Boolean;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Held.Take();
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure GCPl_Edit_3R_Lst_MissFf()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('R1;R1;C1;R2;R2;C2;R3;R3;C3;C0;R3;R3;C3;');
    end;

    [Test]
    procedure GCPl_Edit_3R_Nxt_LastEnd()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        while P.Next() do;
        Held.Take();
        Moved := P.Last();
        Check('C0;C0;R3;R3;C3;');
    end;

    [Test]
    procedure GCPl_Edit_3R_Gk_LastEnd()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.GoToKey(3);
        Held.Take();
        Moved := P.Last();
        Check('C0;R3;R3;C3;');
    end;

    [Test]
    procedure GCPl_Edit_3R_Open_MissFn()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Held.Take();
        Moved := P.FindNextField(P.Name, 'zzz');
        Check('R2;R2;C2;R3;R3;C3;C0;R1;R1;C1;');
    end;

    [Test]
    procedure GCPl_Edit_3R_Nxt_GrM()
    var
        P: TestPage "NB LL H GCPl";
        Row: Record "NB LL Row";
    begin
        Held.Fill(3);
        P.OpenEdit();
        while P.Next() do;
        Held.Take();
        Row.Get(2);
        Moved := P.GoToRecord(Row);
        Check('R1;R1;C1;R2;R2;C2;');
    end;

    [Test]
    procedure GCPl_Edit_3R_Gk_GkUp()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.GoToKey(2);
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(1);
        Check('R1;R1;C1;');
    end;

    [Test]
    procedure GCPl_View_3R_Lst_Last2()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure GCPl_View_3R_Nxt_MissFp()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        while P.Next() do;
        Held.Take();
        Moved := P.FindPreviousField(P.Name, 'zzz');
        Check('R2;R2;C2;R1;R1;C1;R3;R3;C3;');
    end;

    [Test]
    procedure GCPl_View_3R_Gk_GkDn()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(3);
        Check('R1;R1;C1;R2;R2;C2;R3;R3;C3;');
    end;

    [Test]
    procedure GCPl_View_3R_Nxt_Next()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(3);
        P.OpenView();
        while P.Next() do;
        Held.Take();
        Moved := P.Next();
        Check('');
    end;

    [Test]
    procedure GCPl_Edit_61R_Gk_MissFn()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(61);
        P.OpenEdit();
        Moved := P.GoToKey(60);
        Held.Take();
        Moved := P.FindNextField(P.Name, 'zzz');
        Check('R61;R61;C61;C0;R60;R60;C60;');
    end;

    [Test]
    procedure GCPl_View_20R_Gk_LastEnd()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(20);
        P.OpenView();
        Moved := P.GoToKey(20);
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure GCFn_View_3R_Lst_GkUp()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(1);
        Check('R1;R1;F1;C1;F1;');
    end;

    [Test]
    procedure GCFn_View_3R_Open_GrM()
    var
        P: TestPage "NB LL H GCFn";
        Row: Record "NB LL Row";
    begin
        Held.Fill(3);
        P.OpenView();
        Held.Take();
        Row.Get(2);
        Moved := P.GoToRecord(Row);
        Check('R2;R2;F2;C2;F2;');
    end;

    [Test]
    procedure GCFn_View_3R_Nxt_MissFf()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenView();
        while P.Next() do;
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('R1;R1;F1;C1;F1;R2;R2;F2;C2;F2;R3;R3;F3;C3;F3;');
    end;

    [Test]
    procedure GCFn_Edit_3R_Lst_Last2()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('F0;C0;F0;F0;C0;F0;R3;R3;F3;C3;F3;');
    end;

    [Test]
    procedure GCFn_Edit_3R_Nxt_Next()
    var
        P: TestPage "NB LL H GCFn";
    begin
        Held.Fill(3);
        P.OpenEdit();
        while P.Next() do;
        Held.Take();
        Moved := P.Next();
        Check('');
    end;

    [Test]
    procedure CPl_Edit_3R_Lst_Last2()
    var
        P: TestPage "NB LL H CPl";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('C0;C0;C3;');
    end;

    [Test]
    procedure CPl_View_3R_Lst_Last2()
    var
        P: TestPage "NB LL H CPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure CPl_View_3R_Gk_MissFf()
    var
        P: TestPage "NB LL H CPl";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('C1;C2;C3;C2;');
    end;

    [Test]
    procedure GCPl_Find_3R_Lst_Last2()
    var
        P: TestPage "NB LL H GCPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure GCPl_Find_3R_Lst_Prev1()
    var
        P: TestPage "NB LL H GCPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Moved := P.First();
        Held.Take();
        Moved := P.Previous();
        Check('');
    end;

    [Test]
    procedure NTPl_Find_3R_Lst_Last2()
    var
        P: TestPage "NB LL H NTPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure NTPl_Find_3R_Nxt_Next()
    var
        P: TestPage "NB LL H NTPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        while P.Next() do;
        Held.Take();
        Moved := P.Next();
        Check('');
    end;

    [Test]
    procedure GFn_Edit_3R_Lst_MissFf()
    var
        P: TestPage "NB LL H GFn";
    begin
        Held.Fill(3);
        P.OpenEdit();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('F0;');
    end;

    [Test]
    procedure GFn_View_3R_Lst_MissFf()
    var
        P: TestPage "NB LL H GFn";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('');
    end;

    [Test]
    procedure GCPl_View_2R_Lst_MissFp()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(2);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindPreviousField(P.Name, 'zzz');
        Check('R1;R1;C1;R2;R2;C2;');
    end;

    [Test]
    procedure GPl_Find_2R_Open_Prev1()
    var
        P: TestPage "NB LL H GPlF";
    begin
        Held.Fill(2);
        P.OpenView();
        Held.Take();
        Moved := P.Previous();
        Check('');
    end;

    [Test]
    procedure GPl_Find_2R_Lst_MissFp()
    var
        P: TestPage "NB LL H GPlF";
    begin
        Held.Fill(2);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.FindPreviousField(P.Name, 'zzz');
        Check('');
    end;

    [Test]
    procedure NTPl_Find_30R_Gk_GkUp()
    var
        P: TestPage "NB LL H NTPlF";
    begin
        Held.Fill(30);
        P.OpenView();
        Moved := P.GoToKey(29);
        Moved := P.GoToKey(15);
        Held.Take();
        Moved := P.GoToKey(7);
        Check('');
    end;

    [Test]
    procedure Unmeasured_Filtered_3Rows_Last_Last()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Held.Fill(4);
        P.OpenView();
        P.Filter.SetFilter(Id, '..3');
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure GCPl_Find_3R_Gk_GkUp()
    var
        P: TestPage "NB LL H GCPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(1);
        Check('R1;F(=)=Yes;R1;C1;');
    end;

    [Test]
    procedure GCPl_Find_3R_Nxt_MissFn()
    var
        P: TestPage "NB LL H GCPlF";
    begin
        Held.Fill(3);
        P.OpenView();
        while P.Next() do;
        Held.Take();
        Moved := P.FindNextField(P.Name, 'zzz');
        Check('');
    end;

    [Test]
    procedure Unmeasured_DeletedRow_3Rows_Last_FindFirstField()
    var
        P: TestPage "NB LL H GCPl";
        Row: Record "NB LL Row";
    begin
        Held.Fill(3);
        P.OpenView();
        Moved := P.Last();
        Row.Get(2);
        Row.Delete();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('not measured, the step is refused');
    end;

}

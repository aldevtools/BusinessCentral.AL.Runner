// The kinds of list whose whole view the client holds (`HeldKind`), each with one difference from the plain list, and the
// kinds the gate leaves to the older answers. Letters as in HeldView.al. The expected logs are cells of corpus PR 2632.
table 63569 "NB LL Sorted"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Sort; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(BySort; Sort) { }
    }
}

page 63560 "NB LL K Part"
{
    PageType = ListPart;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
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
        Held.Add('R' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Held.Add('C' + Format(Rec.Id));
    end;

    var
        Held: Codeunit "NB LL Held Log";
}

page 63561 "NB LL K Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(Lines; "NB LL K Part") { ApplicationArea = All; }
        }
    }
}

page 63562 "NB LL K Key"
{
    PageType = List;
    SourceTable = "NB LL Sorted";
    SourceTableView = sorting(Sort);
    ApplicationArea = All;
    Editable = false;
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

page 63563 "NB LL K Desc"
{
    PageType = List;
    SourceTable = "NB LL Row";
    SourceTableView = sorting(Id) order(descending);
    ApplicationArea = All;
    Editable = false;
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

page 63564 "NB LL K FindAlone"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    Editable = false;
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

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Held.Add('F(' + Which + ')=' + Format(Found));
        exit(Found);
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

page 63565 "NB LL K Styled"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    Editable = false;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; StyleExpr = Look; }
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
        Look: Text;
}

page 63566 "NB LL K StyledFind"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    Editable = false;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; StyleExpr = Look; }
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
        Look: Text;
}

page 63567 "NB LL K DescFind"
{
    PageType = List;
    SourceTable = "NB LL Row";
    SourceTableView = sorting(Id) order(descending);
    ApplicationArea = All;
    Editable = false;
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

page 63568 "NB LL K ExtraRow"
{
    PageType = List;
    SourceTable = "NB LL Row";
    ApplicationArea = All;
    Editable = false;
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
        if (Moved = 0) and (Steps = 1) and (Rec.Id = 20) then begin
            Rec.Id := 21;
            Moved := 1;
        end;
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

codeunit 63569 "NB LL Held Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Held: Codeunit "NB LL Held Log";
        Moved: Boolean;

    local procedure Fill(Count: Integer)
    var
        Sorted: Record "NB LL Sorted";
        i: Integer;
    begin
        Sorted.DeleteAll();
        for i := 1 to Count do begin
            Sorted.Init();
            Sorted.Id := i;
            Sorted.Name := 'N' + Format(i);
            Sorted.Sort := Count + 1 - i;
            Sorted.Insert();
        end;
        Held.Fill(Count);
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Held.Take();
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure GCFiltView_3R_Lst_MissFf()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Fill(5);
        P.OpenView();
        P.Filter.SetFilter(Id, '3..5');
        Moved := P.Last();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('R3;R3;C3;R4;R4;C4;R5;R5;C5;');
    end;

    [Test]
    procedure GCPartView_3R_Lst_Last2()
    var
        P: TestPage "NB LL K Card";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.Lines.Last();
        Held.Take();
        Moved := P.Lines.Last();
        Check('');
    end;

    [Test]
    procedure GCPartView_3R_Gk_GkUp()
    var
        P: TestPage "NB LL K Card";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.Lines.GoToKey(2);
        Held.Take();
        Moved := P.Lines.GoToKey(1);
        Check('R1;R1;C1;');
    end;

    [Test]
    procedure GCKeyView_3R_Lst_Last2()
    var
        P: TestPage "NB LL K Key";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('');
    end;

    [Test]
    procedure GCKeyView_3R_Gk_GkUp()
    var
        P: TestPage "NB LL K Key";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(3);
        Check('R3;R3;R3;C3;');
    end;

    [Test]
    procedure GCDescView_3R_Gk_LastM()
    var
        P: TestPage "NB LL K Desc";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.Last();
        Check('R1;R1;C1;');
    end;

    [Test]
    procedure GCOnlyFind_3R_Gk_GkUp()
    var
        P: TestPage "NB LL K FindAlone";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(1);
        Check('R1;F(=)=Yes;R1;C1;');
    end;

    [Test]
    procedure GCStyView_3R_Gk_MissFf()
    var
        P: TestPage "NB LL K Styled";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('R1;R1;C1;R2;R2;C2;R3;R3;C3;R2;R2;C2;');
    end;

    [Test]
    procedure Main_GCDescFind_3R_Gk_GkUp()
    var
        P: TestPage "NB LL K DescFind";
    begin
        Fill(3);
        P.OpenView();
        Moved := P.GoToKey(2);
        Held.Take();
        Moved := P.GoToKey(3);
        Check('R3;F(=)=Yes;R3;C3;');
    end;

    [Test]
    procedure Main_GCStyFind_20R_Gk_LastM()
    var
        P: TestPage "NB LL K StyledFind";
    begin
        Fill(20);
        P.OpenView();
        Moved := P.GoToKey(10);
        Held.Take();
        Moved := P.Last();
        Check('R20;F(=)=Yes;R20;C20;');
    end;

    [Test]
    procedure Main_GCDelView_3R_Open_MissFf()
    var
        P: TestPage "NB LL H GCPl";
        Row: Record "NB LL Row";
    begin
        Fill(3);
        P.OpenView();
        Row.Get(2);
        Row.Delete();
        Held.Take();
        Moved := P.FindFirstField(P.Name, 'zzz');
        Check('R1;C1;R1;C1;R3;R3;C3;R1;R1;C1;');
    end;

    [Test]
    procedure Main_FilterOffTheKey_3R_Lst_Last2()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Fill(3);
        P.OpenView();
        P.Filter.SetFilter(Name, 'N*');
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('not measured');
    end;

    [Test]
    procedure Main_TwoFilters_3R_Lst_Last2()
    var
        P: TestPage "NB LL H GCPl";
    begin
        Fill(5);
        P.OpenView();
        P.Filter.SetFilter(Id, '3..5');
        P.Filter.SetFilter(Name, 'N*');
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('not measured');
    end;

    [Test]
    procedure Main_FilterOnAStyledList_3R_Lst_Last2()
    var
        P: TestPage "NB LL K Styled";
    begin
        Fill(5);
        P.OpenView();
        P.Filter.SetFilter(Id, '3..5');
        Moved := P.Last();
        Held.Take();
        Moved := P.Last();
        Check('not measured');
    end;

    [Test]
    procedure Unmeasured_OnNextRecordGivesAnExtraRow_20R_Gk_GkDn()
    var
        P: TestPage "NB LL K ExtraRow";
    begin
        Fill(20);
        P.OpenView();
        Moved := P.GoToKey(10);
        Held.Take();
        Moved := P.GoToKey(20);
        Check('not measured');
    end;
}

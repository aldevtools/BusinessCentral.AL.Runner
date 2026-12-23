table 79900 "NB BR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79901 "NB BR Log"
{
    SingleInstance = true;

    var
        RaiseMode: Text;
        NewRecordCount: Integer;
        CurrRecordCount: Integer;

    procedure Start(NewRaiseMode: Text)
    var
        Row: Record "NB BR Row";
    begin
        Row.DeleteAll();
        RaiseMode := NewRaiseMode;
        NewRecordCount := 0;
        CurrRecordCount := 0;
        ClearLastError();
    end;

    procedure NewRecords(): Integer
    begin
        exit(NewRecordCount);
    end;

    procedure CurrRecords(): Integer
    begin
        exit(CurrRecordCount);
    end;

    procedure Mode(): Text
    begin
        exit(RaiseMode);
    end;

    procedure CurrRecordRan()
    begin
        CurrRecordCount += 1;
    end;

    procedure NewRecordRan()
    begin
        NewRecordCount += 1;
        if RaiseMode = 'error' then
            Error('NB BR new record raised');
    end;
}

page 79902 "NB BR Base"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79903 "NB BR LitFalse"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = false;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79904 "NB BR LitTrue"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = true;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79905 "NB BR NoProp"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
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

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79906 "NB BR Proc"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = IsEd();
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;

    local procedure IsEd(): Boolean
    begin
        exit(Gate <> 999999999);
    end;
}

page 79907 "NB BR PageFalse"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79908 "NB BR CurrFalse"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        CurrPage.Editable(false);
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79909 "NB BR NoIns"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79910 "NB BR PlusBase"
{
    PageType = ListPlus;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Top) { field(Note; Rec.Name) { ApplicationArea = All; } }
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79911 "NB BR PlusFree"
{
    PageType = ListPlus;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Top) { field(Note; Rec.Name) { ApplicationArea = All; } }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79912 "NB BR ListBase"
{
    PageType = List;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79913 "NB BR Agcr"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.CurrRecordRan();
    end;

    var
        Gate: Integer;
}

page 79914 "NB BR Parts"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Lnk; Links) { ApplicationArea = All; Visible = false; }
            systempart(Nts; Notes) { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79915 "NB BR Update"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
        CurrPage.Update();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    var
        Gate: Integer;
}

page 79916 "NB BR Full"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = Gate <> 999999999;
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Lnk; Links) { ApplicationArea = All; Visible = false; }
            systempart(Nts; Notes) { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Gate := 999999999;
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
        CurrPage.Update();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.CurrRecordRan();
    end;

    var
        Gate: Integer;
}

page 79917 "NB BR FullFree"
{
    PageType = Worksheet;
    SourceTable = "NB BR Row";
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
        area(FactBoxes)
        {
            systempart(Lnk; Links) { ApplicationArea = All; Visible = false; }
            systempart(Nts; Notes) { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
        CurrPage.Update();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.CurrRecordRan();
    end;

    var
        Gate: Integer;
}


page 79918 "NB BR ListNoProp"
{
    PageType = List;
    SourceTable = "NB BR Row";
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

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;
}

page 79919 "NB BR CardBase"
{
    PageType = Card;
    SourceTable = "NB BR Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 100, 200);
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
        if Log.Mode() = 'testfield' then
            Rec.TestField(Id);
    end;
}

page 79971 "NB BR CardTemp"
{
    PageType = Card;
    SourceTable = "NB BR Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB BR Log";
    begin
        Log.NewRecordRan();
    end;
}

// Neighbors of the refusal of a TestPage Filter.SetFilter on a top-level List whose row trigger is OnAfterGetRecord alone,
// when rows remain (al-vm pages/filter.rs `refuse_filter_landing_after_get_record_only`; ListValidateFilterRefresh.al:934).
// Rows A (G0), B (G1), C (G1). Each page logs its row triggers; each test asserts the runner's log of main.
table 99580 "NB FL Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Group Code"; Code[10]) { }
        field(3; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

codeunit 99580 "NB FL Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Entries;
        Entries := '';
        exit(R);
    end;
}

page 99580 "NB FL AGR List"
{
    PageType = List;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

page 99581 "NB FL Both List"
{
    PageType = List;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

page 99582 "NB FL AGR Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

page 99583 "NB FL Plain List"
{
    PageType = List;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 99584 "NB FL AGR Part"
{
    PageType = ListPart;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Log.Add('R(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "NB FL Log";
}

page 99585 "NB FL Host"
{
    PageType = Card;
    SourceTable = "NB FL Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB FL AGR Part") { ApplicationArea = All; }
        }
    }
}

codeunit 99581 "NB FL Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB FL Log";

    local procedure Seed()
    var
        Line: Record "NB FL Line";
    begin
        Line.DeleteAll();
        AddRow(1, 'G0', 'A');
        AddRow(2, 'G1', 'B');
        AddRow(3, 'G1', 'C');
        Log.Take();
    end;

    local procedure AddRow(No: Integer; GroupCode: Code[10]; Name: Text[30])
    var
        Line: Record "NB FL Line";
    begin
        Line."Entry No." := No;
        Line."Group Code" := GroupCode;
        Line.Name := Name;
        Line.Insert();
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    // The pin's shape: refused.
    [Test]
    procedure AgrList_SetFilter_RowsRemain_Refused()
    var
        P: TestPage "NB FL AGR List";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G1');
        Expect('R(B);R(C);R(B);', Log.Take());
    end;

    // OpenView: refused too.
    [Test]
    procedure AgrList_OpenView_SetFilter_Refused()
    var
        P: TestPage "NB FL AGR List";
    begin
        Seed();
        P.OpenView();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G1');
        Expect('R(B);R(C);R(B);', Log.Take());
    end;

    // No row remains: main.
    [Test]
    procedure AgrList_SetFilter_NoRow_Main()
    var
        P: TestPage "NB FL AGR List";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G9');
        Expect('', Log.Take());
    end;

    // SetCurrentKey, not SetFilter: main.
    [Test]
    procedure AgrList_SetCurrentKey_Main()
    var
        P: TestPage "NB FL AGR List";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Filter.SetCurrentKey(Name);
        Log.Take();
        Expect('A', P.Name.Value());
    end;

    // OnAfterGetCurrRecord too (PnF04ListOpenReads.al:165): main.
    [Test]
    procedure BothList_SetFilter_Main()
    var
        P: TestPage "NB FL Both List";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G1');
        Log.Take();
        Expect('B', P.Name.Value());
    end;

    // No row trigger: main.
    [Test]
    procedure PlainList_SetFilter_Main()
    var
        P: TestPage "NB FL Plain List";
    begin
        Seed();
        P.OpenEdit();
        P.Filter.SetFilter("Group Code", 'G1');
        Expect('B', P.Name.Value());
    end;

    // A Worksheet: main.
    [Test]
    procedure AgrWorksheet_SetFilter_Main()
    var
        P: TestPage "NB FL AGR Worksheet";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Group Code", 'G1');
        Log.Take();
        Expect('B', P.Name.Value());
    end;

    // A ListPart of a Card host, through the TestPart's filter: main.
    [Test]
    procedure AgrPart_SetFilter_Main()
    var
        H: TestPage "NB FL Host";
    begin
        Seed();
        H.OpenEdit();
        Log.Take();
        H.Lines.Filter.SetFilter("Group Code", 'G1');
        Log.Take();
        Expect('B', H.Lines.Name.Value());
    end;
}

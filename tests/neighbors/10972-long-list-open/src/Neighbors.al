// The open of a list page with a function column (assumption long-list-open-columns, corpus PR 2357): one served shape and the shapes
// next to it that the head keeps as main answers them. Each test asserts the entries the open logs on main; a test that differs on
// the head has an entry in differences.tsv.

table 63600 "NB O Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 63601 "NB O Log"
{
    SingleInstance = true;
    var
        Text: Text;
        Entries: Integer;

    procedure Add(Kind: Text; Id: Integer)
    begin
        if Text <> '' then
            Text += ';';
        Text += Kind + Format(Id);
        Entries += 1;
    end;

    procedure Take() Result: Text
    begin
        Result := Format(Entries) + ':' + Text;
        Text := '';
        Entries := 0;
    end;
}

page 63602 "NB O Fn"
{
    PageType = List;
    SourceTable = "NB O Row";
    ApplicationArea = All;
    UsageCategory = None;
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
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63603 "NB O FnNoC"
{
    PageType = List;
    SourceTable = "NB O Row";
    ApplicationArea = All;
    UsageCategory = None;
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
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63604 "NB O FnFind"
{
    PageType = List;
    SourceTable = "NB O Row";
    ApplicationArea = All;
    UsageCategory = None;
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
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R', Rec.Id);
    end;

    local procedure Calc(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63605 "NB O Host"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            part(Rows; "NB O Fn") { ApplicationArea = All; }
        }
    }
}

page 63606 "NB O Base"
{
    PageType = List;
    SourceTable = "NB O Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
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

    var
        Log: Codeunit "NB O Log";
}

pageextension 63607 "NB O BaseExt" extends "NB O Base"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtCalc; ExtCalc()) { ApplicationArea = All; }
        }
    }

    local procedure ExtCalc(): Text
    begin
        Log.Add('E', Rec.Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

codeunit 63608 "NB O Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB O Log";

    local procedure Initialize(Count: Integer)
    var
        Row: Record "NB O Row";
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

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Served_OpenView_25Rows()
    var
        P: TestPage "NB O Fn";
    begin
        Initialize(25);
        P.OpenView();
        Check('43:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R6;F6;R7;F7;R8;F8;R9;F9;R10;F10;R11;F11;R12;F12;R13;F13;R14;F14;R15;F15;R16;F16;R17;F17;R18;F18;R19;F19;R20;F20;R1;R1;C1');
    end;

    [Test]
    procedure Neighbor_FewRows_OpenView_5Rows()
    var
        P: TestPage "NB O Fn";
    begin
        Initialize(5);
        P.OpenView();
        Check('13:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R1;R1;C1');
    end;

    [Test]
    procedure Neighbor_FewRows_OpenEdit_10Rows()
    var
        P: TestPage "NB O Fn";
    begin
        Initialize(10);
        P.OpenEdit();
        Check('13:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R1;R1;C1');
    end;

    [Test]
    procedure Neighbor_Extension_OpenView_10Rows()
    var
        P: TestPage "NB O Base";
    begin
        Initialize(10);
        P.OpenView();
        Check('13:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R1;R1;C1');
    end;

    [Test]
    procedure Served_Extension_OpenView_25Rows()
    var
        P: TestPage "NB O Base";
    begin
        Initialize(25);
        P.OpenView();
        Check('23:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R1;R1;C1');
    end;

    [Test]
    procedure Neighbor_Part_OpenView_25Rows()
    var
        P: TestPage "NB O Host";
    begin
        Initialize(25);
        P.OpenView();
        Check('43:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R6;F6;R7;F7;R8;F8;R9;F9;R10;F10;R11;F11;R12;F12;R13;F13;R14;F14;R15;F15;R16;F16;R17;F17;R18;F18;R19;F19;R20;F20;R1;C1;F1');
    end;

    [Test]
    procedure Neighbor_ViewWithoutCurrRecord_25Rows()
    var
        P: TestPage "NB O FnNoC";
    begin
        Initialize(25);
        P.OpenView();
        Check('41:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R6;F6;R7;F7;R8;F8;R9;F9;R10;F10;R11;F11;R12;F12;R13;F13;R14;F14;R15;F15;R16;F16;R17;F17;R18;F18;R19;F19;R20;F20;R1');
    end;

    [Test]
    procedure Neighbor_FindWithoutCurrRecord_25Rows()
    var
        P: TestPage "NB O FnFind";
    begin
        Initialize(25);
        P.OpenView();
        Check('21:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R1');
    end;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure Neighbor_PageRun_25Rows()
    begin
        Initialize(25);
        Page.Run(Page::"NB O Fn");
        Check('23:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R1;R1;C1');
    end;

    [PageHandler]
    procedure RunHandler(var P: TestPage "NB O Fn")
    begin
    end;
}

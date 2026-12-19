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

page 63609 "NB O Hidden"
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
                field(Shown; Shown()) { ApplicationArea = All; }
                field(Hid; Hid()) { ApplicationArea = All; Visible = false; }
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

    local procedure Shown(): Text
    begin
        Log.Add('F', Rec.Id);
        exit('x');
    end;

    local procedure Hid(): Text
    begin
        Log.Add('H', Rec.Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63610 "NB O Base3"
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

    var
        Log: Codeunit "NB O Log";
}

// One extension, one block of three columns: the measured shape (they run in the reverse of their layout order).
pageextension 63611 "NB O Block Ext" extends "NB O Base3"
{
    layout
    {
        addafter(Id)
        {
            field(XZ; Col('Z', Rec.Id)) { ApplicationArea = All; }
            field(XT; Col('T', Rec.Id)) { ApplicationArea = All; }
            field(XP; Col('P', Rec.Id)) { ApplicationArea = All; }
        }
    }

    local procedure Col(Kind: Text; Id: Integer): Text
    begin
        Log.Add(Kind, Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63612 "NB O Base4"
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

    var
        Log: Codeunit "NB O Log";
}

// Two extensions with two columns each: the cells have one extension block.
pageextension 63613 "NB O First Ext" extends "NB O Base4"
{
    layout
    {
        addafter(Id)
        {
            field(A1; Col('A', Rec.Id)) { ApplicationArea = All; }
            field(A2; Col('B', Rec.Id)) { ApplicationArea = All; }
        }
    }

    local procedure Col(Kind: Text; Id: Integer): Text
    begin
        Log.Add(Kind, Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

// The second extension.
pageextension 63614 "NB O Second Ext" extends "NB O Base4"
{
    layout
    {
        addlast(Rows)
        {
            field(B1; Col('D', Rec.Id)) { ApplicationArea = All; }
            field(B2; Col('E', Rec.Id)) { ApplicationArea = All; }
        }
    }

    local procedure Col(Kind: Text; Id: Integer): Text
    begin
        Log.Add(Kind, Id);
        exit('x');
    end;

    var
        Log: Codeunit "NB O Log";
}

page 63615 "NB O Base5"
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

    var
        Log: Codeunit "NB O Log";
}

// One extension in two blocks (after Id and after Name): the cells have one block.
pageextension 63616 "NB O Split Ext" extends "NB O Base5"
{
    layout
    {
        addafter(Id)
        {
            field(S1; Col('S', Rec.Id)) { ApplicationArea = All; }
        }
        addafter(Name)
        {
            field(S2; Col('U', Rec.Id)) { ApplicationArea = All; }
        }
    }

    local procedure Col(Kind: Text; Id: Integer): Text
    begin
        Log.Add(Kind, Id);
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
    procedure Served_PageRun_25Rows()
    begin
        Initialize(25);
        Page.Run(Page::"NB O Fn");
        Check('45:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R6;F6;R7;F7;R8;F8;R9;F9;R10;F10;R11;F11;R12;F12;R13;F13;R14;F14;R15;F15;R16;F16;R17;F17;R18;F18;R19;F19;R20;F20;R1;R1;F1;C1;F1');
    end;

    [Test]
    procedure Served_HiddenColumn_25Rows()
    var
        P: TestPage "NB O Hidden";
    begin
        Initialize(25);
        P.OpenView();
        Check('45:R1;F1;R2;F2;R3;F3;R4;F4;R5;F5;R6;F6;R7;F7;R8;F8;R9;F9;R10;F10;R11;F11;R12;F12;R13;F13;R14;F14;R15;F15;R16;F16;R17;F17;R18;F18;R19;F19;R20;F20;R1;R1;F1;C1;F1');
    end;

    [Test]
    procedure Neighbor_HiddenColumn_5Rows()
    var
        P: TestPage "NB O Hidden";
    begin
        Initialize(5);
        P.OpenView();
        Check('18:R1;F1;H1;R2;F2;H2;R3;F3;H3;R4;F4;H4;R5;F5;H5;R1;R1;C1');
    end;

    [Test]
    procedure Served_ExtensionBlock_25Rows()
    var
        P: TestPage "NB O Base3";
    begin
        Initialize(25);
        P.OpenView();
        Check('89:R1;P1;T1;Z1;R2;P2;T2;Z2;R3;P3;T3;Z3;R4;P4;T4;Z4;R5;P5;T5;Z5;R6;P6;T6;Z6;R7;P7;T7;Z7;R8;P8;T8;Z8;R9;P9;T9;Z9;R10;P10;T10;Z10;R11;P11;T11;Z11;R12;P12;T12;Z12;R13;P13;T13;Z13;R14;P14;T14;Z14;R15;P15;T15;Z15;R16;P16;T16;Z16;R17;P17;T17;Z17;R18;P18;T18;Z18;R19;P19;T19;Z19;R20;P20;T20;Z...');
    end;

    [Test]
    procedure Neighbor_TwoExtensions_25Rows()
    var
        P: TestPage "NB O Base4";
    begin
        Initialize(25);
        P.OpenView();
        Check('23:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R1;R1;C1');
    end;

    [Test]
    procedure Neighbor_ExtensionSplitBlocks_25Rows()
    var
        P: TestPage "NB O Base5";
    begin
        Initialize(25);
        P.OpenView();
        Check('23:R1;R2;R3;R4;R5;R6;R7;R8;R9;R10;R11;R12;R13;R14;R15;R16;R17;R18;R19;R20;R1;R1;C1');
    end;

    [PageHandler]
    procedure RunHandler(var P: TestPage "NB O Fn")
    begin
    end;
}
